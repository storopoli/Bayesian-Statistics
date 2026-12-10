using Turing
using Distributions
using StatsFuns: logaddexp, loggamma
using Random: AbstractRNG
using CSV
using DataFrames
using StatsBase
using LinearAlgebra

# reproducibility
using Random: seed!

seed!(123)

# load data
roaches = CSV.read("datasets/roaches.csv", DataFrame)

# define data matrix X and standardize
X = Matrix(select(roaches, Not(:y)))
X = standardize(ZScoreTransform, X; dims=1)

# define dependent variable y
y = roaches[:, :y]

# alternative parameterization
# negative binomial with log-mean η = log(μ) and precision ("reciprocal dispersion") ϕ:
# E(y) = μ, Var(y) = μ + μ² / ϕ (same as Stan's neg_binomial_2_log(η, ϕ)).
# Working with η avoids overflow of exp(η) and the p = ϕ / (ϕ + μ) rounding issues.
struct NegativeBinomial2Log{T<:Real} <: DiscreteUnivariateDistribution
    η::T
    ϕ::T
end
NegativeBinomial2Log(η::Real, ϕ::Real) = NegativeBinomial2Log(promote(η, ϕ)...)
function Distributions.logpdf(d::NegativeBinomial2Log, y::Real)
    η, ϕ = d.η, d.ϕ
    return loggamma(y + ϕ) - loggamma(ϕ) - loggamma(y + 1) + ϕ * log(ϕ) + y * η -
           (y + ϕ) * logaddexp(log(ϕ), η)
end
function Distributions.rand(rng::AbstractRNG, d::NegativeBinomial2Log)
    return rand(rng, NegativeBinomial(d.ϕ, d.ϕ / (d.ϕ + exp(d.η))))
end
Distributions.minimum(::NegativeBinomial2Log) = 0
Distributions.maximum(::NegativeBinomial2Log) = Inf

# define the model
@model function zero_inflated_negative_binomial_regression(
    X, y; predictors=size(X, 2), N=size(X, 1)
)
    # priors
    α ~ TDist(3) * 2.5
    β ~ filldist(TDist(3) * 2.5, predictors)
    γ ~ Beta(1, 1)
    # ϕ ~ Gamma(0.01, 0.01) in the shape/RATE parameterization (slides, Stan/BUGS).
    # Julia's Gamma is shape/SCALE, hence Gamma(0.01, 1 / 0.01) = Gamma(0.01, 100).
    ϕ ~ Gamma(0.01, 1 / 0.01)

    # likelihood
    # γ is the probability of a structural zero.
    # y = 0 can come either from the zero process (prob. γ) or from the count
    # process (prob. 1 - γ times P(count = 0)), so its log-likelihood is a
    # log-sum-exp of the two (Stan's `log_sum_exp`).
    # logpdf(Bernoulli(γ), 1) = log(γ) and logpdf(Bernoulli(γ), 0) = log1p(-γ)
    for n in 1:N
        if y[n] == 0
            Turing.@addlogprob! logaddexp(
                log(γ), log1p(-γ) + logpdf(NegativeBinomial2Log(α + X[n, :] ⋅ β, ϕ), y[n])
            )
        else
            Turing.@addlogprob! log1p(-γ) +
                logpdf(NegativeBinomial2Log(α + X[n, :] ⋅ β, ϕ), y[n])
        end
    end
    return (; y, α, β, γ, ϕ)
end

# instantiate the model
model = zero_inflated_negative_binomial_regression(X, y)

# sample with NUTS, 4 multi-threaded parallel chains, and 2k iters with 1k warmup
chn = sample(model, NUTS(1_000, 0.8), MCMCThreads(), 1_000, 4)
println(DataFrame(summarystats(chn)))

# results:
# 7×10 DataFrame
#  Row │ param    mean       std        mcse        ess_bulk  ess_tail  rhat     q5           q50         q95
#      │ VarName  Float64    Float64    Float64     Float64   Float64   Float64  Float64      Float64     Float64
# ─────┼─────────────────────────────────────────────────────────────────────────────────────────────────────────────
#    1 │ α         2.90206   0.129444   0.00229572   3207.72   2677.62  1.0001    2.69515      2.89916     3.11947
#    2 │ β[1]      0.926424  0.186728   0.00353328   2776.53   2267.62  1.00132   0.642365     0.912786    1.25236
#    3 │ β[2]     -0.37074   0.123074   0.0021273    3374.3    2674.25  1.00015  -0.576089    -0.369079   -0.171275
#    4 │ β[3]     -0.140942  0.125315   0.00204154   3803.23   2557.03  1.00009  -0.342549    -0.142212    0.0679631
#    5 │ β[4]      0.183509  0.195149   0.00333486   3639.15   2747.89  1.00032  -0.114729     0.170617    0.518204
#    6 │ γ         0.062571  0.0498792  0.00117862   1602.31   1437.57  1.00308   0.00421496   0.0503029   0.157933
#    7 │ ϕ         0.301042  0.0444788  0.00119037   1628.14   1644.73  1.00295   0.242103     0.293905    0.385842
#
# wall time: 91 s (whole script, including compilation and all sampling)
# divergent transitions (all 4 chains): 0
