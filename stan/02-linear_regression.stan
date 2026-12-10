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
  y ~ normal(alpha + X * beta, sigma);
}
// results (CmdStan 2.40.0, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.8):
// Inference for Stan model: _02_linear_regression_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
// Warmup took (0.18, 0.11, 0.11, 0.13) seconds, 0.54 seconds total
// Sampling took (0.17, 0.20, 0.23, 0.20) seconds, 0.80 seconds total
//
//                     Mean      MCSE    StdDev       MAD         5%       50%       95%  ESS_bulk  ESS_tail  ESS_bulk/s  R_hat
//
// lp__           -1.68e+02  3.50e-02  1.60e+00  1.42e+00  -1.71e+02 -1.67e+02 -1.66e+02      2140      2844        2682   1.00
// accept_stat__      0.904  1.46e-03  1.04e-01  8.31e-02      0.684     0.937      1.00      5630      4097        7055   1.01
// stepsize__         0.725       nan  4.47e-02  4.76e-02      0.659     0.733     0.773       nan       nan         nan    nan
// treedepth__         2.53  5.39e-02  5.08e-01  0.00e+00       2.00      3.00      3.00       227       218         285   1.02
// n_leapfrog__        5.70  1.58e-01  1.93e+00  0.00e+00       3.00      7.00      7.00       382       299         479   1.02
// divergent__        0.000       nan  0.00e+00  0.00e+00      0.000     0.000     0.000       nan       nan         nan    nan
// energy__             170  5.45e-02  2.26e+00  2.21e+00        167       170       174      1775      2692        2224   1.00
//
// alpha           4.08e-04  6.71e-04  4.35e-02  4.35e-02  -7.15e-02  1.04e-03  7.05e-02      4237      3237        5310   1.00
// beta[1]         1.14e-01  7.03e-04  4.54e-02  4.43e-02   4.01e-02  1.13e-01  1.89e-01      4203      2707        5267   1.00
// beta[2]         4.13e-01  6.66e-04  4.42e-02  4.46e-02   3.40e-01  4.13e-01  4.86e-01      4436      2944        5559  1.000
// beta[3]         3.03e-02  6.58e-04  4.39e-02  4.36e-02  -4.09e-02  3.02e-02  1.05e-01      4481      2970        5615   1.00
// sigma           8.91e-01  4.15e-04  3.02e-02  2.95e-02   8.42e-01  8.90e-01  9.42e-01      5331      3358        6680   1.00
//
// Samples were drawn using hmc with nuts.
// diagnostics: 0 of 4000 divergent transitions; 0 of 4000 transitions hit max treedepth (10).
// diagnose: Treedepth satisfactory for all transitions.
// diagnose: No divergent transitions found.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete, no problems detected.
