// run with 4 chains and 2k iters.
// all data should be scaled to mean 0 and std 1:
//  duncan[3:5]<- as.data.frame(scale(duncan[3:5]))
// duncan data
// beta[K] is:
// 1. income
// 2. education
data {
  int<lower=1> N;   // number of observations
  int<lower=1> K;   // number of independent variables
  matrix[N, K] X;   // data matrix
  vector[N] y;      // dependent variable vector
}
parameters {
  real alpha;           // intercept
  vector[K] beta;       // coefficients for independent variables
  real<lower=0> sigma;  // model error
  real<lower=0> nu;     // student's t degrees of freedom
}
model {
  // priors
  alpha ~ student_t(3, 0, 2.5);
  beta ~ student_t(3, 0, 2.5);
  sigma ~ exponential(1);
  nu ~ lognormal(2, 1);

  // likelihood
  y ~ student_t(nu, alpha + X * beta, sigma);
}
// results (CmdStan 2.40.0, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.8):
// Inference for Stan model: _06_robust_linear_regression_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
// Warmup took (0.096, 0.096, 0.095, 0.099) seconds, 0.39 seconds total
// Sampling took (0.10, 0.10, 0.10, 0.10) seconds, 0.41 seconds total
//
//                     Mean      MCSE    StdDev       MAD         5%       50%    95%  ESS_bulk  ESS_tail  ESS_bulk/s  R_hat
//
// lp__           -2.20e+00  4.16e-02  1.63e+00  1.45e+00  -5.29e+00 -1.89e+00 -0.201      1569      2608        3875   1.00
// accept_stat__      0.917  1.66e-03  1.09e-01  5.71e-02      0.696     0.956   1.00      4688      3702       11575   1.00
// stepsize__         0.369       nan  1.89e-02  2.20e-02      0.343     0.372  0.389       nan       nan         nan    nan
// treedepth__         3.07  1.05e-02  6.25e-01  0.00e+00       2.00      3.00   4.00      3546      3430        8756   1.00
// n_leapfrog__        10.3  7.79e-02  4.63e+00  5.93e+00       3.00      7.00   15.0      3623      3421        8946   1.00
// divergent__        0.000       nan  0.00e+00  0.00e+00      0.000     0.000  0.000       nan       nan         nan    nan
// energy__            4.72  6.01e-02  2.24e+00  2.20e+00       1.61      4.40   8.81      1426      2507        3521   1.00
//
// alpha           4.94e-04  1.12e-03  6.06e-02  5.91e-02  -9.77e-02  5.85e-04  0.100      2939      2728        7256   1.00
// beta[1]         5.28e-01  2.35e-03  1.06e-01  1.05e-01   3.46e-01  5.31e-01  0.697      2049      2392        5058   1.00
// beta[2]         4.72e-01  2.17e-03  1.02e-01  9.96e-02   3.06e-01  4.70e-01  0.641      2238      2595        5527   1.00
// sigma           3.59e-01  1.63e-03  6.70e-02  6.60e-02   2.46e-01  3.61e-01  0.469      1714      1730        4231   1.00
// nu              1.11e+01  3.30e-01  1.41e+01  5.09e+00   2.18e+00  6.79e+00   33.1      1679      2185        4145   1.00
//
// Samples were drawn using hmc with nuts.
// diagnostics: 0 of 4000 divergent transitions; 0 of 4000 transitions hit max treedepth (10).
// diagnose: Treedepth satisfactory for all transitions.
// diagnose: No divergent transitions found.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete, no problems detected.
