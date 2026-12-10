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
  y ~ poisson_log(alpha + X * beta);
}
// results (CmdStan 2.40.0, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.8):
// Inference for Stan model: _05_poisson_regression_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
// Warmup took (0.15, 0.12, 0.13, 0.13) seconds, 0.53 seconds total
// Sampling took (0.15, 0.16, 0.15, 0.15) seconds, 0.60 seconds total
//
//                      Mean      MCSE    StdDev       MAD         5%        50%        95%  ESS_bulk  ESS_tail  ESS_bulk/s  R_hat
//
// lp__             1.76e+04  3.54e-02  1.56e+00  1.44e+00   1.76e+04   1.76e+04   1.76e+04      1926      2983        3199   1.00
// accept_stat__    9.16e-01  1.40e-03  9.70e-02  6.80e-02   7.13e-01   9.50e-01   1.00e+00      5220      3887        8672   1.00
// stepsize__       5.67e-01       nan  1.83e-02  1.96e-02   5.42e-01   5.67e-01   5.94e-01       nan       nan         nan    nan
// treedepth__      2.70e+00  8.10e-03  4.64e-01  0.00e+00   2.00e+00   3.00e+00   3.00e+00      3352      3439        5569   1.00
// n_leapfrog__     6.43e+00  2.91e-02  1.78e+00  0.00e+00   3.00e+00   7.00e+00   7.00e+00      3739      3619        6211   1.00
// divergent__      0.00e+00       nan  0.00e+00  0.00e+00   0.00e+00   0.00e+00   0.00e+00       nan       nan         nan    nan
// energy__        -1.76e+04  5.26e-02  2.19e+00  2.16e+00  -1.76e+04  -1.76e+04  -1.76e+04      1754      2813        2914   1.00
//
// alpha            2.98e+00  2.17e-04  1.45e-02  1.44e-02   2.96e+00   2.98e+00   3.00e+00      4453      2975        7397   1.00
// beta[1]          4.91e-01  9.86e-05  6.86e-03  6.95e-03   4.80e-01   4.91e-01   5.02e-01      4969      3351        8255   1.00
// beta[2]         -2.52e-01  1.75e-04  1.22e-02  1.21e-02  -2.73e-01  -2.52e-01  -2.32e-01      4911      2984        8157   1.00
// beta[3]         -1.75e-01  2.12e-04  1.56e-02  1.55e-02  -2.01e-01  -1.75e-01  -1.51e-01      5466      3062        9079   1.00
// beta[4]          5.16e-02  1.58e-04  1.15e-02  1.14e-02   3.23e-02   5.18e-02   7.03e-02      5307      2914        8816   1.00
//
// Samples were drawn using hmc with nuts.
// diagnostics: 0 of 4000 divergent transitions; 0 of 4000 transitions hit max treedepth (10).
// diagnose: Treedepth satisfactory for all transitions.
// diagnose: No divergent transitions found.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete, no problems detected.
