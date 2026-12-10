using Turing
using CSV
using DataFrames
using StatsBase

# reproducibility
using Random: seed!

seed!(123)

# load data
duncan = CSV.read("datasets/duncan.csv", DataFrame)

# define data matrix X and standardize
X = float(Matrix(select(duncan, [:income, :education])))
X = standardize(ZScoreTransform, X; dims=1)

# define dependent variable y and standardize
y = float(duncan[:, :prestige])
y = standardize(ZScoreTransform, y; dims=1)

# define the model
@model function student_t_regression(X, y; predictors=size(X, 2))
    # priors
    α ~ TDist(3) * 2.5
    β ~ filldist(TDist(3) * 2.5, predictors)
    σ ~ Exponential(1)
    ν ~ LogNormal(2, 1)

    # likelihood
    y ~ arraydist(TDist.(ν) .* σ .+ α .+ (X * β))
    return (; y, α, β, σ, ν)
end

# instantiate the model
model = student_t_regression(X, y)

# sample with NUTS, 4 multi-threaded parallel chains, and 2k iters with 1k warmup
chn = sample(model, NUTS(1_000, 0.8), MCMCThreads(), 1_000, 4)
println(DataFrame(summarystats(chn)))

# results:
# 5×10 DataFrame
#  Row │ param    mean         std         mcse        ess_bulk  ess_tail  rhat     q5          q50         q95
#      │ VarName  Float64      Float64     Float64     Float64   Float64   Float64  Float64     Float64     Float64
# ─────┼──────────────────────────────────────────────────────────────────────────────────────────────────────────────
#    1 │ α         0.00249045   0.0604877  0.00112158   2919.36   2432.21  1.00183  -0.0988942  0.00176115   0.100383
#    2 │ β[1]      0.539045     0.10602    0.00252607   1788.18   1907.26  1.00318   0.358414   0.543649     0.708947
#    3 │ β[2]      0.461177     0.102541   0.00246621   1761.67   1920.45  1.00264   0.292615   0.459082     0.63328
#    4 │ σ         0.356306     0.0696202  0.00161533   1860.84   1967.61  1.00203   0.239309   0.358557     0.467696
#    5 │ ν        10.9439      14.0657     0.323445     1959.64   1948.34  1.00224   2.03157    6.55673     33.5376
#
# wall time: 94 s (whole script, including compilation and all sampling)
# divergent transitions (all 4 chains): 0
