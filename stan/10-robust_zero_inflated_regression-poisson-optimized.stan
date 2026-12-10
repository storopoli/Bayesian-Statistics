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
// split the data into zero and positive counts once, so that the positive
// counts can use a single vectorized GLM call and only the zeros need the
// mixture (log_sum_exp) treatment:
transformed data {
  int N_zero = 0;              // number of zero counts
  for (n in 1:N) {
    if (y[n] == 0) N_zero += 1;
  }
  int N_pos = N - N_zero;      // number of positive counts
  // sorting y ascending puts the zeros first (y >= 0)
  array[N] int ord = sort_indices_asc(y);
  matrix[N_zero, K] X_zero = X[ord[1:N_zero]];
  matrix[N_pos, K] X_pos = X[ord[(N_zero + 1):N]];
  array[N_pos] int<lower=1> y_pos = y[ord[(N_zero + 1):N]];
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
  real log_gamma = log(gamma);     // log P(structural zero)
  real log1m_gamma = log1m(gamma); // log P(not a structural zero)
  // positive counts: not structural zeros, one vectorized GLM call
  target += N_pos * log1m_gamma + poisson_log_glm_lpmf(y_pos | X_pos, alpha, beta);
  // zeros: structural zero or a zero from the count distribution
  vector[N_zero] eta_zero = alpha + X_zero * beta;
  for (n in 1:N_zero) {
    target += log_sum_exp(log_gamma,
                          log1m_gamma + poisson_log_lpmf(0 | eta_zero[n]));
  }
}
// results (CmdStan 2.40.0, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.8):
// Inference for Stan model: _10_robust_zero_inflated_regression_poisson_optimized_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
// Warmup took (0.38, 0.42, 0.51, 0.62) seconds, 1.9 seconds total
// Sampling took (0.37, 0.46, 0.36, 0.50) seconds, 1.7 seconds total
//
//                      Mean      MCSE    StdDev       MAD         5%        50%        95%  ESS_bulk  ESS_tail  ESS_bulk/s  R_hat
//
// lp__            -4.41e+03  4.26e-02  1.71e+00  1.54e+00  -4.41e+03  -4.41e+03  -4.40e+03      1635      2686         968   1.00
// accept_stat__       0.922  1.27e-03  8.95e-02  6.16e-02      0.732      0.954       1.00      5078      3839        3006   1.00
// stepsize__          0.541       nan  1.98e-02  2.07e-02      0.514      0.541      0.570       nan       nan         nan    nan
// treedepth__          2.82  6.47e-03  3.87e-01  0.00e+00       2.00       3.00       3.00      3589      3580        2125   1.00
// n_leapfrog__         6.73  2.54e-02  1.54e+00  0.00e+00       3.00       7.00       7.00      3583      3499        2121  1.000
// divergent__         0.000       nan  0.00e+00  0.00e+00      0.000      0.000      0.000       nan       nan         nan    nan
// energy__             4409  6.13e-02  2.43e+00  2.34e+00       4405       4408       4413      1573      2445         932   1.00
//
// alpha            3.41e+00  2.19e-04  1.50e-02  1.49e-02   3.38e+00   3.41e+00   3.43e+00      4757      2859        2817   1.00
// beta[1]          3.87e-01  9.62e-05  7.07e-03  6.89e-03   3.75e-01   3.87e-01   3.99e-01      5431      2949        3216  1.000
// beta[2]         -2.15e-01  1.54e-04  1.22e-02  1.21e-02  -2.36e-01  -2.15e-01  -1.95e-01      6252      2919        3702   1.00
// beta[3]         -7.72e-02  2.01e-04  1.54e-02  1.57e-02  -1.03e-01  -7.70e-02  -5.24e-02      5951      2911        3523   1.00
// beta[4]          3.26e-02  1.49e-04  1.12e-02  1.14e-02   1.41e-02   3.28e-02   5.06e-02      5752      2918        3406   1.00
// gamma            3.59e-01  4.53e-04  2.95e-02  2.94e-02   3.12e-01   3.59e-01   4.08e-01      4274      2305        2531   1.00
//
// Samples were drawn using hmc with nuts.
// diagnostics: 0 of 4000 divergent transitions; 0 of 4000 transitions hit max treedepth (10).
// diagnose: Treedepth satisfactory for all transitions.
// diagnose: No divergent transitions found.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete, no problems detected.
