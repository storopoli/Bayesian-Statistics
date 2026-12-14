using Turing
using CSV
using DataFrames
using StatsBase
using LinearAlgebra

# reproducibility
using Random: seed!

seed!(123)

# load data
cheese = CSV.read("datasets/cheese.csv", DataFrame)

# create dummy vars
for c in unique(cheese[:, :cheese])
    cheese[:, "cheese_$c"] = ifelse.(cheese[:, :cheese] .== c, 1, 0)
end

# create int idx: one group per rater
# the rater ids 1 to 10 repeat within each background, so the 20 distinct
# raters are numbered 1-10 (rural) and 11-20 (urban)
# background is constant within rater, so it is not in the model; it could
# enter as a rater-level predictor
cheese[:, :rater_int] = cheese[:, :rater] .+ 10 .* (cheese[:, :background] .== "urban")

# define data matrix X
# cheese A is the reference level: its dummy is left out, so the intercept is
# the rating of cheese A and each β is the difference between a cheese and A
X = Matrix(select(cheese, Between(:cheese_B, :cheese_D)))

# define dependent variable y and standardize
y = float(cheese[:, :y])
y = standardize(ZScoreTransform, y; dims=1)

# define vector of group memberships idx
idx = cheese[:, :rater_int]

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
# Centered or non-centered? Here the non-centered parameterization is NOT the
# better one. Every rater has 8 ratings and σ (~0.4) is small next to τ (~0.6),
# so the data pin down each αⱼ and τ stays away from zero: there is no funnel
# to remove. The centered model (the other 15-* script) gets about 4 to 6 times
# the effective sample size for α and τ (ess_bulk 2190 and 3419 against 516 and
# 590 here) with about a third of the leapfrog steps (8.4 against 23.1 per
# iteration); β and αⱼ mix well in both.
# The non-centered parameterization pays off in the opposite situation: groups
# with little data each and a small τ.
# Target acceptance raised from 0.8 to 0.9: with 0.8 this script has a few
# divergent transitions (3 with this seed, none with five other seeds); with
# 0.9 it has none. The Stan version uses the same value.
chn = sample(model, NUTS(1_000, 0.9), MCMCThreads(), 1_000, 4)
println(DataFrame(summarystats(chn)))

# results (seed 123, target acceptance 0.9, 4 chains, 1000 warmup + 1000 sampling iterations):
# (table truncated: the 20 rows of the non-centered intercepts zⱼ are left out)
# 46×10 DataFrame
#  Row │ param    mean        std        mcse        ess_bulk  ess_tail  rhat     q5          q50         q95
#      │ VarName  Float64     Float64    Float64     Float64   Float64   Float64  Float64     Float64     Float64
# ─────┼──────────────────────────────────────────────────────────────────────────────────────────────────────────────
#    1 │ α         0.344349   0.148802   0.0065497    515.849   801.396  1.00737   0.0964504   0.340625    0.589504
#    2 │ β[1]     -1.55452    0.0891494  0.00196676  2054.37   2471.04   1.00008  -1.69971    -1.55369    -1.40604
#    3 │ β[2]      0.412962   0.0870084  0.00189974  2101.82   2261.24   1.0014    0.269659    0.413319    0.558103
#    4 │ β[3]     -0.210468   0.0891727  0.00203553  1923.11   2633.2    1.00325  -0.354353   -0.210712   -0.0623166
#    5 │ σ         0.396247   0.0244551  0.00051294  2305.3    2712.7    1.00146   0.357918    0.394856    0.438148
#    6 │ τ         0.605386   0.114503   0.00466017   589.624  1322.45   1.00343   0.452509    0.58778     0.817279
#   27 │ αⱼ[1]    -0.176105   0.145931   0.00233203  3902.47   2695.49   1.00092  -0.413916   -0.177785    0.0635677
#   28 │ αⱼ[2]     0.622879   0.146583   0.00223097  4323.63   2970.74   1.00003   0.377642    0.625453    0.859443
#   29 │ αⱼ[3]     0.743489   0.149389   0.0023339   4094.2    2669.7    1.00099   0.502661    0.7432      0.986946
#   30 │ αⱼ[4]     0.525619   0.143063   0.00211504  4570.65   3242.52   1.00102   0.288106    0.525452    0.759026
#   31 │ αⱼ[5]     0.298255   0.148037   0.00224504  4348.81   3213.17   1.00084   0.0546061   0.296962    0.543978
#   32 │ αⱼ[6]    -0.267939   0.146243   0.00210439  4853.95   3131.96   1.00051  -0.50492    -0.26718    -0.028074
#   33 │ αⱼ[7]    -0.46863    0.148032   0.00221803  4461.67   3275.66   1.0015   -0.708794   -0.472696   -0.222601
#   34 │ αⱼ[8]    -0.245616   0.147761   0.0022109   4483.63   2771.03   1.00002  -0.483727   -0.244849   -0.00385825
#   35 │ αⱼ[9]    -0.741726   0.147893   0.00233113  4024.37   2988.22   1.00126  -0.987035   -0.742323   -0.492451
#   36 │ αⱼ[10]    0.097186   0.150048   0.00230064  4284.43   2924.81   1.00081  -0.148723    0.097869    0.337854
#   37 │ αⱼ[11]   -0.223377   0.144264   0.00224179  4177.23   3184.82   1.00086  -0.461088   -0.225321    0.0123474
#   38 │ αⱼ[12]    0.757364   0.148395   0.00212999  4867.04   2919.96   1.00107   0.517945    0.754651    1.00353
#   39 │ αⱼ[13]    0.148579   0.147521   0.00224748  4346.46   2681.82   1.00022  -0.0883746   0.148348    0.393033
#   40 │ αⱼ[14]    0.66224    0.14416    0.00233285  3820.29   3128.08   1.00013   0.420142    0.664797    0.89879
#   41 │ αⱼ[15]    0.755621   0.149084   0.00229992  4201.83   3035.85   1.00062   0.509284    0.756996    0.998062
#   42 │ αⱼ[16]    0.889142   0.147298   0.00227191  4203.45   2855.19   1.00222   0.646317    0.891123    1.12524
#   43 │ αⱼ[17]    1.35365    0.147776   0.00225238  4300.41   3558.01   1.00095   1.11068     1.35187     1.5945
#   44 │ αⱼ[18]    0.725979   0.145975   0.00220883  4383.04   3258.64   1.00034   0.484422    0.722647    0.969281
#   45 │ αⱼ[19]    0.468838   0.146666   0.002268    4176.71   3304.39   1.00093   0.224004    0.470924    0.707782
#   46 │ αⱼ[20]    0.836801   0.147915   0.00209427  4998.81   3079.16   1.00052   0.593706    0.838258    1.07984
#
# divergent transitions (all 4 chains): 0
