// run with 4 chains and 2k iters.
// all data should be scaled to mean 0 and std 1:
// kidiq <- as.data.frame(scale(kidiq))
// kidiq data
// beta[K] is:
// 1. mom_hs
// 2. mom_iq
// 3. mom_age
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
}
model {
  // priors
  alpha ~ student_t(3, 0, 2.5);
  beta ~ student_t(3, 0, 2.5);
  sigma ~ exponential(1);

  // likelihood
  y ~ normal_id_glm(X, alpha, beta, sigma);
}
// results (CmdStan 2.40.0, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.8):
// Inference for Stan model: _02_linear_regression_optimized_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
// Warmup took (0.029, 0.045, 0.029, 0.046) seconds, 0.15 seconds total
// Sampling took (0.032, 0.066, 0.032, 0.067) seconds, 0.20 seconds total
//
//                      Mean      MCSE    StdDev       MAD         5%       50%       95%  ESS_bulk  ESS_tail  ESS_bulk/s  R_hat
//
// lp__            -1.68e+02  3.69e-02  1.62e+00  1.46e+00  -1.71e+02 -1.67e+02 -1.66e+02      1974      2665       10018   1.00
// accept_stat__       0.904  1.67e-03  1.08e-01  8.17e-02      0.689     0.940      1.00      5258      3054       26691   1.02
// stepsize__          0.727       nan  7.60e-02  8.54e-02      0.626     0.722     0.837       nan       nan         nan    nan
// treedepth__          2.54  9.02e-02  5.08e-01  0.00e+00       2.00      3.00      3.00      75.2      73.0         382   1.04
// n_leapfrog__         5.72       nan  1.89e+00  0.00e+00       3.00      7.00      7.00       nan       nan         nan    nan
// divergent__         0.000       nan  0.00e+00  0.00e+00      0.000     0.000     0.000       nan       nan         nan    nan
// energy__              170  5.77e-02  2.29e+00  2.19e+00        167       170       174      1645      2258        8352   1.00
//
// alpha           -1.73e-04  5.93e-04  4.23e-02  4.15e-02  -6.99e-02  1.84e-03  6.74e-02      5117      3303       25972   1.00
// beta[1]          1.14e-01  7.20e-04  4.76e-02  4.77e-02   3.55e-02  1.14e-01  1.93e-01      4398      2834       22324  1.000
// beta[2]          4.14e-01  6.59e-04  4.48e-02  4.56e-02   3.40e-01  4.14e-01  4.86e-01      4661      3135       23657   1.00
// beta[3]          3.01e-02  6.38e-04  4.47e-02  4.22e-02  -4.44e-02  3.07e-02  1.04e-01      4930      3215       25024   1.00
// sigma            8.90e-01  4.42e-04  3.06e-02  3.01e-02   8.42e-01  8.90e-01  9.42e-01      4831      2969       24521   1.00
//
// Samples were drawn using hmc with nuts.
// diagnostics: 0 of 4000 divergent transitions; 0 of 4000 transitions hit max treedepth (10).
// diagnose: Treedepth satisfactory for all transitions.
// diagnose: No divergent transitions found.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete, no problems detected.
