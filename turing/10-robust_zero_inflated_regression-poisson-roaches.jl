using Turing
using CSV
using DataFrames
using StatsBase
using LinearAlgebra
using StatsFuns: logaddexp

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

# define the model
@model function zero_inflated_poisson_regression(X, y; predictors=size(X, 2), N=size(X, 1))
    # priors
    α ~ TDist(3) * 2.5
    β ~ filldist(TDist(3) * 2.5, predictors)
    γ ~ Beta(1, 1)

    # likelihood
    # γ is the probability of a structural zero.
    # y = 0 can come either from the zero process (prob. γ) or from the count
    # process (prob. 1 - γ times P(count = 0)), so its log-likelihood is a
    # log-sum-exp of the two (Stan's `log_sum_exp`).
    # logpdf(Bernoulli(γ), 1) = log(γ) and logpdf(Bernoulli(γ), 0) = log1p(-γ)
    for n in 1:N
        if y[n] == 0
            Turing.@addlogprob! logaddexp(
                log(γ), log1p(-γ) + logpdf(LogPoisson(α + X[n, :] ⋅ β), y[n])
            )
        else
            Turing.@addlogprob! log1p(-γ) + logpdf(LogPoisson(α + X[n, :] ⋅ β), y[n])
        end
    end
    return (; y, α, β, γ)
end

# instantiate the model
model = zero_inflated_poisson_regression(X, y)

# sample with NUTS, 4 multi-threaded parallel chains, and 2k iters with 1k warmup
chn = sample(model, NUTS(1_000, 0.8), MCMCThreads(), 1_000, 4)
println(DataFrame(summarystats(chn)))

# results:
# 6×10 DataFrame
#  Row │ param    mean        std         mcse         ess_bulk  ess_tail  rhat     q5          q50         q95
#      │ VarName  Float64     Float64     Float64      Float64   Float64   Float64  Float64     Float64     Float64
# ─────┼───────────────────────────────────────────────────────────────────────────────────────────────────────────────
#    1 │ α         3.40614    0.0148768   0.000217146   4705.33   3188.55  1.00037   3.38202     3.40615     3.4309
#    2 │ β[1]      0.386917   0.00694286  9.715e-5      5118.15   3358.11  1.00127   0.375177    0.38694     0.398403
#    3 │ β[2]     -0.215048   0.011955    0.00016005    5582.25   2995.89  1.0021   -0.235103   -0.215215   -0.195139
#    4 │ β[3]     -0.0771677  0.0152513   0.00021225    5206.41   3115.41  1.00116  -0.102043   -0.0771144  -0.0522125
#    5 │ β[4]      0.032372   0.0111104   0.000148839   5606.47   2878.28  1.00112   0.0142032   0.0323857   0.0503904
#    6 │ γ         0.360402   0.0299313   0.000404696   5483.19   3130.01  1.00217   0.311225    0.359997    0.409775
#
# wall time: 94 s (whole script, including compilation and all sampling)
# divergent transitions (all 4 chains): 0
