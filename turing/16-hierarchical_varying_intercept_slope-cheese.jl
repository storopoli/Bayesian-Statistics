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

# create int idx
cheese[:, :background_int] = map(cheese[:, :background]) do b
    if b == "urban"
        1
    elseif b == "rural"
        2
    else
        missing
    end
end

# define data matrix X
# now we are binding a column of 1s as the first column of X
# for the correlated intercepts
insertcols!(cheese, :intercept => fill(1, nrow(cheese)))
X = Matrix(select(cheese, Cols(:intercept, Between(:cheese_A, :cheese_D))))

# define dependent variable y and standardize
y = float(cheese[:, :y])
y = standardize(ZScoreTransform, y; dims=1)

# define vector of group memberships idx
idx = cheese[:, :background_int]

# define the model
@model function correlated_varying_intercept_slope_regression(
    X, idx, y; predictors=size(X, 2), N=size(X, 1), n_gr=length(unique(idx))
)
    # priors
    Ω ~ LKJCholesky(predictors, 2.0)
    σ ~ Exponential(1)

    # prior for variance of random intercepts and slopes
    # usually requires thoughtful specification
    τ ~ filldist(truncated(Cauchy(0, 2); lower=0), predictors) # group-level SDs
    γ ~ filldist(Normal(0, 5), predictors)                     # population-level coefficients (shared by all groups)
    Z ~ filldist(Normal(0, 1), predictors, n_gr)               # matrix of non-centered group coefficients

    # reconstruct the group coefficients β (one column per group) from γ, τ and Ω:
    # β[:, j] ~ MvNormal(γ, diag(τ) Ω diag(τ))
    β := γ .+ (τ .* Ω.L) * Z

    # likelihood
    for i in 1:N
        y[i] ~ Normal(X[i, :] ⋅ β[:, idx[i]], σ)
    end
    return (; y, β, σ, Ω, τ, γ, Z)
end

# instantiate the model
model = correlated_varying_intercept_slope_regression(X, idx, y)

# sample with NUTS, 4 multi-threaded parallel chains, and 2k iters with 1k warmup
# target acceptance raised from 0.8 to 0.99 to reduce divergent transitions.
# Some divergences remain: the intercept column and the 4 cheese dummies are
# collinear (the dummies sum to 1), and with only 2 groups the 5×5 group-level
# covariance (τ and Ω) is barely informed by the data.
chn = sample(model, NUTS(1_000, 0.99), MCMCThreads(), 1_000, 4)
println(DataFrame(summarystats(chn)))

