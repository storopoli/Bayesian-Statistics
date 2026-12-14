using Turing
using CSV
using DataFrames
using StatsBase
using StatsFuns: logsumexp, softmax, loggamma

# reproducibility
using Random: seed!

seed!(123)

# load data
# the number of coal-mining disasters (explosions with 10 or more deaths) in
# the United Kingdom in each of the 112 years from 1851 to 1962 (Jarrett, 1979).
# The dates are the `coal` data of the R package boot, counted per year;
# 1962 ends on March 22nd.
coal = CSV.read("datasets/coal.csv", DataFrame)

# define the observed variable D, the number of disasters in each year
D = coal[:, :disasters]

# Change-point model of the Stan User's Guide ("Latent Discrete Parameters"):
# the disasters happen at an early rate e until some year, and at a late rate
# l from year s on,
#   s ~ DiscreteUniform(1, T)
#   D[t] ~ Poisson(t < s ? e : l)
# The change point s is a latent discrete parameter. NUTS needs the gradient
# of the log posterior and a discrete s has none: with `s ~ DiscreteUniform(1, T)`
# in the model, `sample` with NUTS stops with an error. So s is marginalized:
# summed out of the likelihood,
#   p(D | e, l) = sum over s of 1 / T * prod over t of Poisson(D[t] | t < s ? e : l)
# Unlike the component of a mixture (17-latent_mixture-faithful.jl), s is one
# variable shared by all observations: the likelihood is a single sum of T
# terms instead of a product of N small sums.

# lp[s] = log p(s, D | e, l), for every s in 1:T.
# Computing each of the T terms by itself takes T^2 evaluations of the Poisson
# log-pmf. The cumulative sums lp_e and lp_l need 2 T of them:
# lp[s] = log(1 / T) + (the years before s at rate e) + (the years from s on at rate l).
function change_point_log_joint(D, e, l)
    T = length(D)
    # lp_e[t] and lp_l[t]: log likelihood of years 1 to t at rate e and at rate l
    lp_e = cumsum(logpdf.(Poisson(e), D))
    lp_l = cumsum(logpdf.(Poisson(l), D))
    return map(1:T) do s
        before = s == 1 ? zero(e) : lp_e[s - 1]
        from_s_on = s == 1 ? lp_l[T] : lp_l[T] - lp_l[s - 1]
        -log(T) + before + from_s_on
    end
end

# define the model
@model function change_point(D)
    # priors
    e ~ Exponential(1) # early rate: disasters per year before year s
    l ~ Exponential(1) # late rate: disasters per year from year s on

    # likelihood, with s summed out
    lp = change_point_log_joint(D, e, l)
    Turing.@addlogprob! logsumexp(lp)

    # s is not lost: by Bayes' rule, softmax(lp) is P(s | D, e, l)
    return softmax(lp)
end

# instantiate the model
model = change_point(D)

# sample with NUTS, 4 multi-threaded parallel chains, and 2k iters with 1k warmup
chn = sample(model, NUTS(1_000, 0.8), MCMCThreads(), 1_000, 4)
println(DataFrame(summarystats(chn)))

# recover the change point (Stan's generated quantities)
# `returned` evaluates the model's return value in every posterior draw;
# the mean over the draws is P(s | D). Normalize in every draw (the softmax)
# and then average: averaging exp.(lp) over the draws and normalizing
# afterwards is not the same, and is wrong.
p_s = mean(returned(model, chn))
change = DataFrame(; year=coal[:, :year], p_s)
println(first(sort(change, :p_s; rev=true), 5))
println(
    "posterior mean of the first year at the late rate: ",
    sum(change.year .* change.p_s),
)

# check: with Exponential(1) priors both rates can be integrated out by hand
# (they are conjugate to the Poisson), which leaves the exact posterior of s:
#   P(s | D) ∝ Γ(S_e + 1) / (n_e + 1)^(S_e + 1) * Γ(S_l + 1) / (n_l + 1)^(S_l + 1)
# where n_e and S_e are the number of years before s and their disasters, and
# n_l and S_l the same from year s on.
function exact_change_point(D)
    T = length(D)
    lp = map(1:T) do s
        n_e, S_e = s - 1, sum(D[1:(s - 1)])
        n_l, S_l = T - s + 1, sum(D[s:T])
        loggamma(S_e + 1) - (S_e + 1) * log(n_e + 1) + loggamma(S_l + 1) -
        (S_l + 1) * log(n_l + 1)
    end
    return softmax(lp)
end
println(
    "largest difference to the exact posterior of s: ",
    maximum(abs.(p_s .- exact_change_point(D))),
)

# results (seed 123, target acceptance 0.8, 4 chains, 1000 warmup + 1000 sampling iterations):
# 2×10 DataFrame
#  Row │ param     mean      std       mcse        ess_bulk  ess_tail  rhat     q5       q50       q95
#      │ VarName…  Float64   Float64   Float64     Float64   Float64   Float64  Float64  Float64   Float64
# ─────┼───────────────────────────────────────────────────────────────────────────────────────────────────
#    1 │ e         3.05772   0.28621   0.005142     3128.56   2533.33  1.00048  2.60562  3.0457    3.5495
#    2 │ l         0.920685  0.115986  0.00193201   3537.36   2500.96  1.0001   0.73698  0.916095  1.11947
# 5×2 DataFrame
#  Row │ year   p_s
#      │ Int64  Float64
# ─────┼──────────────────
#    1 │  1892  0.245821
#    2 │  1891  0.184814
#    3 │  1890  0.142741
#    4 │  1893  0.0994732
#    5 │  1888  0.0921054
# posterior mean of the first year at the late rate: 1891.09387502508
# largest difference to the exact posterior of s: 0.0012844077899316214
#
# divergent transitions (all 4 chains): 0
