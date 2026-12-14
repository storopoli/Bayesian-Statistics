# NOTE: the beta-binomial needs grouped data (n_i > 1 trials per row): with
# n = 1 it is exactly Bernoulli(p) for every ϕ, so ϕ cannot be learned.
# Age is left out of X on purpose: cells with the same alcohol and tobacco
# group differ in age, the strongest risk factor, so the counts vary more than
# a binomial allows (Pearson X² / df = 2.2 for the plain binomial fit). That
# unexplained variation is the overdispersion that ϕ absorbs. Adding agegp as
# a third predictor removes it (X² / df = 1.1), and then the data only rule
# out small values of ϕ.
using Turing
using CSV
using DataFrames
using StatsBase
using CategoricalArrays
using LazyArrays

# logistic function
using StatsFuns: logistic

# reproducibility
using Random: seed!

seed!(123)

# load data: one row per age x alcohol x tobacco group (88 cells)
esoph = CSV.read("datasets/esoph.csv", DataFrame)

# define data matrix X: integer level codes of the ordered alcohol and tobacco
# factors (as in 04-ordinal_regression), converted to floats and standardized
# (as in the other regressions)
transform!(
    esoph,
    :alcgp =>
        x -> categorical(x; levels=["0-39g/day", "40-79", "80-119", "120+"], ordered=true),
    :tobgp =>
        x -> categorical(x; levels=["0-9g/day", "10-19", "20-29", "30+"], ordered=true);
    renamecols=false,
)
transform!(esoph, [:alcgp, :tobgp] .=> ByRow(levelcode); renamecols=false)

X = float(Matrix(select(esoph, [:alcgp, :tobgp])))
X = standardize(ZScoreTransform, X; dims=1)

# define number of trials n (people in the cell) and dependent variable y (cancer cases)
# no cell has n = 0, so none is dropped
n = esoph[:, :ncases] .+ esoph[:, :ncontrols]
y = esoph[:, :ncases]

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
@model function beta_binomial_regression(X, n, y; predictors=size(X, 2))
    # priors
    α ~ TDist(3) * 2.5
    β ~ filldist(TDist(3) * 2.5, predictors)
    ϕ ~ Exponential(1)

    # likelihood
    y ~ arraydist(LazyArray(@~ BetaBinomial2.(n, α .+ X * β, ϕ)))
    return (; y, α, β, ϕ)
end

# instantiate the model
model = beta_binomial_regression(X, n, y)

# sample with NUTS, 4 multi-threaded parallel chains, and 2k iters with 1k warmup
chn = sample(model, NUTS(1_000, 0.8), MCMCThreads(), 1_000, 4)
println(DataFrame(summarystats(chn)))

# results (seed 123, 4 chains, 1000 warmup + 1000 sampling iterations, target acceptance 0.8):
# 4×10 DataFrame
#  Row │ param    mean       std       mcse        ess_bulk  ess_tail  rhat      q5          q50        q95
#      │ VarName  Float64    Float64   Float64     Float64   Float64   Float64   Float64     Float64    Float64
# ─────┼──────────────────────────────────────────────────────────────────────────────────────────────────────────
#    1 │ α        -0.803404  0.147423  0.00247651   3533.05   2986.83  0.999476  -1.0445     -0.804558  -0.559897
#    2 │ β[1]      0.988587  0.164715  0.00263482   3905.03   3077.84  1.00018    0.713925    0.989841   1.25887
#    3 │ β[2]      0.22764   0.150903  0.00239741   3972.08   2929.89  1.0003    -0.0265543   0.22875    0.474963
#    4 │ ϕ         4.28414   1.24906   0.0209406    3570.36   2585.95  1.0005     2.60248     4.10814    6.65475
#
# divergent transitions (all 4 chains): 0
