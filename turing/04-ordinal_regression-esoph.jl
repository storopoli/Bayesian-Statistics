using Turing
using CSV
using DataFrames
using StatsBase: summarystats
using CategoricalArrays
using Bijectors: ordered

# reproducibility
using Random: seed!

seed!(123)

# load data
esoph = CSV.read("datasets/esoph.csv", DataFrame)

# the CSV is an aggregated table, not one row per person: each of its 88 rows
# is one cell (age group × alcohol group × tobacco group) with the number of
# people in it, split into cases (`ncases`) and controls (`ncontrols`).
# The model needs one observation per person, so we repeat row `i` of the
# table `n[i]` times: 88 cells become 975 people (200 cases + 775 controls).
# Every cell in the table has at least one person, so no row is lost.
# This is a case-control sample, in which cases are over-represented, so the
# fitted association describes the people in the study, not the population.
n = esoph.ncases .+ esoph.ncontrols
esoph = esoph[[i for i in 1:nrow(esoph) for _ in 1:n[i]], :]

# define data matrix X and make numerical
# the predictors enter as integer level codes (1..6 for age, 1..4 for alcohol),
# which assumes that every step from one level to the next has the same effect:
# the equal-spacing assumption that the ordinal likelihood avoids for the outcome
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
    # one linear predictor per person, like Stan's `ordered_logistic(X * beta, cutpoints)`
    η = X * β
    y ~ arraydist(OrderedLogistic.(η, Ref(cutpoints)))
    return (; y, cutpoints, β)
end

# instantiate the model
model = ordered_regression(X, y)

# sample with NUTS, 4 multi-threaded parallel chains, and 2k iters with 1k warmup
chn = sample(model, NUTS(1_000, 0.8), MCMCThreads(), 1_000, 4)
println(DataFrame(summarystats(chn)))

# results (seed!(123), 4 chains on 4 threads, 1,000 warmup + 1,000 sampling iterations, target acceptance 0.8):
# 5×10 DataFrame
#  Row │ param         mean        std        mcse         ess_bulk  ess_tail  rhat     q5         q50         q95
#      │ VarName…      Float64     Float64    Float64      Float64   Float64   Float64  Float64    Float64     Float64
# ─────┼─────────────────────────────────────────────────────────────────────────────────────────────────────────────────
#    1 │ cutpoints[1]   0.643347   0.19798    0.00404551    2394.51   2619.73  1.00084   0.32499    0.640405   0.974413
#    2 │ cutpoints[2]   1.78694    0.205213   0.0041292     2471.28   2455.97  1.00091   1.45819    1.78436    2.12726
#    3 │ cutpoints[3]   2.92485    0.224981   0.00432816    2694.87   2550.68  1.00008   2.55944    2.92339    3.30179
#    4 │ β[1]          -0.0531638  0.0451994  0.000822697   3011.11   2515.09  1.00109  -0.127276  -0.0533386  0.0213121
#    5 │ β[2]           0.35512    0.0653373  0.00117453    3109.01   2559.85  1.00204   0.251678   0.353832   0.464631
#
# divergent transitions (all 4 chains): 0
