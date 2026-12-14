# Tests for the samplers in samplers.jl:
#
#     julia --project=slides/mcmc slides/mcmc/test.jl

using Test

include("samplers.jl")

mean(x) = sum(x) / length(x)
var(x) = sum(abs2, x .- mean(x)) / (length(x) - 1)

# Exact draws from the banana: draw y from its normal and invert θ ↦ y.
function exact_draw(rng)
    y₁ = μ[1] + randn(rng)
    y₂ = μ[2] + ρ * (y₁ - μ[1]) + sqrt(1 - ρ^2) * randn(rng)
    θ₁ = a * y₁
    return [θ₁, (y₂ - a * b * (θ₁^2 + a^2)) / a]
end

# Monte Carlo standard error of the mean of a chain of values, by batch means
# with √n batches. Returns the standard error and the effective sample size.
function mcse(f)
    n = length(f)
    n_batches = floor(Int, sqrt(n))
    batch = n ÷ n_batches
    f = f[1:(n_batches * batch)]
    batch_means = [mean(f[((k - 1) * batch + 1):(k * batch)]) for k in 1:n_batches]
    se = sqrt(var(batch_means) / n_batches)
    return se, var(f) / se^2
end

# Compare two parsed JSON values, numbers to within `atol`.
function same_json(x, y; atol)
    if x isa AbstractDict && y isa AbstractDict
        return Set(keys(x)) == Set(keys(y)) &&
            all(same_json(x[k], y[k]; atol) for k in keys(x))
    elseif x isa AbstractVector && y isa AbstractVector
        return length(x) == length(y) && all(same_json(u, v; atol) for (u, v) in zip(x, y))
    elseif x isa Bool || y isa Bool
        return x === y
    elseif x isa Number && y isa Number
        return abs(x - y) <= atol
    else
        return x == y
    end
end

# Long chains of every sampler for the moment tests below, after a warmup.
const LONG_RUNS = (mh = 400_000, gibbs = 200_000, hmc = 20_000, nuts = 60_000)
const WARMUP = 1_000

