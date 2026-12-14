# Four MCMC samplers, written by hand, on the "banana" target of
# chi-feng/mcmc-demo (https://github.com/chi-feng/mcmc-demo, MIT License,
# Copyright (c) 2016 Chi Feng). The target and the samplers' settings are the
# demo's, so that the figures in lecture 12 match its interactive version.
#
# Run this file to write the sampler traces that the slides draw:
#
#     julia --project=slides/mcmc slides/mcmc/samplers.jl
#
# and run slides/mcmc/test.jl to test the samplers and to check that
# traces.json is up to date. Every sampler draws from its own StableRNG, whose
# streams do not change across Julia versions, so the traces are reproducible.

using JSON
using Random
using StableRNGs

# --------------------------------------------------------------------------
# The target
# --------------------------------------------------------------------------

# The banana is a bivariate normal on y = (y₁, y₂) seen through a nonlinear
# change of variables θ ↦ y:
#
#     y₁ = θ₁ / a
#     y₂ = a θ₂ + a b (θ₁² + a²)
#     y ~ Normal(μ, Σ) with μ = (0, 4) and Σ = [1 ρ; ρ 1]
#
# The Jacobian of θ ↦ y is (1 / a) ⋅ a = 1, so P(θ) is exactly the normal
# density of y(θ): it is already normalized, and its level sets are the images
# of the normal's ellipses.
const a = 2.0
const b = 0.2
const μ = (0.0, 4.0)
const ρ = 0.5

# The plot window of the figures (mcmc-demo uses x from -6 to 6).
const WINDOW = (x = (-6.0, 6.0), y = (-5.0, 3.0))

function banana_y(θ)
    y₁ = θ[1] / a
    y₂ = a * θ[2] + a * b * (θ[1]^2 + a^2)
    return y₁, y₂
end

# log P(θ), with the normal's constant log(2π √(1 - ρ²)) left out.
function logdensity(θ)
    y₁, y₂ = banana_y(θ)
    d₁, d₂ = y₁ - μ[1], y₂ - μ[2]
    # Σ⁻¹ = [1 -ρ; -ρ 1] / (1 - ρ²)
    return -(d₁^2 - 2ρ * d₁ * d₂ + d₂^2) / (2 * (1 - ρ^2))
end

# ∇_θ log P(θ), by the chain rule: ∂y₁/∂θ₁ = 1 / a, ∂y₂/∂θ₁ = 2 a b θ₁,
# ∂y₂/∂θ₂ = a and ∂y₁/∂θ₂ = 0.
function grad_logdensity(θ)
    y₁, y₂ = banana_y(θ)
    d₁, d₂ = y₁ - μ[1], y₂ - μ[2]
    g₁ = -(d₁ - ρ * d₂) / (1 - ρ^2) # ∂ log P / ∂y₁
    g₂ = -(d₂ - ρ * d₁) / (1 - ρ^2) # ∂ log P / ∂y₂
    return [g₁ / a + g₂ * 2a * b * θ[1], g₂ * a]
end

# The moments of the banana, for the tests. With y₁ ~ Normal(0, 1):
#   θ₁ = a y₁, so E[θ₁] = 0 and Var[θ₁] = a² = 4;
#   θ₂ = y₂ / a - b (a² y₁² + a²), so E[θ₂] = μ₂ / a - 2 a² b = 0.4;
#   Var[θ₂] = Var[y₂] / a² + a⁴ b² Var[y₁²] = 1 / 4 + 2 a⁴ b² = 1.53, because
#   Cov(y₂, y₁²) = ρ E[y₁³] = 0 and Var[y₁²] = 2;
#   Cov(θ₁, θ₂) = Cov(y₁, y₂) - a³ b Cov(y₁, y₁²) = ρ = 0.5.
const TRUE_MEAN = (0.0, μ[2] / a - 2a^2 * b)
const TRUE_COV = ((a^2, ρ), (ρ, 1 / a^2 + 2a^4 * b^2))

# --------------------------------------------------------------------------
# Metropolis-Hastings
# --------------------------------------------------------------------------

# Random-walk Metropolis-Hastings with an isotropic normal proposal of
# standard deviation σ (the demo's σ = 1). The proposal is symmetric, so the
# J terms of the acceptance ratio cancel and r = P(θ*) / P(θ).
function mh_step(rng, θ; σ = 1.0)
    proposal = θ .+ σ .* randn(rng, 2)
    log_r = logdensity(proposal) - logdensity(θ)
    accepted = log(rand(rng)) < log_r
    next = accepted ? proposal : θ
    return next, (proposal = proposal, accepted = accepted)
