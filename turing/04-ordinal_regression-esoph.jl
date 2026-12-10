using Turing
using CSV
using DataFrames
using StatsBase: summarystats
using LinearAlgebra
using CategoricalArrays
using Bijectors: ordered

# reproducibility
using Random: seed!

seed!(123)

# load data
esoph = CSV.read("datasets/esoph.csv", DataFrame)

# define data matrix X and make numerical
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

X = Matrix(select(esoph, [:agegp, :alcgp]))

# define dependent variable y
y = esoph[:, :tobgp]

# define the model
@model function ordered_regression(X, y; predictors=size(X, 2), ncateg=maximum(y))
    # priors
    # `ordered` restricts the support to increasing vectors while keeping the
    # Student-t density on each cutpoint (like Stan's `ordered[K - 1] cutpoints`)
    cutpoints ~ ordered(filldist(TDist(3) * 5, ncateg - 1))
    β ~ filldist(TDist(3) * 2.5, predictors)

    # likelihood
    y ~ arraydist([OrderedLogistic(X[i, :] ⋅ β, cutpoints) for i in 1:length(y)])
    return (; y, cutpoints, β)
end

# instantiate the model
model = ordered_regression(X, y)

# sample with NUTS, 4 multi-threaded parallel chains, and 2k iters with 1k warmup
chn = sample(model, NUTS(1_000, 0.8), MCMCThreads(), 1_000, 4)
println(DataFrame(summarystats(chn)))

# results:
# 5×10 DataFrame
#  Row │ param         mean        std       mcse        ess_bulk  ess_tail  rhat     q5         q50         q95
#      │ VarName…      Float64     Float64   Float64     Float64   Float64   Float64  Float64    Float64     Float64
# ─────┼───────────────────────────────────────────────────────────────────────────────────────────────────────────────
#    1 │ cutpoints[1]  -1.4595     0.61104   0.0132068    2135.42   2308.47  1.00165  -2.445     -1.45583    -0.455241
#    2 │ cutpoints[2]  -0.250266   0.594919  0.012634     2211.83   2430.12  1.00162  -1.23535   -0.268237    0.745299
#    3 │ cutpoints[3]   0.837548   0.606959  0.0125187    2369.23   2715.71  1.00165  -0.129249   0.809901    1.8596
#    4 │ β[1]          -0.0746129  0.115642  0.00204213   3209.42   2753.1   1.00172  -0.263769  -0.0751813   0.113403
#    5 │ β[2]          -0.0752369  0.170366  0.00323788   2767.5    2609.57  1.00058  -0.353576  -0.0768438   0.204693
#
# wall time: 92 s (whole script, including compilation and all sampling)
# divergent transitions (all 4 chains): 0
