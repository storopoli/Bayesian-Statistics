// run with 4 chains and 2k iters.
// X data should be scaled to mean 0 and std 1:
// roaches[2:5] <- as.data.frame(scale(roaches[2:5]))
// roaches data
// beta[K] is:
// 1. roach1
// 2. treatment
// 3. senior
// 4. exposure2
// loo_poisson <- poisson_fit$loo()
// loo_compare(loo_poisson, loo_neg_binomial, loo_zero_inflated_poisson, loo_zero_inflated_neg_binomial)
data {
  int<lower=1> N;            // number of observations
  int<lower=1> K;            // number of independent variables
  matrix[N, K] X;            // data matrix
  array[N] int<lower=0> y;   // dependent variable vector
}
parameters {
  real alpha;                // intercept
  vector[K] beta;            // coefficients for independent variables
}
model {
  // priors
  alpha ~ student_t(3, 0, 2.5);
  beta ~ student_t(3, 0, 2.5);

  // likelihood
  y ~ poisson_log(alpha + X * beta);
}
generated quantities {
  vector[N] log_lik;
  for (n in 1:N) {
    log_lik[n] = poisson_log_lpmf(y[n] | alpha + X[n] * beta);
  }
}
// results (CmdStan 2.40.0, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.8):
// (table truncated to the key parameters: alpha, beta)
// Inference for Stan model: _17_model_comparison_poisson_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
// Warmup took (0.16, 0.17, 0.19, 0.15) seconds, 0.67 seconds total
// Sampling took (0.58, 0.58, 0.56, 0.59) seconds, 2.3 seconds total
//
//                      Mean      MCSE    StdDev       MAD         5%        50%        95%  ESS_bulk  ESS_tail  ESS_bulk/s  R_hat
//
// lp__             1.76e+04  3.64e-02  1.57e+00  1.37e+00   1.76e+04   1.76e+04   1.76e+04      1943      2387         841   1.00
// accept_stat__    9.12e-01  1.47e-03  1.00e-01  7.19e-02   7.03e-01   9.46e-01   1.00e+00      5083      4082        2201   1.01
// stepsize__       5.85e-01       nan  2.13e-02  2.56e-02   5.62e-01   5.82e-01   6.14e-01       nan       nan         nan    nan
// treedepth__      2.67e+00  9.49e-03  4.77e-01  0.00e+00   2.00e+00   3.00e+00   3.00e+00      2706      2729        1172   1.01
// n_leapfrog__     6.30e+00  3.16e-02  1.75e+00  0.00e+00   3.00e+00   7.00e+00   7.00e+00      3149      3067        1364   1.00
// divergent__      0.00e+00       nan  0.00e+00  0.00e+00   0.00e+00   0.00e+00   0.00e+00       nan       nan         nan    nan
// energy__        -1.76e+04  5.37e-02  2.18e+00  2.04e+00  -1.76e+04  -1.76e+04  -1.76e+04      1688      2186         731   1.00
//
// alpha            2.98e+00  2.22e-04  1.44e-02  1.44e-02   2.96e+00   2.98e+00   3.00e+00      4333      2838        1877   1.00
// beta[1]          4.91e-01  1.03e-04  6.64e-03  6.56e-03   4.80e-01   4.91e-01   5.02e-01      4251      2976        1841  1.000
// beta[2]         -2.52e-01  1.71e-04  1.21e-02  1.24e-02  -2.72e-01  -2.53e-01  -2.32e-01      5028      2696        2177   1.00
// beta[3]         -1.75e-01  2.31e-04  1.55e-02  1.54e-02  -2.01e-01  -1.75e-01  -1.50e-01      4510      3061        1953   1.00
// beta[4]          5.11e-02  1.60e-04  1.15e-02  1.16e-02   3.15e-02   5.17e-02   6.96e-02      5131      2912        2222   1.00
//
// Samples were drawn using hmc with nuts.
// diagnostics: 0 of 4000 divergent transitions; 0 of 4000 transitions hit max treedepth (10).
// diagnose: Treedepth satisfactory for all transitions.
// diagnose: No divergent transitions found.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete, no problems detected.
//
// loo results (PSIS-LOO on log_lik, same algorithm as loo::loo / loo_compare;
// model1 = poisson, model2 = negative binomial, model3 = zero-inflated poisson,
// model4 = zero-inflated negative binomial):
//       elpd_diff se_diff
// model2       0.0     0.0
// model4      -0.7     0.5
// model3   -3654.5   546.6
// model1   -5359.6   717.2
// elpd_loo (SE): model1 -6257.4 (735.5), model2 -897.8 (37.9), model3 -4552.3 (567.6), model4 -898.5 (37.8)
// Pareto k > 0.7: model1 14, model2 1, model3 14, model4 1 observations (the Poisson models are badly misspecified)
