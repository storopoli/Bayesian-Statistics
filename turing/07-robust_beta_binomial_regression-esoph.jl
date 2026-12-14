# NOTE: the beta-binomial needs grouped data (n_i > 1 trials per row): with
# n = 1 it is exactly Bernoulli(p) for every ϕ, so ϕ cannot be learned.
# Here ϕ is learned, but read it with care: once age, alcohol and tobacco are
# in the model these cells show almost no overdispersion (a plain binomial fits
# as well, Pearson X² / df = 1.1), so the data only rule out small ϕ and the
# Exponential(1) prior keeps it from growing (with ϕ ~ Exponential(10), which
# has mean 10, the posterior mean goes from 7 to 23).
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

# define data matrix X: integer level codes of the ordered factors
# (as in 04-ordinal_regression), converted to floats and standardized
# (as in the other regressions)
transform!(
    esoph,
    :agegp =>
        x -> categorical(
            x; levels=["25-34", "35-44", "45-54", "55-64", "65-74", "75+"], ordered=true
        ),
    :alcgp =>
        x -> categorical(x; levels=["0-39g/day", "40-79", "80-119", "120+"], ordered=true),
    :tobgp =>
        x -> categorical(x; levels=["0-9g/day", "10-19", "20-29", "30+"], ordered=true);
    renamecols=false,
)
transform!(esoph, [:agegp, :alcgp, :tobgp] .=> ByRow(levelcode); renamecols=false)

X = float(Matrix(select(esoph, [:agegp, :alcgp, :tobgp])))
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
# 5×10 DataFrame
#  Row │ param    mean       std       mcse        ess_bulk  ess_tail  rhat      q5         q50        q95
#      │ VarName  Float64    Float64   Float64     Float64   Float64   Float64   Float64    Float64    Float64
# ─────┼─────────────────────────────────────────────────────────────────────────────────────────────────────────
#    1 │ α        -0.924108  0.148049  0.0022124    4477.98   3151.01  0.999979  -1.17173   -0.92226   -0.684303
#    2 │ β[1]      1.19206   0.180712  0.00266335   4595.05   2973.19  1.00042    0.904247   1.18869    1.49512
#    3 │ β[2]      1.14702   0.156631  0.00228458   4706.17   3250.28  1.00112    0.890557   1.14724    1.40296
#    4 │ β[3]      0.396267  0.15262   0.00227924   4486.11   2966.69  1.00007    0.142646   0.399092   0.639794
#    5 │ ϕ         7.35191   1.98916   0.0294657    4713.8    3307.37  0.999991   4.49419    7.10883   10.911
#
# divergent transitions (all 4 chains): 0
