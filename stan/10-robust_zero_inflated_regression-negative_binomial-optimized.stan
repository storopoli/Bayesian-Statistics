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
  real<lower=0> phi;            // reciprocal dispersion (precision) of the negative binomial
}
model {
  // priors
  alpha ~ student_t(3, 0, 2.5);
  beta ~ student_t(3, 0, 2.5);
  gamma ~ beta(1, 1);
  phi ~ gamma(0.01, 0.01);     // shape = rate = 0.01, heavy-tailed positive prior on phi

  // likelihood
  real log_gamma = log(gamma);     // log P(structural zero)
  real log1m_gamma = log1m(gamma); // log P(not a structural zero)
  // positive counts: not structural zeros, one vectorized GLM call
  target += N_pos * log1m_gamma + neg_binomial_2_log_glm_lpmf(y_pos | X_pos, alpha, beta, phi);
  // zeros: structural zero or a zero from the count distribution
  vector[N_zero] eta_zero = alpha + X_zero * beta;
  for (n in 1:N_zero) {
    target += log_sum_exp(log_gamma,
                          log1m_gamma + neg_binomial_2_log_lpmf(0 | eta_zero[n], phi));
  }
}
// results (CmdStan 2.40.0, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.8):
// Inference for Stan model: _10_robust_zero_inflated_regression_negative_binomial_optimized_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
// Warmup took (1.6, 1.3, 1.3, 1.6) seconds, 5.7 seconds total
// Sampling took (1.3, 1.0, 1.3, 1.6) seconds, 5.1 seconds total
//
//                      Mean      MCSE    StdDev       MAD         5%        50%        95%  ESS_bulk  ESS_tail  ESS_bulk/s  R_hat
//
// lp__            -8.98e+02  4.87e-02  1.93e+00  1.78e+00  -9.02e+02  -8.98e+02  -8.96e+02      1676      2268         328   1.00
// accept_stat__       0.862  5.43e-03  2.07e-01  7.17e-02      0.352      0.945       1.00      2054      1844         402   1.01
// stepsize__          0.408       nan  2.60e-02  1.21e-02      0.386      0.397      0.452       nan       nan         nan    nan
// treedepth__          3.08       nan  4.22e-01  0.00e+00       3.00       3.00       4.00       152       217        29.7   1.03
// n_leapfrog__         9.23  7.52e-01  3.84e+00  0.00e+00       7.00       7.00       15.0      65.3      66.3        12.8   1.04
// divergent__         0.000       nan  0.00e+00  0.00e+00      0.000      0.000      0.000       nan       nan         nan    nan
// energy__              902  7.14e-02  2.66e+00  2.55e+00        898        901        906      1449      1977         283   1.00
//
// alpha            2.90e+00  2.65e-03  1.33e-01  1.31e-01   2.69e+00   2.90e+00   3.12e+00      2559      2263         501   1.00
// beta[1]          9.24e-01  3.47e-03  1.83e-01  1.82e-01   6.40e-01   9.10e-01   1.24e+00      2786      2787         545   1.00
// beta[2]         -3.68e-01  2.05e-03  1.21e-01  1.22e-01  -5.69e-01  -3.65e-01  -1.73e-01      3557      2991         696   1.00
// beta[3]         -1.43e-01  2.17e-03  1.25e-01  1.25e-01  -3.50e-01  -1.42e-01   5.74e-02      3324      2521         650   1.00
// beta[4]          1.79e-01  3.75e-03  1.90e-01  1.91e-01  -1.08e-01   1.65e-01   5.10e-01      2827      2368         553   1.00
// gamma            6.33e-02  1.33e-03  5.02e-02  4.88e-02   4.14e-03   5.23e-02   1.62e-01      1353      1817         265   1.00
// phi              3.02e-01  1.22e-03  4.44e-02  3.99e-02   2.42e-01   2.97e-01   3.86e-01      1602      1251         314   1.00
//
// Samples were drawn using hmc with nuts.
// diagnostics: 0 of 4000 divergent transitions; 0 of 4000 transitions hit max treedepth (10).
// diagnose: Treedepth satisfactory for all transitions.
// diagnose: No divergent transitions found.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete, no problems detected.
