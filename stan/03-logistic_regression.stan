// run with 4 chains and 2k iters.
// X data should be scaled to mean 0 and std 1:
// wells[2:5] <- as.data.frame(scale(wells[2:5]))
// wells data
// beta[K] is:
// 1. arsenic
// 2. dist
// 3. assoc
// 4. educ
data {
  int<lower=1> N;                     // number of observations
  int<lower=1> K;                     // number of independent variables
  matrix[N, K] X;                     // data matrix
  array[N] int<lower=0, upper=1> y;   // dependent variable vector
}
parameters {
  real alpha;                         // intercept
  vector[K] beta;                     // coefficients for independent variables
}
model {
  // priors
  alpha ~ student_t(3, 0, 2.5);
  beta ~ student_t(3, 0, 2.5);

  // likelihood
  y ~ bernoulli_logit(alpha + X * beta);
  // you could also do binomial_logit(n, logitp) if you can group the successes
}
// results (CmdStan 2.40.0, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.8):
// Inference for Stan model: _03_logistic_regression_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
// Warmup took (2.9, 2.8, 2.9, 2.8) seconds, 11 seconds total
// Sampling took (1.7, 1.8, 1.9, 1.9) seconds, 7.2 seconds total
//
//                      Mean      MCSE    StdDev       MAD         5%        50%        95%  ESS_bulk  ESS_tail  ESS_bulk/s  R_hat
//
// lp__            -1.96e+03  3.74e-02  1.58e+00  1.42e+00  -1.96e+03  -1.96e+03  -1.95e+03      1805      2602         251   1.00
// accept_stat__       0.912  1.42e-03  9.83e-02  7.09e-02      0.707      0.947       1.00      5202      3908         723   1.01
// stepsize__          0.694       nan  5.60e-02  1.72e-02      0.647      0.669      0.789       nan       nan         nan    nan
// treedepth__          2.57  6.39e-02  5.02e-01  0.00e+00       2.00       3.00       3.00       163       171        22.7   1.02
// n_leapfrog__         5.83       nan  1.83e+00  0.00e+00       3.00       7.00       7.00       247       261        34.3   1.02
// divergent__         0.000       nan  0.00e+00  0.00e+00      0.000      0.000      0.000       nan       nan         nan    nan
// energy__             1959  5.54e-02  2.21e+00  2.08e+00       1956       1959       1963      1608      1962         223   1.00
//
// alpha            3.37e-01  5.17e-04  3.83e-02  3.89e-02   2.73e-01   3.37e-01   4.00e-01      5510      3251         766   1.00
// beta[1]          5.19e-01  6.81e-04  4.56e-02  4.50e-02   4.43e-01   5.18e-01   5.94e-01      4517      3102         628   1.00
// beta[2]         -3.47e-01  6.38e-04  4.00e-02  4.04e-02  -4.13e-01  -3.47e-01  -2.83e-01      3990      2683         555   1.00
// beta[3]         -6.09e-02  5.48e-04  3.78e-02  3.77e-02  -1.23e-01  -6.09e-02   2.08e-03      4791      2455         666   1.00
// beta[4]          1.71e-01  5.38e-04  3.84e-02  3.77e-02   1.08e-01   1.71e-01   2.34e-01      5148      2845         715   1.00
//
// Samples were drawn using hmc with nuts.
// diagnostics: 0 of 4000 divergent transitions; 0 of 4000 transitions hit max treedepth (10).
// diagnose: Treedepth satisfactory for all transitions.
// diagnose: No divergent transitions found.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete, no problems detected.
