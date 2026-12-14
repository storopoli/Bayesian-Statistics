using Turing
using Distributions
using StatsFuns: logaddexp, loggamma
using Random: AbstractRNG
using CSV
using DataFrames
using StatsBase
using LinearAlgebra
using PosteriorStats: loo, compare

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

# zero-inflated distribution: a structural zero with probability γ,
# otherwise a draw from the count distribution `dist`.
# Defined as a Distribution (instead of `@addlogprob!`) so that every y[i] is an
# observation in the model and the pointwise log-likelihoods needed by LOO can be computed.
struct ZeroInflated{T<:Real,D<:DiscreteUnivariateDistribution} <:
       DiscreteUnivariateDistribution
    γ::T
    dist::D
end
function Distributions.logpdf(d::ZeroInflated, y::Real)
    if iszero(y)
        return logaddexp(log(d.γ), log1p(-d.γ) + logpdf(d.dist, y))
    else
        return log1p(-d.γ) + logpdf(d.dist, y)
    end
end
function Distributions.rand(rng::AbstractRNG, d::ZeroInflated)
    return rand(rng) < d.γ ? 0 : rand(rng, d.dist)
end
Distributions.minimum(::ZeroInflated) = 0
Distributions.maximum(d::ZeroInflated) = maximum(d.dist)

# define models
# every observation must be its own `y[i] ~ ...` statement
# so that LOO gets one pointwise log-likelihood per observation
@model function poisson_regression(X, y; predictors=size(X, 2))
    α ~ TDist(3) * 2.5
    β ~ filldist(TDist(3) * 2.5, predictors)
    for i in eachindex(y)
        y[i] ~ LogPoisson(α + X[i, :] ⋅ β)
    end
    return (; y, α, β)
end
@model function negative_binomial_regression(X, y; predictors=size(X, 2))
    α ~ TDist(3) * 2.5
    β ~ filldist(TDist(3) * 2.5, predictors)
    # ϕ ~ Gamma(0.01, 0.01) in the shape/RATE parameterization (slides, Stan/BUGS).
    # Julia's Gamma is shape/SCALE, hence Gamma(0.01, 1 / 0.01) = Gamma(0.01, 100).
    ϕ ~ Gamma(0.01, 1 / 0.01)
    for i in eachindex(y)
        y[i] ~ NegativeBinomial2Log(α + X[i, :] ⋅ β, ϕ)
    end
    return (; y, α, β, ϕ)
end
@model function zero_inflated_poisson_regression(X, y; predictors=size(X, 2))
    α ~ TDist(3) * 2.5
    β ~ filldist(TDist(3) * 2.5, predictors)
    γ ~ Beta(1, 1) # probability of a structural zero
    for i in eachindex(y)
        y[i] ~ ZeroInflated(γ, LogPoisson(α + X[i, :] ⋅ β))
    end
    return (; y, α, β, γ)
end
@model function zero_inflated_negative_binomial_regression(X, y; predictors=size(X, 2))
    α ~ TDist(3) * 2.5
    β ~ filldist(TDist(3) * 2.5, predictors)
    γ ~ Beta(1, 1) # probability of a structural zero
    ϕ ~ Gamma(0.01, 1 / 0.01)
    for i in eachindex(y)
        y[i] ~ ZeroInflated(γ, NegativeBinomial2Log(α + X[i, :] ⋅ β, ϕ))
    end
    return (; y, α, β, γ, ϕ)
end

# instantiate models
models = (;
    Poisson=poisson_regression(X, y),
    NegativeBinomial=negative_binomial_regression(X, y),
    ZeroInflatedPoisson=zero_inflated_poisson_regression(X, y),
    ZeroInflatedNegativeBinomial=zero_inflated_negative_binomial_regression(X, y),
)

# sample models with NUTS, 4 multi-threaded parallel chains, and 2k iters with 1k warmup
chains = map(m -> sample(m, NUTS(1_000, 0.8), MCMCThreads(), 1_000, 4), models)
foreach(pairs(chains)) do (name, chn)
    println(name)
    return println(DataFrame(summarystats(chn)))
end

# get the PSIS-LOOs (PosteriorStats.jl, the ArviZ.jl backend)
# FlexiChains computes the pointwise log-likelihoods from the model and the chain;
# `loo(model, chain)` returns the observation names and the `PSISLOOResult` (`.loo`)
loos = map((m, chn) -> loo(m, chn).loo, models, chains)
foreach(pairs(loos)) do (name, l)
    println(name)
    return display(l)
