using Turing
using CSV
using DataFrames
using StatsBase
using LinearAlgebra

# reproducibility
using Random: seed!

seed!(123)

# load data
kidiq = CSV.read("datasets/kidiq.csv", DataFrame)

# define data matrix X and standardize
X = Matrix(select(kidiq, Not(:kid_score)))
X = standardize(ZScoreTransform, X; dims=1)

# define dependent variable y and standardize
y = float(kidiq[:, :kid_score])
y = standardize(ZScoreTransform, y; dims=1)

# define the model
@model function linear_regression(X, y; predictors=size(X, 2))
    # priors
    α ~ TDist(3) * 2.5
    β ~ filldist(TDist(3) * 2.5, predictors)
    σ ~ Exponential(1)

    # likelihood
    y ~ MvNormal(α .+ X * β, σ^2 * I)
    return (; y, α, β, σ)
end

# instantiate the model
model = linear_regression(X, y)

# sample with NUTS, 4 multi-threaded parallel chains, and 2k iters with 1k warmup
chn = sample(model, NUTS(1_000, 0.8), MCMCThreads(), 1_000, 4)
println(DataFrame(summarystats(chn)))

# results:
# 5×10 DataFrame
#  Row │ param    mean        std        mcse         ess_bulk  ess_tail  rhat      q5          q50          q95
#      │ VarName  Float64     Float64    Float64      Float64   Float64   Float64   Float64     Float64      Float64
# ─────┼───────────────────────────────────────────────────────────────────────────────────────────────────────────────
#    1 │ α        0.00121464  0.0424854  0.000605431   4945.22   3479.01  0.999529  -0.0676814  0.000284068  0.0715492
#    2 │ β[1]     0.114078    0.0468245  0.000704825   4399.0    2655.5   1.00126    0.0379244  0.114601     0.190763
#    3 │ β[2]     0.412963    0.0445496  0.000661101   4555.25   3111.39  1.00138    0.338051   0.413534     0.48473
#    4 │ β[3]     0.0301997   0.0436795  0.000635987   4723.74   2933.53  0.99963   -0.040867   0.0304722    0.102328
#    5 │ σ        0.891021    0.0308547  0.00045563    4662.05   2601.75  1.00105    0.841294   0.890506     0.943375

# QR Decomposition
Q, R = qr(X)
# thin and scale the QR decomposition:
Q_ast = Matrix(Q) * sqrt(size(X, 1) - 1)
R_ast = R / sqrt(size(X, 1) - 1)

# same likelihood, but the coefficients θ live on the Q_ast scale.
# Note: independent priors on θ induce a slightly different (correlated)
# prior on β = R_ast \ θ than the independent priors on β above.
# β is reconstructed back into the X scale with `:=`,
# which stores the deterministic quantity in the chain
# (like Stan's generated quantities block).
@model function linear_regression_qr(Q_ast, R_ast, y; predictors=size(Q_ast, 2))
    # priors
    α ~ TDist(3) * 2.5
    θ ~ filldist(TDist(3) * 2.5, predictors)
    σ ~ Exponential(1)

    # likelihood
    y ~ MvNormal(α .+ Q_ast * θ, σ^2 * I)

    # reconstruct β back from the Q_ast scale into X scale
    β := R_ast \ θ
    return (; y, α, θ, β, σ)
end

# instantiate the model
model_qr = linear_regression_qr(Q_ast, R_ast, y)

# sample with NUTS, 4 multi-threaded parallel chains, and 2k iters with 1k warmup
chn_qr = sample(model_qr, NUTS(1_000, 0.8), MCMCThreads(), 1_000, 4)
println(DataFrame(summarystats(chn_qr)))

# results:
# 8×10 DataFrame
#  Row │ param    mean          std        mcse         ess_bulk  ess_tail  rhat     q5          q50           q95
#      │ VarName  Float64       Float64    Float64      Float64   Float64   Float64  Float64     Float64       Float64
# ─────┼──────────────────────────────────────────────────────────────────────────────────────────────────────────────────
#    1 │ α         0.000673813  0.0425133  0.000612001   4830.27   3084.27  1.0002   -0.0695065   0.000164012   0.0718497
#    2 │ θ[1]     -0.23721      0.0435694  0.000646027   4527.3    2711.46  1.00155  -0.307481   -0.237419     -0.165059
#    3 │ θ[2]      0.3968       0.0438686  0.00062834    4880.56   2911.49  1.0011    0.323712    0.397331      0.468781
#    4 │ θ[3]     -0.0282442    0.0429693  0.00063387    4584.04   3263.61  1.0002   -0.0998597  -0.0279347     0.0406891
#    5 │ σ         0.89072      0.0313067  0.000434744   5216.31   2918.89  1.00332   0.841582    0.889533      0.944489
#    6 │ β[1]      0.114328     0.0463081  0.000669804   4760.55   2646.15  1.00081   0.0380279   0.115156      0.190659
#    7 │ β[2]      0.412702     0.0458271  0.000656525   4876.38   2936.03  1.0013    0.336557    0.413467      0.487869
#    8 │ β[3]      0.0289333    0.0440176  0.000649334   4584.04   3263.61  1.0002   -0.0416818   0.0286162     0.102296
#
# wall time: 99 s (whole script, including compilation and all sampling)
# divergent transitions (all 4 chains): 0