end

# --------------------------------------------------------------------------
# Gibbs
# --------------------------------------------------------------------------

# θ₂ given θ₁ is normal: y₂ | y₁ ~ Normal(μ₂ + ρ (y₁ - μ₁), √(1 - ρ²)), and θ₂
# is y₂ shifted and scaled.
function sample_θ₂_given_θ₁(rng, θ₁)
    y₁ = θ₁ / a
    y₂ = μ[2] + ρ * (y₁ - μ[1]) + sqrt(1 - ρ^2) * randn(rng)
    return (y₂ - a * b * (θ₁^2 + a^2)) / a
end

# θ₁ given θ₂ is not a named distribution (its log density is a quartic in
# θ₁). mcmc-demo samples it on a grid of 256 points; we sample it exactly, by
# rejection:
#
#     P(θ₁ | θ₂) ∝ Normal(y₁ | μ₁, 1) ⋅ Normal(y₂ | μ₂ + ρ (y₁ - μ₁), √(1 - ρ²))
#
# The first factor is the density of θ₁ = a y₁ ~ Normal(a μ₁, a), from which
# we propose. The second is at most its value at the mean, so we accept the
# proposal with probability exp(-(y₂ - mean)² / (2 (1 - ρ²))).
function sample_θ₁_given_θ₂(rng, θ₂)
    while true
        θ₁ = a * (μ[1] + randn(rng))
        y₁, y₂ = banana_y((θ₁, θ₂))
        conditional_mean = μ[2] + ρ * (y₁ - μ[1])
        if rand(rng) < exp(-(y₂ - conditional_mean)^2 / (2 * (1 - ρ^2)))
            return θ₁
        end
    end
end

# One Gibbs transition updates θ₁ and then θ₂, each from its full conditional.
function gibbs_step(rng, θ)
    θ₁ = sample_θ₁_given_θ₂(rng, θ[2])
    halfway = [θ₁, θ[2]]
    next = [θ₁, sample_θ₂_given_θ₁(rng, θ₁)]
    return next, (updates = [halfway, next],)
end

# --------------------------------------------------------------------------
# Hamiltonian Monte Carlo
# --------------------------------------------------------------------------

# One leapfrog step of size ε with a unit mass matrix (M = I). A negative ε
# integrates backward in time.
function leapfrog(θ, φ, ε)
    φ = φ .+ (ε / 2) .* grad_logdensity(θ)
    θ = θ .+ ε .* φ
    φ = φ .+ (ε / 2) .* grad_logdensity(θ)
    return θ, φ
end

# H(θ, φ) = -log P(θ) - log P(φ), up to a constant.
hamiltonian(θ, φ) = -logdensity(θ) + sum(abs2, φ) / 2

# HMC with L leapfrog steps of size ε (the demo's L = 37 and ε = 0.1).
function hmc_step(rng, θ; L = 37, ε = 0.1)
    φ = randn(rng, 2)
    momentum = φ
    proposal = θ
    path = [θ]
    for _ in 1:L
        proposal, φ = leapfrog(proposal, φ, ε)
        push!(path, proposal)
    end
    # log r = log P(θ*) + log P(φ*) - log P(θ) - log P(φ) = -(H* - H)
    energy_error = hamiltonian(proposal, φ) - hamiltonian(θ, momentum)
    accepted = log(rand(rng)) < -energy_error
    next = accepted ? proposal : θ
    return next,
        (
            momentum = momentum,
            path = path,
            accepted = accepted,
            energy_error = energy_error,
        )
end

# --------------------------------------------------------------------------
# No-U-Turn Sampler
# --------------------------------------------------------------------------

# The variant on the lecture's "NUTS Algorithm" slide: the tree grows by
# repeated doubling in a random direction; a new subtree is discarded, and the
# growth stops, if it diverges or if any of its balanced sub-subtrees makes a
# U-turn by the criterion of Hoffman and Gelman (2014); the growth also stops
# when the whole tree makes a U-turn; and the new state is drawn from all the
# states of the valid tree with probability proportional to P(θ) P(φ)
# (multinomial sampling, not the slice sampling of the original algorithm,
# and no separate Metropolis acceptance step). Stan and Turing also sample
# multinomially, but favor the newer half of the tree when they do ("biased
# progressive sampling") and use a generalized U-turn criterion; all of these
# leave the target invariant. ε = 0.1 is mcmc-demo's step size.

