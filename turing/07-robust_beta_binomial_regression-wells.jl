# NOTE: the wells data is binary (one trial per observation, n = 1).
# With n = 1, BetaBinomial(1, p * ϕ, (1 - p) * ϕ) is exactly Bernoulli(p),
# whatever the value of ϕ. Hence ϕ is NOT identified by this data and its
# posterior is just its Exponential(1) prior; the coefficients match the
# logistic regression (03). This example is only informative with grouped
# binomial data (n_i > 1 trials per observation).
using Turing
using CSV
using DataFrames
using StatsBase

# logistic function
using StatsFuns: logistic

# reproducibility
using Random: seed!

seed!(123)

# load data
wells = CSV.read("datasets/wells.csv", DataFrame)

# define data matrix X and standardize
X = Matrix(select(wells, Not(:switch)))
X = standardize(ZScoreTransform, X; dims=1)

# define dependent variable y
y = wells[:, :switch]

# define alternate parameterizations
# mean μ = logistic(η) and precision ϕ: BetaBinomial(n, μ ϕ, (1 - μ) ϕ).
# 1 - μ is computed as logistic(-η) to stay accurate when μ is close to 1.
function BetaBinomial2(n, η, ϕ)
    α = logistic(η) * ϕ
    β = logistic(-η) * ϕ
    # `check_args=false`: during NUTS warm-up ϕ = exp(unconstrained) can underflow
    # to exactly 0 (a ForwardDiff Dual on the boundary), which fails the α, β > 0
    # check; the resulting non-finite log density is simply rejected by NUTS
    return BetaBinomial(n, α, β; check_args=false)
end

# define the model
@model function beta_binomial_regression(X, y; predictors=size(X, 2))
    # priors
    α ~ TDist(3) * 2.5
    β ~ filldist(TDist(3) * 2.5, predictors)
    ϕ ~ Exponential(1)

    # likelihood
    η = α .+ X * β
    for i in eachindex(y)
        y[i] ~ BetaBinomial2(1, η[i], ϕ)
    end
    # you could also do BetaBinomial2.(n, η, ϕ) if you can group the successes
    return (; y, α, β, ϕ)
end

# instantiate the model
model = beta_binomial_regression(X, y)

# sample with NUTS, 4 multi-threaded parallel chains, and 2k iters with 1k warmup
chn = sample(model, NUTS(1_000, 0.8), MCMCThreads(), 1_000, 4)
println(DataFrame(summarystats(chn)))

# results:
# 6×10 DataFrame
#  Row │ param    mean        std        mcse         ess_bulk  ess_tail  rhat     q5          q50         q95
#      │ VarName  Float64     Float64    Float64      Float64   Float64   Float64  Float64     Float64     Float64
# ─────┼───────────────────────────────────────────────────────────────────────────────────────────────────────────────
#    1 │ α         0.337002   0.0379724  0.000521957   5334.77   2749.55  1.00048   0.274053    0.337101    0.399687
#    2 │ β[1]      0.518409   0.0453139  0.000628566   5207.66   2856.12  1.00067   0.446134    0.518809    0.592412
#    3 │ β[2]     -0.346023   0.0393237  0.000555849   5014.19   2768.12  1.00246  -0.411919   -0.345849   -0.280646
#    4 │ β[3]     -0.0625269  0.037705   0.000497746   5722.04   3049.43  1.00033  -0.125557   -0.0627812  -1.51363e-5
#    5 │ β[4]      0.170633   0.0380289  0.000510694   5528.49   2982.43  1.00132   0.109325    0.170609    0.234131
#    6 │ ϕ         0.988207   0.952768   0.0123205     4617.15   2410.27  1.00011   0.0574256   0.696299    2.91465
#
# wall time: 158 s (whole script, including compilation and all sampling)
# divergent transitions (all 4 chains): 0
