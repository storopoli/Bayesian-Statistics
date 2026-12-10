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
#   y_i = 1 if z_i > 0, z_i = α + X_i β + ε_i, ε_i ~ Student(ν, 0, sqrt((ν - 2) / ν))
# hence P(y_i = 1) = F_ν((α + X_i β) / sqrt((ν - 2) / ν)),
# where F_ν is the standard Student-t CDF.
# The scale sqrt((ν - 2) / ν) makes the error variance equal to 1 for every ν.
# ν ~ Gamma(2, 0.1) in the shape/RATE parameterization (Stan/BUGS) truncated to [2, ∞).
# Julia's Gamma is shape/SCALE, hence Gamma(2, 1 / 0.1) = Gamma(2, 10).
# Likelihood on the log scale (like Stan's student_t_lcdf):
#   P(y_i | ...) = F_ν(s_i η_i / sqrt((ν - 2) / ν)), with s_i = 2 y_i - 1,
# since 1 - F_ν(x) = F_ν(-x) by symmetry. This avoids computing log(1 - p) when
# p rounds to 1, so no clamping of the probabilities is needed.
#
# AD: the Student-t (log-)CDF is computed with the regularized incomplete beta
# function (SpecialFunctions.beta_inc), which is implemented only for Float64, so
# Turing's default AD backend (ForwardDiff) cannot differentiate it w.r.t. ν.
# (Mooncake can, through SpecialFunctions' beta_inc rule, but that rule's series
# "did not converge" for some values visited during warm-up.)
# Hence we define a ForwardDiff rule for the standard Student-t log-CDF:
#   ∂/∂x = pdf / cdf (exact)
#   ∂/∂ν = central finite difference of the Float64 log-CDF
#          (zero if ν overflows during warm-up)
student_t_logcdf(ν::Real, x::Real) = tdistlogcdf(ν, x)
function student_t_logcdf(ν::Dual{T}, x::Dual{T}) where {T}
    ν₀, x₀ = value(ν), value(x)
    logF = tdistlogcdf(ν₀, x₀)
    h = min(cbrt(eps(typeof(ν₀))) * max(one(ν₀), ν₀), ν₀ / 2) # relative step size
    ∂ν = if isfinite(ν₀) && isfinite(ν₀ + h)
        (tdistlogcdf(ν₀ + h, x₀) - tdistlogcdf(ν₀ - h, x₀)) / (2h)
    else
        zero(ν₀)
    end
    ∂x = exp(tdistlogpdf(ν₀, x₀) - logF)
    return Dual{T}(logF, ∂ν * partials(ν) + ∂x * partials(x))
end
function student_t_logcdf(ν::Dual{T}, x::Real) where {T}
    return student_t_logcdf(ν, Dual{T}(x, zero(partials(ν))))
end
function student_t_logcdf(ν::Real, x::Dual{T}) where {T}
    return student_t_logcdf(Dual{T}(ν, zero(partials(x))), x)
end

@model function robit_regression(X, y; predictors=size(X, 2))
    # priors
    α ~ TDist(3) * 2.5
    β ~ filldist(TDist(3) * 2.5, predictors)
    ν ~ truncated(Gamma(2, 10); lower=2)

    # linear predictor
    η = α .+ X * β

    # likelihood: Bernoulli with the robit link, on the log scale
    s = 2 .* y .- 1
    Turing.@addlogprob! sum(student_t_logcdf.(ν, s .* η ./ sqrt((ν - 2) / ν)))

    return (; y, α, β, ν)
end

# instantiate the model
model = robit_regression(X, y)

# sample with NUTS, 4 multi-threaded parallel chains, and 2k iters with 1k warmup
chn = sample(model, NUTS(1_000, 0.8), MCMCThreads(), 1_000, 4)
println(DataFrame(summarystats(chn)))

# results:
# 6×10 DataFrame
#  Row │ param    mean        std         mcse         ess_bulk  ess_tail  rhat     q5         q50         q95
#      │ VarName  Float64     Float64     Float64      Float64   Float64   Float64  Float64    Float64     Float64
# ─────┼───────────────────────────────────────────────────────────────────────────────────────────────────────────────
#    1 │ α         0.193426    0.0248964  0.000436281   3271.89   2204.66  1.0003    0.15287    0.19369     0.23404
#    2 │ β[1]      0.293711    0.0292789  0.000557715   2861.2    1867.39  1.00069   0.24436    0.294401    0.340577
#    3 │ β[2]     -0.1985      0.0251869  0.000465947   3020.67   2018.94  1.00165  -0.239481  -0.198734   -0.156616
#    4 │ β[3]     -0.0365047   0.0225403  0.000301505   5605.57   2845.89  1.00136  -0.073915  -0.0361495  -3.05244e-5
#    5 │ β[4]      0.0993084   0.0232657  0.000353622   4334.77   2935.47  1.00034   0.0607     0.0994401   0.137453
#    6 │ ν        19.6528     13.7833     0.237173      2291.48   1509.62  1.00028   4.70697   16.1706     46.8488
#
# wall time: 189 s (whole script, including compilation and all sampling)
# divergent transitions (all 4 chains): 22