@testset "MCMC samplers" begin

    @testset "banana target" begin
        rng = StableRNG(10)
        @testset "gradient against central finite differences" begin
            h = 1.0e-6
            for _ in 1:100
                θ = 3 .* randn(rng, 2)
                fd = map(1:2) do i
                    e = [i == 1 ? h : 0.0, i == 2 ? h : 0.0]
                    (logdensity(θ .+ e) - logdensity(θ .- e)) / 2h
                end
                @test grad_logdensity(θ) ≈ fd rtol = 1.0e-6 atol = 1.0e-6
            end
        end

        @testset "analytic moments against exact draws" begin
            # A check of the derivation of TRUE_MEAN and TRUE_COV in samplers.jl.
            draws = [exact_draw(rng) for _ in 1:1_000_000]
            θ₁, θ₂ = first.(draws), last.(draws)
            @test mean(θ₁) ≈ TRUE_MEAN[1] atol = 0.01
            @test mean(θ₂) ≈ TRUE_MEAN[2] atol = 0.01
            @test var(θ₁) ≈ TRUE_COV[1][1] rtol = 0.01
            @test var(θ₂) ≈ TRUE_COV[2][2] rtol = 0.01
            @test mean((θ₁ .- mean(θ₁)) .* (θ₂ .- mean(θ₂))) ≈ TRUE_COV[1][2] atol = 0.01
        end
    end

    @testset "Gibbs: rejection sampler of θ₁ | θ₂" begin
        # Compare the draws' mean and variance with numerical integration of the
        # unnormalized conditional density on a fine grid.
        rng = StableRNG(11)
        for θ₂ in (1.0, 0.0, -2.0)
            grid = range(-12, 12; length = 24_001)
            w = [exp(logdensity((x, θ₂))) for x in grid]
            w ./= sum(w)
            m = sum(w .* grid)
            v = sum(w .* (grid .- m) .^ 2)
            draws = [sample_θ₁_given_θ₂(rng, θ₂) for _ in 1:100_000]
            # Independent draws: the standard error of the mean is √(v / n).
            @test abs(mean(draws) - m) < 5 * sqrt(v / length(draws))
            @test var(draws) ≈ v rtol = 0.03
        end
    end

    @testset "HMC: leapfrog integrator" begin
        rng = StableRNG(12)
        @testset "reversibility" begin
            for _ in 1:100
                θ₀, φ₀ = exact_draw(rng), randn(rng, 2)
                # 37 steps forward, flip the momentum, 37 steps forward again.
                θ, φ = θ₀, φ₀
                for _ in 1:37
                    θ, φ = leapfrog(θ, φ, 0.1)
                end
                φ = -φ
                for _ in 1:37
                    θ, φ = leapfrog(θ, φ, 0.1)
                end
                @test θ ≈ θ₀ atol = 1.0e-9
                @test -φ ≈ φ₀ atol = 1.0e-9
                # NUTS integrates backward with a negative step size.
                θ, φ = leapfrog(leapfrog(θ₀, φ₀, 0.1)..., -0.1)
                @test θ ≈ θ₀ atol = 1.0e-12
                @test φ ≈ φ₀ atol = 1.0e-12
            end
        end

        @testset "energy error" begin
            function energy_error(θ, φ, ε, L)
                H₀ = hamiltonian(θ, φ)
                for _ in 1:L
                    θ, φ = leapfrog(θ, φ, ε)
                end
                return hamiltonian(θ, φ) - H₀
            end
            starts = [(exact_draw(rng), randn(rng, 2)) for _ in 1:2_000]
            errors = [energy_error(θ, φ, 0.1, 37) for (θ, φ) in starts]
            # At the demo's settings, almost all trajectories from the typical
            # set conserve the energy well: HMC accepts most proposals.
            @test sum(abs.(errors) .< 0.5) / length(errors) > 0.95
            # The leapfrog integrator is volume preserving and reversible, so in
            # equilibrium E[exp(-ΔH)] = 1 (Neal 2011, section 5.4.1.1). The bound
            # is 5 standard errors of the mean.
            r = exp.(-errors)
            @test abs(mean(r) - 1) < 5 * sqrt(var(r) / length(r))
            # It is second order: halving ε (over the same trajectory length)
            # divides the energy error by about 4.
            halved = [energy_error(θ, φ, 0.05, 74) for (θ, φ) in starts]
            ratio = sum(abs, errors) / sum(abs, halved)
            @test 3.5 < ratio < 4.5
        end
    end

    # Long chains of every sampler against the analytic moments. Each moment is
    # the mean of a function f(θ) of the chain: θ₁, θ₂, (θ₁ - E θ₁)²,
    # (θ₂ - E θ₂)² and (θ₁ - E θ₁)(θ₂ - E θ₂). The tolerance is 5 Monte Carlo
    # standard errors estimated by batch means (so a correct sampler fails with a
    # probability of less than 1e-6 per check), and the effective sample size must
    # be at least 1000, so that the tolerance is tight: within a few percent of
    # the moment for the variances.
    @testset "long-run moments: $key" for key in keys(LONG_RUNS)
        sampler = SAMPLERS[key]
        rng = StableRNG(100 + sampler.seed)
        samples, _ = run_chain(sampler.step, rng, START, WARMUP + LONG_RUNS[key])
        samples = samples[(WARMUP + 2):end]
        θ₁, θ₂ = first.(samples), last.(samples)
        c₁, c₂ = θ₁ .- TRUE_MEAN[1], θ₂ .- TRUE_MEAN[2]
        moments = (
            ("E[θ₁]", θ₁, TRUE_MEAN[1]),
            ("E[θ₂]", θ₂, TRUE_MEAN[2]),
            ("Var[θ₁]", c₁ .^ 2, TRUE_COV[1][1]),
            ("Var[θ₂]", c₂ .^ 2, TRUE_COV[2][2]),
            ("Cov[θ₁, θ₂]", c₁ .* c₂, TRUE_COV[1][2]),
        )
        for (label, f, truth) in moments
            estimate = mean(f)
            se, ess = mcse(f)
            println(
                rpad(string(key), 6), rpad(label, 13), "estimate ", round(estimate; digits = 3),
                "  analytic ", round(truth; digits = 3), "  MCSE ", round(se; digits = 3),
                "  ESS ", round(Int, ess),
            )
            @test abs(estimate - truth) < 5 * se
            @test ess >= 1000
        end
    end

    @testset "NUTS transitions" begin
        rng = StableRNG(13)
        θ = START
        for _ in 1:200
            θ, detail = nuts_step(rng, θ)
            # Doubling j adds 2ʲ states, unless it diverged.
            for (j, d) in enumerate(detail.doublings)
                d.outcome == "divergence" || @test length(d.points) == 2^(j - 1)
            end
            @test detail.stop == detail.doublings[end].outcome ||
                detail.stop == "max_depth"
            @test detail.selected == θ
        end
    end

    @testset "traces.json is up to date" begin
        # Coordinates are rounded to 3 decimals. A different libm or CPU can move
        # the last bit of a coordinate and so, rarely, its rounding by 0.001;
        # anything larger, or any change of structure (an accept that became a
        # reject, a doubling more or less), means that the samplers changed and
        # traces.json must be regenerated.
        # On the platform that wrote it, the file is reproduced exactly.
        committed = read(TRACES_PATH, String)
        regenerated = traces_json()
        @test same_json(JSON.parse(committed), JSON.parse(regenerated); atol = 1.5e-3)
        if committed != regenerated
            @info "traces.json differs from a fresh run, within the tolerance"
        end
    end

end