end

# LOO compare (rows sorted from best to worst elpd; weights by stacking)
# the `rank` column is dropped: in PosteriorStats 0.4.14 it is computed incorrectly
# (permuted twice), and the row order already gives the ranking
comparison = compare(loos)
println(select(DataFrame(comparison), Not(:rank)))

# results:
# Poisson
# 5×10 DataFrame
#  Row │ param    mean        std        mcse         ess_bulk  ess_tail  rhat     q5          q50         q95
#      │ VarName  Float64     Float64    Float64      Float64   Float64   Float64  Float64     Float64     Float64
# ─────┼──────────────────────────────────────────────────────────────────────────────────────────────────────────────
#    1 │ α         2.98061    0.0144557  0.000222611   4214.03   2749.06  1.00029   2.95692     2.98074     3.00416
#    2 │ β[1]      0.490965   0.0067562  0.000100001   4559.76   2965.28  1.00008   0.480106    0.490924    0.502625
#    3 │ β[2]     -0.25274    0.0120271  0.000176699   4637.6    3117.45  1.00007  -0.27265    -0.252833   -0.233089
#    4 │ β[3]     -0.175019   0.0151199  0.000222065   4645.06   2625.07  1.00074  -0.199531   -0.17528    -0.15038
#    5 │ β[4]      0.0516885  0.0116194  0.000170806   4618.27   2864.34  1.00113   0.0321071   0.0518337   0.0706845
# NegativeBinomial
# 6×10 DataFrame
#  Row │ param    mean       std        mcse         ess_bulk  ess_tail  rhat      q5         q50        q95
#      │ VarName  Float64    Float64    Float64      Float64   Float64   Float64   Float64    Float64    Float64
# ─────┼────────────────────────────────────────────────────────────────────────────────────────────────────────────
#    1 │ α         2.84008   0.125174   0.00173093    5191.11   3111.05  1.00037    2.63828    2.83677    3.05171
#    2 │ β[1]      0.984868  0.19341    0.00278194    5160.73   2530.46  1.0013     0.682013   0.977255   1.31565
#    3 │ β[2]     -0.377161  0.125955   0.00162705    6047.62   3192.11  0.999805  -0.590198  -0.374107  -0.178304
#    4 │ β[3]     -0.150472  0.12357    0.0016872     5421.19   2500.86  1.0011    -0.355683  -0.15356    0.0575364
#    5 │ β[4]      0.178155  0.194282   0.00281467    5353.82   2319.0   1.00007   -0.116685   0.163572   0.536552
#    6 │ ϕ         0.265999  0.0258543  0.000330294   6134.64   3067.93  1.00015    0.225797   0.264904   0.310017
# ZeroInflatedPoisson
# 6×10 DataFrame
#  Row │ param    mean        std         mcse         ess_bulk  ess_tail  rhat     q5          q50         q95
#      │ VarName  Float64     Float64     Float64      Float64   Float64   Float64  Float64     Float64     Float64
# ─────┼───────────────────────────────────────────────────────────────────────────────────────────────────────────────
#    1 │ α         3.40565    0.0147513   0.000206543   5082.21   3332.93  1.00113   3.38122     3.40564     3.43043
#    2 │ β[1]      0.387076   0.00695679  9.98832e-5    4850.3    2958.57  1.0       0.375315    0.38718     0.398319
#    3 │ β[2]     -0.215341   0.0120497   0.000154106   6106.7    3072.3   1.00102  -0.23474    -0.215594   -0.195105
#    4 │ β[3]     -0.0773974  0.0151271   0.000213015   5126.32   2679.48  1.00247  -0.102299   -0.0769582  -0.0531764
#    5 │ β[4]      0.0323716  0.011351    0.000155975   5306.28   2892.24  1.00073   0.0138715   0.032293    0.0508546
#    6 │ γ         0.359442   0.0283267   0.000383948   5462.71   3009.18  1.00061   0.3134      0.359104    0.406997
# ZeroInflatedNegativeBinomial
# 7×10 DataFrame
#  Row │ param    mean        std        mcse        ess_bulk  ess_tail  rhat      q5           q50         q95
#      │ VarName  Float64     Float64    Float64     Float64   Float64   Float64   Float64      Float64     Float64
# ─────┼───────────────────────────────────────────────────────────────────────────────────────────────────────────────
#    1 │ α         2.90563    0.132273   0.00251993   2784.94   2152.54  1.00197    2.68811      2.90367     3.13073
#    2 │ β[1]      0.924367   0.186885   0.00329685   3262.47   2669.8   0.999869   0.628644     0.91601     1.25018
#    3 │ β[2]     -0.36524    0.121167   0.00204915   3500.42   2943.9   1.00168   -0.569906    -0.365011   -0.165697
#    4 │ β[3]     -0.140701   0.125242   0.00231252   2937.04   2458.72  1.00126   -0.344706    -0.142389    0.0653773
#    5 │ β[4]      0.184841   0.19735    0.00374346   3119.55   2162.53  1.00007   -0.112591     0.171605    0.531838
#    6 │ γ         0.0618104  0.0494216  0.00112832   1740.76   1382.18  1.0021     0.00420873   0.0505289   0.159103
#    7 │ ϕ         0.300226   0.0443022  0.00104986   2141.74   1590.59  1.00323    0.240575     0.294116    0.382136
# Poisson
# PSISLOOResult with estimates
#    elpd  se_elpd      p  se_p
#  -6e+03  7.4e+02  3e+02    78
#
# and PSISResult with 1000 draws, 4 chains, and 262 parameters
# Pareto shape (k) diagnostic values:
#                         Count        Min. ESS
#  (-Inf, 0.5]  good      236 (90.1%)  348
#   (0.5, 0.7]  okay        8 (3.1%)   120
#     (0.7, 1]  bad         8 (3.1%)   ——
#     (1, Inf)  very bad   10 (3.8%)   ——
# NegativeBinomial
# PSISLOOResult with estimates
#      elpd  se_elpd  p  se_p
#  -9.0e+02       38  8   2.5
#
# and PSISResult with 1000 draws, 4 chains, and 262 parameters
# Pareto shape (k) diagnostic values:
#                     Count        Min. ESS
#  (-Inf, 0.5]  good  260 (99.2%)  715
#   (0.5, 0.7]  okay    2 (0.8%)   109
# ZeroInflatedPoisson
# PSISLOOResult with estimates
#    elpd  se_elpd      p  se_p
#  -5e+03  5.7e+02  3e+02    65
#
# and PSISResult with 1000 draws, 4 chains, and 262 parameters
# Pareto shape (k) diagnostic values:
#                         Count        Min. ESS
#  (-Inf, 0.5]  good      246 (93.9%)  223
#   (0.5, 0.7]  okay        2 (0.8%)   94
#     (0.7, 1]  bad         6 (2.3%)   ——
#     (1, Inf)  very bad    8 (3.1%)   ——
# ZeroInflatedNegativeBinomial
# PSISLOOResult with estimates
#      elpd  se_elpd  p  se_p
#  -9.0e+02       38  8   2.6
#
# and PSISResult with 1000 draws, 4 chains, and 262 parameters
# Pareto shape (k) diagnostic values:
#                     Count        Min. ESS
#  (-Inf, 0.5]  good  260 (99.2%)  1637
#   (0.5, 0.7]  okay    1 (0.4%)   428
#     (0.7, 1]  bad     1 (0.4%)   ——
# 4×8 DataFrame
#  Row │ name                          elpd       se_elpd   elpd_diff    se_elpd_diff  weight      p          se_p
#      │ Symbol                        Float64    Float64   Float64      Float64       Float64     Float64    Float64
# ─────┼───────────────────────────────────────────────────────────────────────────────────────────────────────────────
#    1 │ NegativeBinomial               -897.738   37.8438     0.0           0.0       0.947483      7.55134   2.50113
#    2 │ ZeroInflatedNegativeBinomial   -898.647   37.7999     0.908803      0.541683  1.0362e-19    7.97774   2.59623
#    3 │ ZeroInflatedPoisson           -4551.86   567.422   3654.12        546.48      0.0359778   285.611    64.9503
#    4 │ Poisson                       -6261.02   737.03    5363.28        718.739     0.0165394   319.712    78.1232
#
# wall time: 213 s (whole script, including compilation and all sampling)
# divergent transitions (all 4 chains): 2
