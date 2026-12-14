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
# now we are binding a column of 1s as the first column of X
# for the correlated intercepts
# cheese A is the reference level: its dummy is left out, so the intercept is
# the rating of cheese A and each slope is the difference between a cheese and A
insertcols!(cheese, :intercept => fill(1, nrow(cheese)))
X = Matrix(select(cheese, Cols(:intercept, Between(:cheese_B, :cheese_D))))

# define dependent variable y and standardize
y = float(cheese[:, :y])
y = standardize(ZScoreTransform, y; dims=1)

# define vector of group memberships idx
idx = cheese[:, :rater_int]

# define the model
@model function correlated_varying_intercept_slope_regression(
    X, idx, y; predictors=size(X, 2), n_gr=length(unique(idx))
)
    # priors
    L_Ω ~ LKJCholesky(predictors, 2.0) # Cholesky factor of the correlation matrix Ω
    σ ~ Exponential(1)

    # prior for variance of random intercepts and slopes
    # usually requires thoughtful specification
    τ ~ filldist(truncated(Cauchy(0, 2); lower=0), predictors) # group-level SDs
    γ ~ filldist(Normal(0, 5), predictors)                     # population-level coefficients (shared by all groups)
    Z ~ filldist(Normal(0, 1), predictors, n_gr)               # matrix of non-centered group coefficients

    # reconstruct the group coefficients β (one column per group) from γ, τ and Ω:
    # β[:, j] ~ MvNormal(γ, diag(τ) Ω diag(τ))
    β := γ .+ (τ .* L_Ω.L) * Z

    # correlation matrix of the group coefficients: L_Ω is only its Cholesky
    # factor, whose entries outside the first column are not correlations
    Ω := L_Ω.L * L_Ω.L'

    # likelihood
    # μ[i] is row i of X times the coefficients of the group of observation i
    # (@views avoids copying the row and the column for every observation)
    μ = @views [X[i, :] ⋅ β[:, idx[i]] for i in axes(X, 1)]
    y ~ MvNormal(μ, σ^2 * I)
    return (; y, β, σ, Ω, τ, γ, Z)
end

# instantiate the model
model = correlated_varying_intercept_slope_regression(X, idx, y)

# sample with NUTS, 4 multi-threaded parallel chains, and 2k iters with 1k warmup
chn = sample(model, NUTS(1_000, 0.8), MCMCThreads(), 1_000, 4)
println(DataFrame(summarystats(chn)))

# results (seed 123, target acceptance 0.8, 4 chains, 1000 warmup + 1000 sampling iterations):
# (table truncated to the key parameters: σ, τ, γ and the 6 distinct correlations
# in Ω; L_Ω, Z and the 80 rater coefficients β are left out)
# The 20 raters inform τ well. The correlations are learned only in part:
# their posterior SDs (0.21 to 0.32) are below the 0.38 of the LKJ(2) prior, but
# every 90% interval still includes zero.
# 195×10 DataFrame
#  Row │ param        mean         std          mcse           ess_bulk  ess_tail  rhat        q5           q50          q95
#      │ VarName      Float64      Float64      Float64        Float64   Float64   Float64     Float64      Float64      Float64
# ─────┼────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
#   11 │ σ             0.274583    0.0217618      0.00054009   1688.17    2435.19    1.00015    0.24126      0.273143     0.313379
#   12 │ τ[1]          0.66772     0.122534       0.00347233   1247.09    1566.07    1.00319    0.500069     0.651712     0.886593
#   13 │ τ[2]          0.348259    0.105719       0.00299193   1221.99    1181.78    1.00203    0.194739     0.341989     0.527246
#   14 │ τ[3]          0.180827    0.0936978      0.0027902    1066.44    1213.07    1.00244    0.034507     0.175614     0.346222
#   15 │ τ[4]          0.56192     0.122949       0.00286374   1712.03    2406.11    1.0006     0.39152      0.546872     0.78313
#   16 │ γ[1]          0.340229    0.157793       0.00544739    840.769   1293.88    1.0024     0.0837445    0.34002      0.602256
#   17 │ γ[2]         -1.5544      0.103608       0.0022684    2119.99    2490.18    1.0014    -1.72217     -1.55578     -1.38377
#   18 │ γ[3]          0.413644    0.0761566      0.00139023   3025.49    2960.39    1.00171    0.290514     0.412616     0.535929
#   19 │ γ[4]         -0.205338    0.140248       0.00321501   1926.96    2300.37    0.999938  -0.428983    -0.206438     0.0247273
#  181 │ Ω[2, 1]      -0.0127996   0.247933       0.00508769   2381.77    2782.37    1.00025   -0.410511    -0.010734     0.405412
#  182 │ Ω[3, 1]      -0.302497    0.294983       0.00488269   3790.98    2799.52    1.00254   -0.733665    -0.330484     0.231238
#  183 │ Ω[4, 1]      -0.223808    0.214898       0.00448733   2315.43    2458.39    1.00147   -0.564446    -0.23424      0.148716
#  186 │ Ω[3, 2]      -0.214509    0.318959       0.00577663   2997.69    2864.97    1.0014    -0.71663     -0.230484     0.342065
#  187 │ Ω[4, 2]       0.047544    0.261266       0.00722202   1294.18    2091.32    1.00263   -0.397108     0.0510111    0.464623
#  191 │ Ω[4, 3]      -0.0327176   0.300559       0.0107417     783.859   1733.52    1.00948   -0.525207    -0.0296747    0.466798
#
# divergent transitions (all 4 chains): 0