# results:
# 46×10 DataFrame
#  Row │ param      mean         std        mcse           ess_bulk  ess_tail  rhat        q5          q50          q95
#      │ VarName    Float64      Float64    Float64        Float64   Float64   Float64     Float64     Float64      Float64
# ─────┼─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
#    1 │ Ω.L[1, 1]   1.0         0.0        NaN              NaN       NaN     NaN          1.0         1.0         1.0
#    2 │ Ω.L[2, 1]   0.0103268   0.356235     0.0045925     5967.39   2678.77    1.0028    -0.563258    0.00544711  0.601884
#    3 │ Ω.L[3, 1]  -0.0198774   0.352118     0.004632      5775.38   2909.56    1.00089   -0.603706   -0.0164339   0.56532
#    4 │ Ω.L[4, 1]   0.00687172  0.357679     0.00440337    6467.11   2561.38    1.00166   -0.580763    0.00849397  0.580347
#    5 │ Ω.L[5, 1]  -0.00410144  0.35758      0.00443182    6440.13   2868.45    1.00099   -0.597033   -0.00360695  0.581397
#    6 │ Ω.L[2, 2]   0.92978     0.0923696    0.00228967    1637.9    2090.99    1.00264    0.737429    0.96651     0.999696
#    7 │ Ω.L[3, 2]   0.0122951   0.368124     0.00457828    6436.71   2271.0     1.00057   -0.590118    0.0191544   0.603044
#    8 │ Ω.L[4, 2]   0.0205978   0.353426     0.0043198     6502.14   3357.44    1.00052   -0.552294    0.0280299   0.588433
#    9 │ Ω.L[5, 2]   0.0161736   0.359911     0.00468043    5873.06   2837.84    1.00134   -0.574298    0.0150394   0.601245
#   10 │ Ω.L[3, 3]   0.85078     0.127251     0.00304197    1830.37   2293.51    1.00111    0.59049     0.883249    0.990676
#   11 │ Ω.L[4, 3]   0.011847    0.359686     0.00483525    5501.48   2832.66    1.00166   -0.588806    0.0130146   0.597834
#   12 │ Ω.L[5, 3]   0.0153673   0.357155     0.00442879    6367.41   2985.3     1.00019   -0.57225     0.0173628   0.595028
#   13 │ Ω.L[4, 4]   0.771026    0.150966     0.00363501    1771.31   2205.13    1.00412    0.484473    0.798642    0.964608
#   14 │ Ω.L[5, 4]   0.0203405   0.359157     0.00437214    6584.02   2966.81    1.00224   -0.581182    0.0259834   0.601711
#   15 │ Ω.L[5, 5]   0.674151    0.175429     0.00471393    1373.95   2232.0     1.00323    0.354857    0.692645    0.930375
#   16 │ σ           0.607591    0.0348764    0.000414331   7446.14   2892.64    0.999692   0.552874    0.606031    0.668581
#   17 │ τ[1]        1.50742     1.8528       0.035358      2247.59   1754.9     1.00367    0.203003    0.966867    4.58387
#   18 │ τ[2]        0.998945    1.31766      0.0231475     2516.75   2346.26    1.00049    0.0475739   0.558659    3.50953
#   19 │ τ[3]        0.99092     1.41598      0.0235293     3051.24   2517.31    1.00033    0.0474416   0.563294    3.29184
#   20 │ τ[4]        1.08288     1.55091      0.0288066     2330.21   2164.14    1.00081    0.0493276   0.604976    3.61094
#   21 │ τ[5]        1.04032     1.42474      0.0258597     2535.5    2394.92    1.00011    0.0477568   0.563011    3.59134
#   22 │ γ[1]        0.00653624  2.39777      0.0627913     1455.91   2536.9     1.0015    -3.80834    -0.0246825   3.88528
#   23 │ γ[2]        0.306245    2.36306      0.0631046     1401.61   2497.22    1.00182   -3.49346     0.316187    4.09299
#   24 │ γ[3]       -1.19652     2.37297      0.062119      1453.8    2228.83    1.00089   -5.17181    -1.17624     2.63411
#   25 │ γ[4]        0.714358    2.3529       0.0606822     1490.28   2329.29    1.00235   -3.14145     0.759204    4.42409
#   26 │ γ[5]        0.125606    2.36678      0.0617108     1470.11   2157.78    1.00164   -3.74125     0.167815    3.91464
#   27 │ Z[1, 1]     0.32602     0.744331     0.0123318     3642.02   3157.23    1.00045   -0.870004    0.300987    1.57154
#   28 │ Z[2, 1]     0.125829    0.816144     0.0127482     4095.75   2868.39    1.00084   -1.21702     0.120731    1.47542
#   29 │ Z[3, 1]    -0.0249959   0.837227     0.0141112     3514.17   2835.47    1.00215   -1.40006    -0.0109496   1.36096
#   30 │ Z[4, 1]     0.15998     0.843336     0.0127274     4496.2    3041.22    1.0007    -1.23973     0.169355    1.55527
#   31 │ Z[5, 1]    -0.00315423  0.866267     0.0121996     5040.87   3189.9     1.00084   -1.42343    -0.0246731   1.43567
#   32 │ Z[1, 2]    -0.322797    0.751681     0.0122234     3756.36   3141.93    1.00038   -1.58778    -0.317188    0.875669
#   33 │ Z[2, 2]    -0.101007    0.804625     0.0127004     4010.27   3107.85    1.00019   -1.43428    -0.0815588   1.20022
#   34 │ Z[3, 2]     0.00977141  0.815103     0.0129513     3980.44   3119.35    1.00091   -1.34209     0.00480961  1.3261
#   35 │ Z[4, 2]    -0.112674    0.860588     0.0126317     4650.58   3109.52    1.00178   -1.48922    -0.121682    1.31495
#   36 │ Z[5, 2]     0.0142495   0.903771     0.0121416     5466.32   3345.93    0.999265  -1.46305     0.0136708   1.51228
#   37 │ β[1, 1]     0.281859    2.23756      0.0597748     1394.7    2202.16    1.0013    -3.33607     0.242662    3.95233
#   38 │ β[2, 1]     0.403536    2.23729      0.0597425     1395.52   2242.55    1.00132   -3.26753     0.423445    4.01499
#   39 │ β[3, 1]    -1.23905     2.23868      0.0599973     1386.62   2067.96    1.00108   -4.87524    -1.2085      2.36215
#   40 │ β[4, 1]     0.829289    2.23946      0.0598187     1394.92   2124.37    1.00124   -2.83606     0.869719    4.42591
#   41 │ β[5, 1]     0.121839    2.24123      0.059994      1392.86   2182.62    1.00137   -3.52535     0.153995    3.75105
#   42 │ β[1, 2]    -0.259691    2.23022      0.0604988     1357.7    2188.8     1.00121   -3.87759    -0.295074    3.35967
#   43 │ β[2, 2]     0.250754    2.23329      0.0602009     1373.21   2158.12    1.00121   -3.37987     0.292267    3.90099
#   44 │ β[3, 2]    -1.21416     2.23456      0.0605561     1362.7    2201.44    1.00115   -4.86558    -1.18049     2.34676
#   45 │ β[4, 2]     0.648969    2.23392      0.0602591     1373.42   2222.09    1.00093   -2.96699     0.702822    4.27244
#   46 │ β[5, 2]     0.112806    2.23451      0.0602621     1374.21   2253.51    1.00075   -3.53287     0.161559    3.73618
#
# wall time: 689 s (whole script, including compilation and all sampling)
# divergent transitions (all 4 chains): 12
