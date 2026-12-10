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
  int<lower=1> N;               // number of observations
  int<lower=1> K;               // number of independent variables
  matrix[N, K] X;               // data matrix
  array[N] int<lower=0> y;      // dependent variable vector
}
parameters {
  real alpha;                   // intercept
  vector[K] beta;               // coefficients for independent variables
  real<lower=0, upper=1> gamma; // zero-inflation probability (P of a structural zero)
}
model {
  // priors
  alpha ~ student_t(3, 0, 2.5);
  beta ~ student_t(3, 0, 2.5);
  gamma ~ beta(1, 1);

  // likelihood
  for (n in 1:N) {
    if (y[n] == 0) {
      target += log_sum_exp(bernoulli_lpmf(1 | gamma),
                            bernoulli_lpmf(0 | gamma) +
                            poisson_log_lpmf(y[n] | alpha + X[n] * beta));
    } else {
      target += bernoulli_lpmf(0 | gamma) +
                poisson_log_lpmf(y[n] | alpha + X[n] * beta);
    }
  }
}
// results (CmdStan 2.40.0, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.8):
// Inference for Stan model: _10_robust_zero_inflated_regression_poisson_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
// Warmup took (1.5, 1.2, 1.6, 1.6) seconds, 5.9 seconds total
// Sampling took (1.7, 1.4, 1.6, 1.6) seconds, 6.4 seconds total
//
//                      Mean      MCSE    StdDev       MAD         5%        50%        95%  ESS_bulk  ESS_tail  ESS_bulk/s  R_hat
//
// lp__            -4.41e+03  3.91e-02  1.70e+00  1.53e+00  -4.41e+03  -4.41e+03  -4.40e+03      1952      2865         307   1.00
// accept_stat__       0.922  1.27e-03  8.91e-02  6.27e-02      0.733      0.952       1.00      5149      3985         810   1.00
// stepsize__          0.542       nan  2.76e-02  3.13e-02      0.503      0.541      0.581       nan       nan         nan    nan
// treedepth__          2.81  6.83e-03  3.93e-01  0.00e+00       2.00       3.00       3.00      3368      3381         530   1.01
// n_leapfrog__         6.72  2.60e-02  1.54e+00  0.00e+00       3.00       7.00       7.00      3542      3533         557   1.00
// divergent__         0.000       nan  0.00e+00  0.00e+00      0.000      0.000      0.000       nan       nan         nan    nan
// energy__             4409  5.98e-02  2.40e+00  2.30e+00       4405       4408       4413      1646      2493         259   1.00
//
// alpha            3.41e+00  2.06e-04  1.47e-02  1.49e-02   3.38e+00   3.41e+00   3.43e+00      5143      3124         809   1.00
// beta[1]          3.87e-01  9.53e-05  7.03e-03  7.08e-03   3.75e-01   3.87e-01   3.98e-01      5461      3109         859   1.00
// beta[2]         -2.15e-01  1.62e-04  1.22e-02  1.24e-02  -2.35e-01  -2.15e-01  -1.95e-01      5730      3111         901   1.00
// beta[3]         -7.72e-02  2.04e-04  1.54e-02  1.50e-02  -1.03e-01  -7.68e-02  -5.22e-02      5757      3382         905   1.00
// beta[4]          3.23e-02  1.62e-04  1.11e-02  1.09e-02   1.34e-02   3.27e-02   4.99e-02      4853      2743         763   1.00
// gamma            3.59e-01  3.83e-04  2.87e-02  2.93e-02   3.13e-01   3.59e-01   4.07e-01      5700      3092         896   1.00
//
// Samples were drawn using hmc with nuts.
// diagnostics: 0 of 4000 divergent transitions; 0 of 4000 transitions hit max treedepth (10).
// diagnose: Treedepth satisfactory for all transitions.
// diagnose: No divergent transitions found.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete, no problems detected.
