// run with 4 chains and 2k iters.
// coal data: the number of coal-mining disasters (explosions with 10 or more
// deaths) in the United Kingdom in each of the T = 112 years from 1851 to 1962
// (Jarrett, 1979); year t of the data is 1850 + t. The dates are the `coal`
// data of the R package boot, counted per year; 1962 ends on March 22nd.
// Change-point model of the Stan User's Guide ("Latent Discrete Parameters"):
// the disasters happen at an early rate e until some year, and at a late rate
// l from year s on,
//   s ~ uniform over 1, ..., T
//   D[t] ~ poisson(t < s ? e : l)
// The change point s is a latent discrete parameter. Stan has no discrete
// parameters (NUTS needs the gradient of the log posterior), so s is
// marginalized: summed out of the likelihood,
//   p(D | e, l) = sum over s of 1 / T * prod over t of poisson(D[t] | t < s ? e : l)
// Unlike the component of a mixture (17-latent_mixture.stan), s is one
// variable shared by all observations: the likelihood is a single sum of T
// terms instead of a product of N small sums.
functions {
  // lp[s] = log p(s, D | e, l), for every s in 1:T.
  // Computing each of the T terms by itself takes T^2 evaluations of
  // poisson_lpmf. The cumulative sums lp_e and lp_l need 2 T of them:
  // lp[s] = log(1 / T) + (the years before s at rate e) + (the years from s on at rate l).
  vector change_point_log_joint(array[] int D, real e, real l) {
    int T = size(D);
    vector[T + 1] lp_e;   // lp_e[t + 1]: log likelihood of years 1 to t at rate e
    vector[T + 1] lp_l;   // lp_l[t + 1]: log likelihood of years 1 to t at rate l
    lp_e[1] = 0;
    lp_l[1] = 0;
    for (t in 1:T) {
      lp_e[t + 1] = lp_e[t] + poisson_lpmf(D[t] | e);
      lp_l[t + 1] = lp_l[t] + poisson_lpmf(D[t] | l);
    }
    return rep_vector(-log(T) + lp_l[T + 1], T) + head(lp_e, T) - head(lp_l, T);
  }
}
data {
  int<lower=1> T;                 // number of years
  array[T] int<lower=0> D;        // number of disasters in each year
}
parameters {
  real<lower=0> e;                // early rate: disasters per year before year s
  real<lower=0> l;                // late rate: disasters per year from year s on
}
model {
  // priors
  e ~ exponential(1);
  l ~ exponential(1);

  // likelihood, with s summed out
  target += log_sum_exp(change_point_log_joint(D, e, l));
}
generated quantities {
  // s is not lost: by Bayes' rule, softmax(lp) is P(s | D, e, l), and its
  // posterior mean is P(s | D). Normalize in every draw and then average:
  // averaging exp(lp) over the draws and normalizing afterwards is not the
  // same, and is wrong.
  vector[T] p_s;
  // A draw of s, for comparison: the expectations above use every possible
  // value of s in every draw, so they are much more precise than counting
  // how often each value is drawn.
  int<lower=1, upper=T> s;
  {
    vector[T] lp = change_point_log_joint(D, e, l);
    p_s = softmax(lp);
    s = categorical_logit_rng(lp);
  }
}
// results (CmdStan 2.40.0, seed 123, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.8):
// Inference for Stan model: _19_latent_change_point_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
//                     Mean      MCSE    StdDev       MAD        5%       50%       95%  ESS_bulk  ESS_tail  R_hat
//
// lp__           -1.76e+02  2.52e-02  1.04e+00  7.34e-01 -1.78e+02 -1.76e+02 -1.75e+02      1869      2377   1.00
// accept_stat__      0.919  1.41e-03  9.71e-02  6.89e-02     0.709     0.954      1.00      4880      3830   1.00
// stepsize__         0.855       nan  3.91e-02  3.39e-02     0.812     0.846     0.917       nan       nan    nan
// treedepth__         1.93       nan  5.66e-01  0.00e+00      1.00      2.00      3.00       487      73.8   1.02
// n_leapfrog__        3.77  3.46e-02  1.91e+00  0.00e+00      1.00      3.00      7.00      3404      3292   1.01
// divergent__        0.000       nan  0.00e+00  0.00e+00     0.000     0.000     0.000       nan       nan    nan
// energy__             177  3.77e-02  1.45e+00  1.25e+00       175       177       180      1564      2031   1.00
//
// e               3.06e+00  4.74e-03  2.86e-01  2.85e-01  2.61e+00  3.05e+00  3.56e+00      3654      2458   1.00
// l               9.21e-01  2.11e-03  1.20e-01  1.17e-01  7.27e-01  9.16e-01  1.12e+00      3180      2073   1.00
// p_s[38]         9.28e-02  7.64e-04  4.35e-02  4.60e-02  2.96e-02  8.82e-02  1.72e-01      3134      2200   1.00
// p_s[39]         3.46e-02  2.21e-04  1.24e-02  1.36e-02  1.41e-02  3.46e-02  5.45e-02      3097      2186   1.00
// p_s[40]         1.43e-01  4.95e-04  2.53e-02  2.26e-02  9.17e-02  1.49e-01  1.72e-01      3067      2428   1.00
// p_s[41]         1.84e-01  4.10e-04  1.95e-02  1.68e-02  1.47e-01  1.87e-01  2.10e-01      2450      2529   1.00
// p_s[42]         2.45e-01  8.75e-04  4.81e-02  4.58e-02  1.59e-01  2.50e-01  3.17e-01      3017      2714   1.00
// p_s[43]         9.90e-02  5.01e-04  2.87e-02  3.24e-02  4.80e-02  1.01e-01  1.41e-01      3112      2306   1.00
// p_s[44]         4.13e-02  3.07e-04  1.78e-02  1.96e-02  1.40e-02  4.00e-02  7.19e-02      3387      2614   1.00
// p_s[45]         1.77e-02  1.84e-04  1.04e-02  1.04e-02  4.02e-03  1.58e-02  3.75e-02      3465      2470   1.00
// s               4.11e+01  3.85e-02  2.47e+00  1.48e+00  3.70e+01  4.10e+01  4.60e+01      4130      3987   1.00
// (the other p_s are left out: p_s[38] to p_s[45] are the years 1888 to 1895.
// s is the index of the year: its mean of 41.1 is the year 1891.)
//
// Samples were drawn using hmc with nuts.
// diagnostics: 0 of 4000 divergent transitions; 0 of 4000 transitions hit max treedepth (10).
// diagnose: Treedepth satisfactory for all transitions.
// diagnose: No divergent transitions found.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete, no problems detected.
