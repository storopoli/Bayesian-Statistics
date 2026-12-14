using Turing
using CSV
using DataFrames
using StatsBase
using StatsFuns: logaddexp

# reproducibility
using Random: seed!

seed!(123)

# load data
# simulated as in McElreath (2018), "Algebra and the Missing Oxen",
# https://elevanth.org/blog/2018/01/29/algebra-and-missingness/
# 51 children; a child with an ox to stable (s = 1) drinks tea when the ox is
# stabled, and a child without one (s = 0) sometimes drinks tea anyway:
#   s[n] ~ Bernoulli(0.75)
#   tea[n] ~ Bernoulli(s[n] == 1 ? 1 : 0.5)
# Nobody saw whether 21 of the children, chosen completely at random, have an
# ox: their s_obs is missing (s is the truth, to check the results with).
oxen = CSV.read("datasets/oxen.csv", DataFrame)

# define the observed variables tea and s
tea = oxen[:, :tea]

# In Turing a `missing` value on the left of `~` becomes a parameter to sample.
# A missing s[n] would be a discrete parameter, and NUTS needs the gradient of
# the log posterior, which a discrete parameter does not have: `sample` with
# NUTS stops with an error. So the missing values are coded as -1, as in the
# Stan model, and summed out of the likelihood in the model below.
s = coalesce.(oxen[:, :s_obs], -1)

# `Bernoulli(p)` throws an error when p is not between 0 and 1. With automatic
# differentiation that can also happen at the bounds themselves: P(tea | ox) is
# close to 1 here, and when a trajectory of NUTS overshoots, p_drink is rounded
# to exactly 1 while its derivative is not exactly 0, which fails the check and
# would stop the sampling. Without the check such a point only gets a
# log-probability of -Inf, and NUTS rejects it.
unchecked_bernoulli(p) = Bernoulli(p; check_args=false)

# P(ox | tea) by Bayes' rule: σ * P(tea | ox) / P(tea)
function prob_ox(tea, p_drink, p_cheat, σ)
    ox = σ * pdf(unchecked_bernoulli(p_drink), tea)
    no_ox = (1 - σ) * pdf(unchecked_bernoulli(p_cheat), tea)
    return ox / (ox + no_ox)
end

# define the model
# The parameters have the names of the blog post: mind that σ is a probability
# here, not a standard deviation.
@model function missing_oxen(tea, s; N=length(tea))
    # priors
    p_drink ~ Beta(2, 2) # P(tea | ox)
    p_cheat ~ Beta(2, 2) # P(tea | no ox)
    σ ~ Beta(2, 2)       # P(ox)

    # likelihood
    for n in 1:N
        if s[n] == -1
            # ox not seen: s[n] is marginalized (summed out),
            #   P(tea[n]) = σ * P(tea[n] | ox) + (1 - σ) * P(tea[n] | no ox)
            # on the log scale, a log-sum-exp (Stan's `log_mix`)
            Turing.@addlogprob! logaddexp(
                log(σ) + logpdf(unchecked_bernoulli(p_drink), tea[n]),
                log1p(-σ) + logpdf(unchecked_bernoulli(p_cheat), tea[n]),
            )
        else
            # ox seen: both s[n] and tea[n] are data
            s[n] ~ unchecked_bernoulli(σ)
            tea[n] ~ unchecked_bernoulli(s[n] == 1 ? p_drink : p_cheat)
        end
    end

    # the missing values are not lost: P(ox | tea[n]) for every child whose ox
    # was not seen, and the observed s[n] for the others
    return [s[n] == -1 ? prob_ox(tea[n], p_drink, p_cheat, σ) : float(s[n]) for n in 1:N]
end

# instantiate the model
model = missing_oxen(tea, s)

# sample with NUTS, 4 multi-threaded parallel chains, and 2k iters with 1k warmup
chn = sample(model, NUTS(1_000, 0.8), MCMCThreads(), 1_000, 4)
println(DataFrame(summarystats(chn)))

# recover the missing values (Stan's generated quantities)
# `returned` evaluates the model's return value in every posterior draw;
# the mean over the draws is the probability that child n has an ox
p_ox = mean(returned(model, chn))

# the children whose ox was not seen: P(ox) depends only on whether they
# drank tea; `share_with_ox` is the truth in the simulated data
unseen = DataFrame(; tea, ox=oxen[:, :s], p_ox)[s .== -1, :]
println(
    combine(
        groupby(unseen, :tea),
        nrow => :children,
        :p_ox => first => :p_ox,
        :ox => mean => :share_with_ox,
    ),
)

# results (seed 123, target acceptance 0.8, 4 chains, 1000 warmup + 1000 sampling iterations):
# 3×10 DataFrame
#  Row │ param     mean      std        mcse         ess_bulk  ess_tail  rhat     q5        q50       q95
#      │ VarName…  Float64   Float64    Float64      Float64   Float64   Float64  Float64   Float64   Float64
# ─────┼───────────────────────────────────────────────────────────────────────────────────────────────────────
#    1 │ p_drink   0.930968  0.0443442  0.000728335   2870.42   1863.43  1.00039  0.846579  0.939956  0.986645
#    2 │ p_cheat   0.374537  0.133134   0.00254309    2707.9    2530.01  1.00169  0.166045  0.367215  0.603971
#    3 │ σ         0.743718  0.0669944  0.00120802    3048.46   2567.55  1.00194  0.629506  0.748     0.845361
# 2×4 DataFrame
#  Row │ tea    children  p_ox      share_with_ox
#      │ Int64  Int64     Float64   Float64
# ─────┼──────────────────────────────────────────
#    1 │     0         4  0.244714       0.0
#    2 │     1        17  0.876289       0.882353
#
# divergent transitions (all 4 chains): 0
