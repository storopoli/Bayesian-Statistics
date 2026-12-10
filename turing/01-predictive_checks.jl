using Turing
using DataFrames
using StatsBase: mean, summarystats
using Random: seed!

seed!(123)

# simulated data
real_p = 0.75
y = rand(Bernoulli(real_p), 1_000)

# simple model for biased coin flips
@model function coin_flip(y)
    # prior
    p ~ Beta(1, 1)

    # likelihood
    # `check_args=false`: during NUTS warm-up p can round to exactly 0 or 1 with a
    # non-zero ForwardDiff partial, which fails Bernoulli's 0 <= p <= 1 check
    for i in eachindex(y)
        y[i] ~ Bernoulli(p; check_args=false)
    end
    return (; p, y)
end

# Instantiate the model
model = coin_flip(y)

# Prior Predictive Check
# Step 1: Get the draws for the priors only.
# i.e. don't condition on data.
# Just use the Prior() sampler:
prior_chain = sample(model, Prior(), MCMCThreads(), 1_000, 4)
println(DataFrame(summarystats(prior_chain)))

# Step 2: Instantiate a Vector of missing values
# with the same dimensions as y:
y_missing = similar(y, Missing)

# Step 3: Instantiate the model with the
# Vector of missing values:
model_missing = coin_flip(y_missing)

# Step 4: Predict for your model with missing values
# using the draws from the prior only:
prior_check = predict(model_missing, prior_chain)
# proportion of 1s in each prior predictive draw (summarised over draws)
prior_pred_prop = map(mean, prior_check[@varname(y)])
println("prior predictive mean proportion of 1s: ", mean(prior_pred_prop))

# Posterior Predictive Check
# Step 1: Get the draws for the full model.
# i.e. do condition on data.
# Just use any sampler except the Prior().
# Note: since Turing 0.48 `MH()` proposes from the prior (independence sampler),
# which mixes poorly with 1_000 observations, so we use NUTS like the other scripts.
posterior_chain = sample(model, NUTS(1_000, 0.8), MCMCThreads(), 1_000, 4)
println(DataFrame(summarystats(posterior_chain)))

# Step 2: Instantiate a Vector of missing values
# with the same dimensions as y:
y_missing = similar(y, Missing)

# Step 3: Instantiate the model with the
# Vector of missing values:
model_missing = coin_flip(y_missing)

# Step 4: Predict for your model with missing values
# using the draws from the full model:
posterior_check = predict(model_missing, posterior_chain)
posterior_pred_prop = map(mean, posterior_check[@varname(y)])
println("posterior predictive mean proportion of 1s: ", mean(posterior_pred_prop))
println("observed proportion of 1s: ", mean(y))

# results:
# 1×10 DataFrame
#  Row │ param     mean      std       mcse        ess_bulk  ess_tail  rhat     q5         q50       q95
#      │ VarName…  Float64   Float64   Float64     Float64   Float64   Float64  Float64    Float64   Float64
# ─────┼──────────────────────────────────────────────────────────────────────────────────────────────────────
#    1 │ p         0.510208  0.287811  0.00461475   3870.83    3748.3  1.00112  0.0545824  0.514375  0.952145
# prior predictive mean proportion of 1s: 0.5105919999999999
# 1×10 DataFrame
#  Row │ param     mean      std        mcse         ess_bulk  ess_tail  rhat     q5        q50       q95
#      │ VarName…  Float64   Float64    Float64      Float64   Float64   Float64  Float64   Float64   Float64
# ─────┼───────────────────────────────────────────────────────────────────────────────────────────────────────
#    1 │ p         0.719035  0.0140113  0.000367858   1449.63   1923.32  1.00378  0.696117  0.719213  0.741948
# posterior predictive mean proportion of 1s: 0.7192372499999999
# observed proportion of 1s: 0.719
#
# wall time: 105 s (whole script, including compilation and all sampling)
# divergent transitions (all 4 chains): 0
