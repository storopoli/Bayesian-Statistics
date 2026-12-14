using Turing
using CSV
using DataFrames
using StatsBase
using StatsFuns: tdistlogcdf, tdistlogpdf
using ForwardDiff: Dual, value, partials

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

# Robit regression model (Student-t CDF link)
# latent variable formulation (slides/09-robust_regression.typ):
#   y_i = 1 if z_i > 0, z_i = α + X_i β + ε_i, ε_i ~ Student(ν, 0, s), s = sqrt((ν - 2) / ν)
# hence P(y_i = 1) = F_ν((α + X_i β) / s), where F_ν is the standard Student-t CDF.
# The scale s gives the errors unit variance for every ν (the probit is the
# limit ν → ∞), while the logistic errors of 03-logistic_regression have
# variance π² / 3. So the coefficients here are about half the logit ones:
# that is the scale of the latent errors, not robustness.
# ν is fixed at 4 (a model argument). It could be given a prior instead, e.g.
# ν ~ truncated(Gamma(2, 10); lower=2), but these binary data do not identify
# it (its posterior stays at the prior), s → 0 as ν → 2 makes a funnel that
# causes divergent transitions, and the gradient of the CDF w.r.t. ν is expensive.
# Likelihood on the log scale (like Stan's student_t_lcdf):
#   P(y_i | ...) = F_ν(sgn_i η_i / s), with sgn_i = 2 y_i - 1,
# since 1 - F_ν(x) = F_ν(-x) by symmetry. This avoids computing log(1 - p) when
# p rounds to 1, so no clamping of the probabilities is needed.
#
# AD: the Student-t (log-)CDF is computed with the regularized incomplete beta
# function (SpecialFunctions.beta_inc), which is implemented only for Float64, so
# Turing's default AD backend (ForwardDiff) cannot differentiate it.
# Hence we define a ForwardDiff rule for the standard Student-t log-CDF:
#   d/dx log F_ν(x) = pdf / cdf
student_t_logcdf(ν::Real, x::Real) = tdistlogcdf(ν, x)
function student_t_logcdf(ν::Real, x::Dual{T}) where {T}
    logF = tdistlogcdf(ν, value(x))
    return Dual{T}(logF, exp(tdistlogpdf(ν, value(x)) - logF) * partials(x))
end

@model function robit_regression(X, y; predictors=size(X, 2), ν=4)
    # priors
    α ~ TDist(3) * 2.5
    β ~ filldist(TDist(3) * 2.5, predictors)

    # linear predictor
    η = α .+ X * β

    # likelihood: Bernoulli with the robit link, on the log scale
    # sgn is +1 if y = 1 and -1 if y = 0; s is the unit-variance scale of the errors
    sgn = 2 .* y .- 1
    s = sqrt((ν - 2) / ν)
    Turing.@addlogprob! sum(student_t_logcdf.(ν, sgn .* η ./ s))

    return (; y, α, β)
end

# instantiate the model
model = robit_regression(X, y)

# sample with NUTS, 4 multi-threaded parallel chains, and 2k iters with 1k warmup
chn = sample(model, NUTS(1_000, 0.8), MCMCThreads(), 1_000, 4)
println(DataFrame(summarystats(chn)))

# results (seed 123, 4 chains, 1000 warmup + 1000 sampling iterations, target acceptance 0.8):
# 5×10 DataFrame
#  Row │ param    mean        std        mcse         ess_bulk  ess_tail  rhat      q5          q50         q95
#      │ VarName  Float64     Float64    Float64      Float64   Float64   Float64   Float64     Float64     Float64
# ─────┼─────────────────────────────────────────────────────────────────────────────────────────────────────────────────
#    1 │ α         0.162015   0.0177006  0.000264804   4459.53   2501.05  1.00171    0.13222     0.162056    0.190786
#    2 │ β[1]      0.252233   0.0236627  0.000347407   4646.52   3279.83  1.00061    0.214349    0.252387    0.291529
#    3 │ β[2]     -0.165671   0.0192874  0.000301593   4105.63   2988.71  1.00035   -0.197926   -0.165705   -0.133988
#    4 │ β[3]     -0.0282614  0.0177972  0.000243943   5328.76   3128.67  1.00015   -0.0575643  -0.0281297   0.000803575
#    5 │ β[4]      0.0805822  0.0180911  0.000253193   5121.56   3279.06  0.999889   0.0503403   0.0802759   0.110337
#
# divergent transitions (all 4 chains): 0