# The U-turn criterion between a backward end (θ⁻, φ⁻) and a forward end
# (θ⁺, φ⁺) of a stretch of trajectory.
function is_uturn(θ⁻, φ⁻, θ⁺, φ⁺)
    Δθ = θ⁺ .- θ⁻
    return sum(Δθ .* φ⁻) < 0 || sum(Δθ .* φ⁺) < 0
end

# Whether a new subtree, whose 2ʲ states were made in direction v, contains a
# U-turn: check every balanced sub-subtree of 2, 4, ..., 2ʲ consecutive
# states, as the recursive BuildTree of Hoffman and Gelman (2014) does.
function has_subtree_uturn(states, v)
    n = length(states)
    width = 2
    while width <= n
        for first in 1:width:n
            last = first + width - 1
            # States were made in direction v, so for v = -1 the first is the
            # forward end.
            (θ⁻, φ⁻), (θ⁺, φ⁺) =
                v == 1 ? (states[first], states[last]) : (states[last], states[first])
            is_uturn(θ⁻, φ⁻, θ⁺, φ⁺) && return true
        end
        width *= 2
    end
    return false
end

function nuts_step(rng, θ; ε = 0.1, max_depth = 10, max_energy_error = 1000.0)
    φ = randn(rng, 2)
    H₀ = hamiltonian(θ, φ)
    backward = (θ, φ)
    forward = (θ, φ)
    tree = [(θ, φ)]
    doublings = []
    stop = "max_depth"
    for j in 0:(max_depth - 1)
        v = rand(rng, Bool) ? 1 : -1
        θ★, φ★ = v == 1 ? forward : backward
        subtree = Tuple{Vector{Float64}, Vector{Float64}}[]
        diverged = false
        for _ in 1:(2^j)
            θ★, φ★ = leapfrog(θ★, φ★, v * ε)
            push!(subtree, (θ★, φ★))
            if hamiltonian(θ★, φ★) - H₀ > max_energy_error
                diverged = true
                break
            end
        end
        if v == 1
            forward = (θ★, φ★)
        else
            backward = (θ★, φ★)
        end
        points = [s[1] for s in subtree]
        if diverged || has_subtree_uturn(subtree, v)
            stop = diverged ? "divergence" : "subtree_uturn"
            push!(doublings, (direction = v, points = points, outcome = stop))
            break
        end
        # Keep the tree in trajectory order, from the backward end to the
        # forward end.
        tree = v == 1 ? vcat(tree, subtree) : vcat(reverse(subtree), tree)
        if is_uturn(backward..., forward...)
            stop = "uturn"
            push!(doublings, (direction = v, points = points, outcome = stop))
            break
        end
        push!(doublings, (direction = v, points = points, outcome = "merged"))
    end
    # Multinomial sampling: P(choose state i) ∝ exp(-H(θᵢ, φᵢ)).
    log_weights = [-hamiltonian(s...) for s in tree]
    weights = exp.(log_weights .- maximum(log_weights))
    u = rand(rng) * sum(weights)
    i = 1
    while u > weights[i] && i < length(tree)
        u -= weights[i]
        i += 1
    end
    next = tree[i][1]
    return next,
        (
            momentum = φ,
            doublings = doublings,
            stop = stop,
            selected = next,
            leapfrog_steps = sum(length(d.points) for d in doublings),
        )
end

# --------------------------------------------------------------------------
# Running the samplers and writing the traces
# --------------------------------------------------------------------------

# All chains start from the same point, in the tail of the banana.
const START = [-3.0, 1.0]

const SAMPLERS = (
    mh = (
        name = "Random-walk Metropolis-Hastings",
        step = mh_step,
        settings = (proposal_sd = 1.0,),
        seed = 1,
    ),
    gibbs = (
        name = "Gibbs sampling",
        step = gibbs_step,
        settings = (order = "θ₁ then θ₂", conditionals = "exact"),
        seed = 2,
    ),
    hmc = (
        name = "Hamiltonian Monte Carlo",
        step = hmc_step,
        settings = (leapfrog_steps = 37, step_size = 0.1, mass_matrix = "identity"),
        seed = 3,
    ),
    nuts = (
        name = "No-U-Turn Sampler (multinomial)",
        step = nuts_step,
        settings = (step_size = 0.1, max_depth = 10, mass_matrix = "identity"),
        seed = 4,
    ),
)

