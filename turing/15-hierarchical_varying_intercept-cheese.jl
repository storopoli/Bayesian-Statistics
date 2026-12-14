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
# With 8 ratings per rater the data inform every group intercept αⱼ well, and
# this centered parameterization samples better than the non-centered one in
# the other 15-* script (see the comments there).
chn = sample(model, NUTS(1_000, 0.8), MCMCThreads(), 1_000, 4)
println(DataFrame(summarystats(chn)))

# results (seed 123, target acceptance 0.8, 4 chains, 1000 warmup + 1000 sampling iterations):
# 26×10 DataFrame
#  Row │ param    mean       std        mcse         ess_bulk  ess_tail  rhat     q5          q50         q95
#      │ VarName  Float64    Float64    Float64      Float64   Float64   Float64  Float64     Float64     Float64
# ─────┼──────────────────────────────────────────────────────────────────────────────────────────────────────────────
#    1 │ α         0.335307  0.148477   0.00324242    2189.92   2380.56  1.00169   0.0900494   0.337461    0.57442
#    2 │ β[1]     -1.55307   0.0874869  0.00227771    1477.8    2398.47  1.0047   -1.69456    -1.55454    -1.40858
#    3 │ β[2]      0.413923  0.0869361  0.00232528    1401.88   1986.9   1.00442   0.271872    0.414437    0.557159
#    4 │ β[3]     -0.209405  0.0856006  0.00228048    1405.72   2747.31  1.004    -0.350953   -0.208809   -0.0712847
#    5 │ σ         0.395609  0.0240829  0.000362132   4526.88   3237.73  1.00072   0.358394    0.394355    0.437447
#    6 │ τ         0.599612  0.108584   0.00196406    3419.34   2422.56  1.00009   0.4477      0.586803    0.795442
#    7 │ αⱼ[1]    -0.175278  0.144775   0.00258961    3135.33   2829.13  1.00098  -0.409946   -0.177079    0.0632694
#    8 │ αⱼ[2]     0.622233  0.146944   0.00270789    2944.83   3350.14  1.00297   0.388421    0.621526    0.866862
#    9 │ αⱼ[3]     0.744929  0.14929    0.00268392    3093.87   2501.72  1.0009    0.500531    0.746716    0.983571
#   10 │ αⱼ[4]     0.52039   0.14861    0.00265495    3142.04   2897.97  1.00052   0.271698    0.52163     0.76032
#   11 │ αⱼ[5]     0.298055  0.146865   0.00272641    2900.21   2525.13  1.00275   0.0588339   0.298616    0.545294
#   12 │ αⱼ[6]    -0.266285  0.147795   0.00254387    3349.8    2978.73  1.00099  -0.507593   -0.26725    -0.025408
#   13 │ αⱼ[7]    -0.466969  0.147216   0.00268467    3006.53   2736.11  1.00173  -0.709308   -0.466507   -0.22648
#   14 │ αⱼ[8]    -0.249428  0.145897   0.00263945    3049.59   2771.47  1.00181  -0.492281   -0.250596   -0.00182523
#   15 │ αⱼ[9]    -0.74245   0.147521   0.00271506    2966.07   2724.74  1.00143  -0.985745   -0.740959   -0.4964
#   16 │ αⱼ[10]    0.098179  0.146176   0.00266575    3013.9    2891.21  1.00293  -0.144511    0.0981026   0.340025
#   17 │ αⱼ[11]   -0.224215  0.146177   0.00257522    3221.74   2698.52  1.00059  -0.464925   -0.222309    0.013044
#   18 │ αⱼ[12]    0.754798  0.145759   0.00252176    3349.79   2894.44  1.0004    0.517397    0.755881    0.995474
#   19 │ αⱼ[13]    0.148366  0.147418   0.00257138    3305.36   2740.43  1.00173  -0.0924718   0.149097    0.385935
#   20 │ αⱼ[14]    0.66256   0.147484   0.00269473    2998.91   2696.5   1.00087   0.421504    0.664305    0.904565
#   21 │ αⱼ[15]    0.757056  0.145574   0.00266291    2985.64   3097.56  1.00116   0.515798    0.760522    0.991329
#   22 │ αⱼ[16]    0.886182  0.143352   0.0026246     2961.81   2533.07  1.00314   0.647117    0.885572    1.1238
#   23 │ αⱼ[17]    1.35014   0.150498   0.00260256    3355.44   2988.63  1.00097   1.09943     1.35266     1.58751
#   24 │ αⱼ[18]    0.723541  0.148828   0.00251927    3499.83   2740.5   1.00143   0.482514    0.723988    0.968188
#   25 │ αⱼ[19]    0.471955  0.145846   0.00267609    2973.6    2451.44  1.00203   0.234611    0.472108    0.711221
#   26 │ αⱼ[20]    0.833789  0.145032   0.00264429    3009.62   2845.89  1.00125   0.600052    0.83221     1.07739
#
# divergent transitions (all 4 chains): 0
