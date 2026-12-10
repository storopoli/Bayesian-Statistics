using Turing
using Distributions
using StatsFuns: logaddexp, loggamma
using Random: AbstractRNG
using CSV
using DataFrames
using StatsBase
using LazyArrays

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
@model function negative_binomial_regression(X, y; predictors=size(X, 2))
    # priors
    α ~ TDist(3) * 2.5
    β ~ filldist(TDist(3) * 2.5, predictors)
    # ϕ ~ Gamma(0.01, 0.01) in the shape/RATE parameterization (slides, Stan/BUGS).
    # Julia's Gamma is shape/SCALE, hence Gamma(0.01, 1 / 0.01) = Gamma(0.01, 100).
    ϕ ~ Gamma(0.01, 1 / 0.01)

    # likelihood
    y ~ arraydist(LazyArray(@~ NegativeBinomial2Log.(α .+ X * β, ϕ)))
    return (; y, α, β, ϕ)
end

# instantiate the model
model = negative_binomial_regression(X, y)

# sample with NUTS, 4 multi-threaded parallel chains, and 2k iters with 1k warmup
chn = sample(model, NUTS(1_000, 0.8), MCMCThreads(), 1_000, 4)
println(DataFrame(summarystats(chn)))

# results:
# 6×10 DataFrame
#  Row │ param    mean       std        mcse         ess_bulk  ess_tail  rhat     q5         q50        q95
#      │ VarName  Float64    Float64    Float64      Float64   Float64   Float64  Float64    Float64    Float64
# ─────┼───────────────────────────────────────────────────────────────────────────────────────────────────────────
#    1 │ α         2.84077   0.12559    0.0016188     5985.73   3054.68  1.00145   2.6359     2.8416     3.0468
#    2 │ β[1]      0.978919  0.188122   0.00255581    5541.96   3243.51  1.00101   0.682496   0.971672   1.30232
#    3 │ β[2]     -0.376985  0.123392   0.00172394    5121.05   3013.03  1.00423  -0.584348  -0.37437   -0.175814
#    4 │ β[3]     -0.151051  0.123715   0.00167957    5406.64   2802.93  1.00031  -0.347723  -0.15214    0.0539819
#    5 │ β[4]      0.178574  0.196777   0.0028437     5200.14   2807.43  1.00208  -0.124554   0.167496   0.524795
#    6 │ ϕ         0.266266  0.0250841  0.000316799   6296.31   3104.51  0.99985   0.226167   0.265259   0.308713
#
# wall time: 95 s (whole script, including compilation and all sampling)
# divergent transitions (all 4 chains): 0
