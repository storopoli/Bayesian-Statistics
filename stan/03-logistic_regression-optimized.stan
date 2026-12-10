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
  y ~ bernoulli_logit_glm(X, alpha, beta);
  // binomial_logit_glm(n, X, alpha, beta) (Stan >= 2.34) can be used if you can group the successes
}
// results (CmdStan 2.40.0, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.8):
// Inference for Stan model: _03_logistic_regression_optimized_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
// Warmup took (1.4, 0.96, 1.4, 1.0) seconds, 4.8 seconds total
// Sampling took (1.4, 1.4, 1.2, 1.3) seconds, 5.2 seconds total
//
//                      Mean      MCSE    StdDev       MAD         5%        50%        95%  ESS_bulk  ESS_tail  ESS_bulk/s  R_hat
//
// lp__            -1.96e+03  3.22e-02  1.53e+00  1.36e+00  -1.96e+03  -1.96e+03  -1.95e+03      2238      3094         427   1.00
// accept_stat__       0.889  8.73e-03  1.19e-01  9.80e-02      0.650      0.928       1.00      4911      4044         937   1.01
// stepsize__          0.764       nan  6.64e-02  5.00e-02      0.659      0.778      0.843       nan       nan         nan    nan
// treedepth__          2.42  1.02e-01  5.04e-01  0.00e+00       2.00       2.00       3.00      59.7      57.2        11.4   1.05
// n_leapfrog__         5.27  3.56e-01  1.99e+00  0.00e+00       3.00       7.00       7.00      84.7      76.0        16.2   1.04
// divergent__         0.000       nan  0.00e+00  0.00e+00      0.000      0.000      0.000       nan       nan         nan    nan
// energy__             1959  5.16e-02  2.18e+00  2.08e+00       1956       1959       1963      1791      2617         342   1.00
//
// alpha            3.38e-01  5.67e-04  3.78e-02  3.82e-02   2.77e-01   3.37e-01   4.01e-01      4450      3243         849   1.00
// beta[1]          5.19e-01  7.38e-04  4.57e-02  4.62e-02   4.46e-01   5.18e-01   5.96e-01      3871      2790         738   1.00
// beta[2]         -3.45e-01  6.06e-04  3.98e-02  4.02e-02  -4.09e-01  -3.44e-01  -2.79e-01      4350      3322         830  1.000
// beta[3]         -6.17e-02  5.65e-04  3.83e-02  3.92e-02  -1.25e-01  -6.17e-02   2.11e-03      4670      2887         891   1.00
// beta[4]          1.71e-01  5.36e-04  3.84e-02  3.87e-02   1.09e-01   1.71e-01   2.34e-01      5136      3117         980   1.00
//
// Samples were drawn using hmc with nuts.
// diagnostics: 0 of 4000 divergent transitions; 0 of 4000 transitions hit max treedepth (10).
// diagnose: Treedepth satisfactory for all transitions.
// diagnose: No divergent transitions found.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete, no problems detected.
