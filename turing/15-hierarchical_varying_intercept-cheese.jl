using Turing
using CSV
using DataFrames
using StatsBase
using LinearAlgebra
using AdvancedHMC: DenseEuclideanMetric

# reproducibility
using Random: seed!

seed!(123)

# load data
cheese = CSV.read("datasets/cheese.csv", DataFrame)

# create dummy vars
for c in unique(cheese[:, :cheese])
    cheese[:, "cheese_$c"] = ifelse.(cheese[:, :cheese] .== c, 1, 0)
end

# create int idx
cheese[:, :background_int] = map(cheese[:, :background]) do b
    if b == "urban"
        1
    elseif b == "rural"
        2
    else
        missing
    end
end

# define data matrix X
X = Matrix(select(cheese, Between(:cheese_A, :cheese_D)))

# define dependent variable y and standardize
y = float(cheese[:, :y])
y = standardize(ZScoreTransform, y; dims=1)

# define vector of group memberships idx
idx = cheese[:, :background_int]

# define the model
@model function varying_intercept_regression(
    X, idx, y; predictors=size(X, 2), n_gr=length(unique(idx))
)
    # priors
    α ~ TDist(3) * 2.5
    β ~ filldist(TDist(3) * 2.5, predictors)
    σ ~ Exponential(1)

    # prior for variance of random intercepts
    # usually requires thoughtful specification
    τ ~ truncated(Cauchy(0, 2); lower=0) # group-level SDs intercepts
    αⱼ ~ filldist(Normal(α, τ), n_gr)    # group-level intercepts

    # likelihood
    y ~ MvNormal(αⱼ[idx] .+ X * β, σ^2 * I)
    return (; y, α, β, σ, αⱼ, τ)
end

# instantiate the model
model = varying_intercept_regression(X, idx, y)

# sample with NUTS, 4 multi-threaded parallel chains, and 2k iters with 1k warmup
# X has one dummy per cheese (they sum to 1), so β and the group intercepts αⱼ
# trade off along a ridge only identified by the priors (strong linear
# posterior correlations). A dense mass matrix (instead of the default diagonal
# one) adapts to these correlations and fixes the poor mixing (R̂ > 1.01).
# Target acceptance raised from 0.8 to 0.99 to reduce divergent transitions
# (only 2 groups, so τ is weakly identified and its posterior is heavy-tailed).
chn = sample(
    model, NUTS(1_000, 0.99; metricT=DenseEuclideanMetric), MCMCThreads(), 1_000, 4
)
println(DataFrame(summarystats(chn)))

# results:
# 9×10 DataFrame
#  Row │ param    mean         std        mcse         ess_bulk  ess_tail  rhat      q5         q50         q95
#      │ VarName  Float64      Float64    Float64      Float64   Float64   Float64   Float64    Float64     Float64
# ─────┼─────────────────────────────────────────────────────────────────────────────────────────────────────────────
#    1 │ α         0.00627633  1.357      0.0284574     2688.7    1702.74  0.999913  -2.06828    0.0191201  2.14635
#    2 │ β[1]      0.314947    1.11169    0.0165333     4654.95   3091.45  1.00114   -1.50205    0.325273   2.11784
#    3 │ β[2]     -1.24183     1.1122     0.016542      4634.03   2902.01  1.00127   -3.05417   -1.22915    0.543077
#    4 │ β[3]      0.724179    1.11321    0.0164026     4612.88   2902.0   1.00088   -1.0904     0.744078   2.50634
#    5 │ β[4]      0.101946    1.11296    0.0165712     4606.85   2926.86  1.00155   -1.72948    0.124494   1.91484
#    6 │ σ         0.604532    0.0347976  0.000529433   4399.62   2634.0   1.00318    0.550163   0.603182   0.663373
#    7 │ τ         1.31798     1.49772    0.0413354     1666.69   1571.36  1.00101    0.287588   0.875315   3.58162
#    8 │ αⱼ[1]     0.338405    1.11119    0.0165426     4629.13   2902.01  1.00097   -1.45081    0.324012   2.16446
#    9 │ αⱼ[2]    -0.287597    1.11134    0.0164892     4671.63   2994.17  1.00129   -2.08886   -0.299909   1.53007
#
# wall time: 101 s (whole script, including compilation and all sampling)
# divergent transitions (all 4 chains): 0
