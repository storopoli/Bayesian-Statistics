// run with 4 chains and 2k iters.
// X data should be scaled to mean 0 and std 1:
// roaches[2:5] <- as.data.frame(scale(roaches[2:5]))
// roaches data
// beta[K] is:
// 1. roach1
// 2. treatment
// 3. senior
// 4. exposure2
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
  y ~ poisson_log_glm(X, alpha, beta);
}
// results (CmdStan 2.40.0, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.8):
// Inference for Stan model: _05_poisson_regression_optimized_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
// Warmup took (0.11, 0.11, 0.11, 0.13) seconds, 0.47 seconds total
// Sampling took (0.12, 0.12, 0.16, 0.12) seconds, 0.52 seconds total
//
//                      Mean      MCSE    StdDev       MAD         5%        50%        95%  ESS_bulk  ESS_tail  ESS_bulk/s  R_hat
//
// lp__             1.76e+04  3.64e-02  1.56e+00  1.38e+00   1.76e+04   1.76e+04   1.76e+04      1927      2734        3706   1.00
// accept_stat__    9.24e-01  1.23e-03  8.72e-02  6.10e-02   7.43e-01   9.55e-01   1.00e+00      5431      3919       10445   1.00
// stepsize__       5.39e-01       nan  8.84e-03  3.18e-03   5.24e-01   5.43e-01   5.45e-01       nan       nan         nan    nan
// treedepth__      2.73e+00  7.56e-03  4.49e-01  0.00e+00   2.00e+00   3.00e+00   3.00e+00      3523      3564        6775  1.000
// n_leapfrog__     6.55e+00  2.93e-02  1.83e+00  0.00e+00   3.00e+00   7.00e+00   7.00e+00      3975      4136        7645   1.00
// divergent__      0.00e+00       nan  0.00e+00  0.00e+00   0.00e+00   0.00e+00   0.00e+00       nan       nan         nan    nan
// energy__        -1.76e+04  5.71e-02  2.20e+00  2.14e+00  -1.76e+04  -1.76e+04  -1.76e+04      1513      2450        2910   1.00
//
// alpha            2.98e+00  2.11e-04  1.43e-02  1.45e-02   2.96e+00   2.98e+00   3.00e+00      4672      3107        8985   1.00
// beta[1]          4.91e-01  1.01e-04  6.87e-03  6.88e-03   4.80e-01   4.91e-01   5.02e-01      4686      3259        9012  1.000
// beta[2]         -2.53e-01  1.68e-04  1.21e-02  1.24e-02  -2.72e-01  -2.53e-01  -2.33e-01      5254      2884       10105   1.00
// beta[3]         -1.75e-01  2.31e-04  1.57e-02  1.59e-02  -2.01e-01  -1.75e-01  -1.50e-01      4575      2830        8799   1.00
// beta[4]          5.17e-02  1.66e-04  1.17e-02  1.19e-02   3.21e-02   5.17e-02   7.06e-02      5019      2912        9652   1.00
//
// Samples were drawn using hmc with nuts.
// diagnostics: 0 of 4000 divergent transitions; 0 of 4000 transitions hit max treedepth (10).
// diagnose: Treedepth satisfactory for all transitions.
// diagnose: No divergent transitions found.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete, no problems detected.