# Run a chain of n transitions. Returns the n + 1 states (start included) and
# the details of every transition.
function run_chain(step, rng, θ₀, n)
    samples = [θ₀]
    details = []
    θ = θ₀
    for _ in 1:n
        θ, detail = step(rng, θ)
        push!(samples, θ)
        push!(details, detail)
    end
    return samples, details
end

# traces.json holds, for each sampler (mh, gibbs, hmc, nuts), its settings, the
# 1001 states of its chain in `samples` (the start, then the state after each
# transition) and, in `transitions`, the details of its first transitions:
#   mh:    proposal, accepted
#   gibbs: updates, the state after updating θ₁ and then after updating θ₂
#   hmc:   momentum, path (the L + 1 positions of the leapfrog trajectory,
#          start included), accepted, energy_error
#   nuts:  momentum; doublings, each with its direction (1 or -1), points (the
#          positions of its leapfrog steps, in the order they were made, from
#          the end of the tree it extends) and outcome ("merged", "uturn",
#          "subtree_uturn" or "divergence"); stop (the outcome that stopped the
#          growth, or "max_depth"); selected (the new state); leapfrog_steps
#
# Coordinates are written with 3 decimals, a thousandth of the plot window.
round3(x::AbstractFloat) = round(x; digits = 3) + 0.0 # + 0.0 turns -0.0 into 0.0
round3(x::Union{AbstractArray, Tuple, NamedTuple}) = map(round3, x)
round3(x) = x # integers, booleans and strings

const N_SAMPLES = 1000
const N_DETAILED = (mh = 50, gibbs = 30, hmc = 30, nuts = 30)

function trace(key)
    sampler = SAMPLERS[key]
    rng = StableRNG(sampler.seed)
    samples, details = run_chain(sampler.step, rng, START, N_SAMPLES)
    transitions = round3(details[1:N_DETAILED[key]])
    return (
        name = sampler.name,
        settings = sampler.settings,
        seed = sampler.seed,
        # samples[t + 1] is the state after transition t (samples[1] is the
        # start); transitions[t] holds what happened in transition t.
        samples = round3(samples),
        transitions = transitions,
    )
end

function traces()
    return (
        source = "Generated by slides/mcmc/samplers.jl; do not edit by hand.",
        credit = "Target and sampler settings from chi-feng/mcmc-demo (MIT License, Copyright (c) 2016 Chi Feng)",
        target = (
            a = a,
            b = b,
            mean = collect(μ),
            cov = [[1.0, ρ], [ρ, 1.0]],
            window = (x = collect(WINDOW.x), y = collect(WINDOW.y)),
        ),
        start = START,
        mh = trace(:mh),
        gibbs = trace(:gibbs),
        hmc = trace(:hmc),
        nuts = trace(:nuts),
    )
end

# A small JSON writer: objects at the top two levels and lists of objects or
# points go one entry per line, everything deeper on one line, so that the
# file is compact but still diffs line by line.
function write_json(io, x, depth = 0)
    indent = "  "^depth
    if x isa NamedTuple && depth <= 1
        println(io, "{")
        for (i, (k, v)) in enumerate(pairs(x))
            print(io, indent, "  ", JSON.json(string(k)), ": ")
            write_json(io, v, depth + 1)
            println(io, i < length(x) ? "," : "")
        end
        print(io, indent, "}")
    elseif x isa AbstractVector && depth <= 2 && !all(e -> e isa Number, x)
        println(io, "[")
        for (i, v) in enumerate(x)
            print(io, indent, "  ", JSON.json(v))
            println(io, i < length(x) ? "," : "")
        end
        print(io, indent, "]")
    else
        print(io, JSON.json(x))
    end
    return nothing
end

const TRACES_PATH = joinpath(@__DIR__, "traces.json")

function traces_json()
    io = IOBuffer()
    write_json(io, traces())
    println(io)
    return String(take!(io))
end

if abspath(PROGRAM_FILE) == @__FILE__
    write(TRACES_PATH, traces_json())
    println("Wrote ", TRACES_PATH, " (", filesize(TRACES_PATH), " bytes)")
end
