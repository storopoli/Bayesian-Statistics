using Turing
using CSV
using DataFrames
using StatsBase
using Bijectors: ordered
using StatsFuns: logaddexp

# reproducibility
using Random: seed!

seed!(123)

# load data
faithful = CSV.read("datasets/faithful.csv", DataFrame)

# define variable y and standardize
# y is the waiting time in minutes until the next eruption of Old Faithful
y = float(faithful[:, :waiting])
y = standardize(ZScoreTransform, y; dims=1)

# define the model
# Mixture of two Normal components. Every waiting time is either a "short" or a
# "long" one, but nobody recorded which: the component z[n] of observation n is
# a latent discrete variable,
#   z[n] ~ Categorical([w, 1 - w])
#   y[n] ~ Normal(μ[z[n]], σ[z[n]])
# NUTS needs the gradient of the log posterior and a discrete z[n] has none:
# with `z[n] ~ Categorical([w, 1 - w])` in the model, `sample` with NUTS stops
# with an error. So z[n] is marginalized: summed out of the likelihood,
#   p(y[n] | w, μ, σ) = w * Normal(y[n] | μ[1], σ[1]) + (1 - w) * Normal(y[n] | μ[2], σ[2])
# On the log scale the sum is a log-sum-exp (`logaddexp` for two terms), as in
# the zero-inflated models (10-robust_zero_inflated_regression-*.jl), which are
# mixtures too.
# `y[n] ~ MixtureModel([Normal(μ[1], σ[1]), Normal(μ[2], σ[2])], [w, 1 - w])`
# in a loop computes the same sum, and also gives `predict` and the pointwise
# log-likelihoods something to work with.
@model function mixture(y)
    # priors
    # `ordered` makes μ[1] < μ[2]: without it the two components could swap
    # their labels from one chain or iteration to another (label switching),
    # since the likelihood is the same with (w, μ[1], σ[1]) and
    # (1 - w, μ[2], σ[2]) exchanged.
    μ ~ ordered(filldist(TDist(3) * 2.5, 2))
    σ ~ filldist(Exponential(1), 2)
    w ~ Beta(2, 2) # mixing proportion: P(z[n] = 1), a short wait

    # likelihood, with z[n] summed out
    lp_short = log(w) .+ logpdf.(Normal(μ[1], σ[1]), y)
    lp_long = log1p(-w) .+ logpdf.(Normal(μ[2], σ[2]), y)
    Turing.@addlogprob! sum(logaddexp.(lp_short, lp_long))

    # z[n] is not lost: by Bayes' rule, each term of the sum divided by the sum
    # is P(z[n] = 1 | y[n], w, μ, σ)
    return exp.(lp_short .- logaddexp.(lp_short, lp_long))
end

# instantiate the model
model = mixture(y)

# sample with NUTS, 4 multi-threaded parallel chains, and 2k iters with 1k warmup
chn = sample(model, NUTS(1_000, 0.8), MCMCThreads(), 1_000, 4)
println(DataFrame(summarystats(chn)))

# recover the latent components (Stan's generated quantities)
# `returned` evaluates the model's return value in every posterior draw;
# the mean over the draws is P(z[n] = 1 | y), the probability of a short wait
p_short = mean(returned(model, chn))

# check with a variable that the model has not seen: the duration of the
# eruption before the wait. Short eruptions (under 3 minutes) are followed by
# short waits.
check = DataFrame(;
    short_eruption=faithful[:, :eruptions] .< 3, short_wait=p_short .> 0.5
)
println(sort(combine(groupby(check, [:short_eruption, :short_wait]), nrow)))
println(
    "waiting times with 0.1 < P(short wait) < 0.9: ", count(p -> 0.1 < p < 0.9, p_short)
)

# results (seed 123, target acceptance 0.8, 4 chains, 1000 warmup + 1000 sampling iterations):
# 5×10 DataFrame
#  Row │ param    mean       std        mcse         ess_bulk  ess_tail  rhat     q5         q50        q95
#      │ VarName  Float64    Float64    Float64      Float64   Float64   Float64  Float64    Float64    Float64
# ─────┼──────────────────────────────────────────────────────────────────────────────────────────────────────────
#    1 │ μ[1]     -1.19533   0.053594   0.00122097    1963.45   2065.07  1.0008   -1.28008   -1.1964    -1.10399
#    2 │ μ[2]      0.674294  0.0391415  0.000606585   4162.92   3003.14  1.00048   0.608336   0.675171   0.736948
#    3 │ σ[1]      0.442057  0.0420741  0.000868994   2361.32   2592.79  1.00043   0.37924    0.439116   0.51512
#    4 │ σ[2]      0.437358  0.0306124  0.000584269   2759.08   2701.02  1.00204   0.390916   0.435226   0.490508
#    5 │ w         0.363678  0.0307611  0.000532548   3315.35   2904.06  1.0007    0.312561   0.36318    0.414374
# 4×3 DataFrame
#  Row │ short_eruption  short_wait  nrow
#      │ Bool            Bool        Int64
# ─────┼───────────────────────────────────
#    1 │          false       false    171
#    2 │          false        true      4
#    3 │           true       false      2
#    4 │           true        true     95
# waiting times with 0.1 < P(short wait) < 0.9: 13
#
# divergent transitions (all 4 chains): 0
