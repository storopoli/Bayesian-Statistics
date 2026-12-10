using Turing
using CSV
using DataFrames
using StatsBase
using LazyArrays

# reproducibility
using Random: seed!

seed!(123)

# load data
wells = CSV.read("datasets/wells.csv", DataFrame)

# define data matrix X and standardize
X = Matrix(select(wells, Not(:switch)))
X = standardize(ZScoreTransform, X; dims=1)

# define dependent variable y
y = wells[:, :switch]

# define the model
@model function logistic_regression(X, y; predictors=size(X, 2))
    # priors
    α ~ TDist(3) * 2.5
    β ~ filldist(TDist(3) * 2.5, predictors)

    # likelihood
    y ~ arraydist(LazyArray(@~ BernoulliLogit.(α .+ X * β)))
    # you could also do BinomialLogit(n, logitp) if you can group the successes
    return (; y, α, β)
end

# instantiate the model
model = logistic_regression(X, y)

# sample with NUTS, 4 multi-threaded parallel chains, and 2k iters with 1k warmup
chn = sample(model, NUTS(1_000, 0.8), MCMCThreads(), 1_000, 4)
println(DataFrame(summarystats(chn)))

# results:
# 5×10 DataFrame
#  Row │ param    mean        std        mcse         ess_bulk  ess_tail  rhat     q5         q50         q95
#      │ VarName  Float64     Float64    Float64      Float64   Float64   Float64  Float64    Float64     Float64
# ─────┼───────────────────────────────────────────────────────────────────────────────────────────────────────────────
#    1 │ α         0.33663    0.0386028  0.000554234   4860.14   3415.49  1.00128   0.27343    0.336052    0.399575
#    2 │ β[1]      0.518967   0.0469473  0.000688626   4639.77   3446.4   1.00038   0.443127   0.51828     0.596625
#    3 │ β[2]     -0.34562    0.0401356  0.00057971    4803.28   3387.03  1.00191  -0.412228  -0.345022   -0.280922
#    4 │ β[3]     -0.0604734  0.0371219  0.000557714   4414.45   3009.47  1.00121  -0.123648  -0.0607686   0.000303675
#    5 │ β[4]      0.170898   0.0387659  0.000546192   5038.43   3094.19  1.00065   0.106877   0.171123    0.233108
#
# wall time: 83 s (whole script, including compilation and all sampling)
# divergent transitions (all 4 chains): 0
