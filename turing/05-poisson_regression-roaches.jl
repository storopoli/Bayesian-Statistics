using Turing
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

# define the model
@model function poisson_regression(X, y; predictors=size(X, 2))
    # priors
    α ~ TDist(3) * 2.5
    β ~ filldist(TDist(3) * 2.5, predictors)

    # likelihood
    y ~ arraydist(LazyArray(@~ LogPoisson.(α .+ X * β)))
    return (; y, α, β)
end

# instantiate the model
model = poisson_regression(X, y)

# sample with NUTS, 4 multi-threaded parallel chains, and 2k iters with 1k warmup
chn = sample(model, NUTS(1_000, 0.8), MCMCThreads(), 1_000, 4)
println(DataFrame(summarystats(chn)))

# results:
# 5×10 DataFrame
#  Row │ param    mean        std        mcse         ess_bulk  ess_tail  rhat     q5          q50         q95
#      │ VarName  Float64     Float64    Float64      Float64   Float64   Float64  Float64     Float64     Float64
# ─────┼──────────────────────────────────────────────────────────────────────────────────────────────────────────────
#    1 │ α         2.98061    0.0144557  0.000222611   4214.03   2749.06  1.00029   2.95692     2.98074     3.00416
#    2 │ β[1]      0.490965   0.0067562  0.000100001   4559.76   2965.28  1.00008   0.480106    0.490924    0.502625
#    3 │ β[2]     -0.25274    0.0120271  0.000176699   4637.6    3117.45  1.00007  -0.27265    -0.252833   -0.233089
#    4 │ β[3]     -0.175019   0.0151199  0.000222065   4645.06   2625.07  1.00074  -0.199531   -0.17528    -0.15038
#    5 │ β[4]      0.0516885  0.0116194  0.000170806   4618.27   2864.34  1.00113   0.0321071   0.0518337   0.0706845
#
# wall time: 88 s (whole script, including compilation and all sampling)
# divergent transitions (all 4 chains): 0
