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
@model function varying_intercept_ncp_regression(
    X, idx, y; predictors=size(X, 2), n_gr=length(unique(idx))
)
    # priors
    α ~ TDist(3) * 2.5
    β ~ filldist(TDist(3) * 2.5, predictors)
    σ ~ Exponential(1)

    # prior for variance of random intercepts
    # usually requires thoughtful specification
    τ ~ truncated(Cauchy(0, 2); lower=0) # group-level SDs intercepts
    zⱼ ~ filldist(Normal(0, 1), n_gr)    # group-level non-centered intercepts
    αⱼ := α .+ zⱼ .* τ                   # group-level intercepts

    # likelihood
    y ~ MvNormal(αⱼ[idx] .+ X * β, σ^2 * I)
    return (; y, α, β, σ, zⱼ, αⱼ, τ)
end

# instantiate the model
model = varying_intercept_ncp_regression(X, idx, y)

# sample with NUTS, 4 multi-threaded parallel chains, and 2k iters with 1k warmup
# Note: with only J = 2 groups and lots of data per group, the data pin down
# each group's intercept well, so the centered parameterization (the other
# 15-* script) is the better one here; the non-centered one mixes worse.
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
# 11×10 DataFrame
#  Row │ param    mean        std        mcse         ess_bulk  ess_tail  rhat     q5         q50         q95
#      │ VarName  Float64     Float64    Float64      Float64   Float64   Float64  Float64    Float64     Float64
# ─────┼───────────────────────────────────────────────────────────────────────────────────────────────────────────
#    1 │ α         0.0359838  1.41326    0.0360753     1757.76  1303.76   1.00372  -2.25633    0.0498726  2.3223
#    2 │ β[1]      0.328297   1.16309    0.0193392     3665.2   2206.26   1.0012   -1.55661    0.320769   2.20044
#    3 │ β[2]     -1.22391    1.16267    0.0194361     3637.2   2244.14   1.00117  -3.1086    -1.22709    0.65009
#    4 │ β[3]      0.738913   1.16217    0.0194485     3635.51  2242.73   1.00101  -1.1164     0.727195   2.62629
#    5 │ β[4]      0.115782   1.16046    0.0194303     3657.45  2295.82   1.00141  -1.76924    0.106171   1.99404
#    6 │ σ         0.604908   0.0349292  0.000572851   3733.6   2660.44   1.00073   0.5489     0.60373    0.666201
#    7 │ τ         1.25482    1.05846    0.0448044      543.38   853.237  1.00974   0.269079   0.918193   3.48694
#    8 │ zⱼ[1]     0.428832   0.759846   0.0221196     1189.16  1658.43   1.00305  -0.792628   0.402591   1.72062
#    9 │ zⱼ[2]    -0.442735   0.745279   0.021036      1266.18  1362.18   1.00153  -1.69572   -0.422066   0.765993
#   10 │ αⱼ[1]     0.321338   1.16056    0.0193891     3635.43  2294.81   1.00131  -1.54438    0.321148   2.19125
#   11 │ αⱼ[2]    -0.300637   1.16161    0.0194343     3620.72  2310.15   1.00101  -2.17657   -0.292302   1.56465
#
# wall time: 117 s (whole script, including compilation and all sampling)
# divergent transitions (all 4 chains): 32
