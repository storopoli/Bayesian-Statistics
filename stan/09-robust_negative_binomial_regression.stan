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
  real<lower=0> phi;            // reciprocal dispersion (precision) of the negative binomial
}
model {
  // priors
  alpha ~ student_t(3, 0, 2.5);
  beta ~ student_t(3, 0, 2.5);
  phi ~ gamma(0.01, 0.01);     // shape = rate = 0.01, heavy-tailed positive prior on phi

  // likelihood
  y ~ neg_binomial_2_log(alpha + X * beta, phi);
}
// results (CmdStan 2.40.0, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.8):
// Inference for Stan model: _09_robust_negative_binomial_regression_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
// Warmup took (1.8, 1.6, 1.8, 1.6) seconds, 6.8 seconds total
// Sampling took (1.3, 1.2, 1.5, 1.2) seconds, 5.2 seconds total
//
//                      Mean      MCSE    StdDev       MAD         5%        50%        95%  ESS_bulk  ESS_tail  ESS_bulk/s  R_hat
//
// lp__            -8.94e+02  4.06e-02  1.75e+00  1.62e+00  -8.98e+02  -8.94e+02  -8.92e+02      1726      2668         331   1.00
// accept_stat__       0.894  9.43e-03  1.18e-01  8.91e-02      0.659      0.932       1.00      5094      4132         978   1.01
// stepsize__          0.693       nan  5.08e-02  8.79e-03      0.606      0.719      0.730       nan       nan         nan    nan
// treedepth__          2.65  5.82e-02  4.78e-01  0.00e+00       2.00       3.00       3.00       139       132        26.6   1.03
// n_leapfrog__         6.00  2.07e-01  1.74e+00  0.00e+00       3.00       7.00       7.00       194       174        37.2   1.03
// divergent__         0.000       nan  0.00e+00  0.00e+00      0.000      0.000      0.000       nan       nan         nan    nan
// energy__              897  6.09e-02  2.43e+00  2.36e+00        894        897        902      1584      2497         304   1.00
//
// alpha            2.84e+00  1.68e-03  1.21e-01  1.19e-01   2.65e+00   2.84e+00   3.05e+00      5310      3134        1019   1.00
// beta[1]          9.89e-01  2.79e-03  1.93e-01  1.89e-01   6.93e-01   9.75e-01   1.33e+00      5131      2829         985   1.00
// beta[2]         -3.75e-01  1.85e-03  1.25e-01  1.25e-01  -5.81e-01  -3.75e-01  -1.72e-01      4511      2954         866   1.00
// beta[3]         -1.54e-01  1.69e-03  1.24e-01  1.21e-01  -3.51e-01  -1.55e-01   5.96e-02      5548      3065        1065   1.00
// beta[4]          1.79e-01  2.84e-03  1.95e-01  1.96e-01  -1.13e-01   1.66e-01   5.25e-01      5099      2810         978   1.00
// phi              2.66e-01  3.47e-04  2.59e-02  2.65e-02   2.26e-01   2.65e-01   3.11e-01      5587      3021        1072   1.00
//
// Samples were drawn using hmc with nuts.
// diagnostics: 0 of 4000 divergent transitions; 0 of 4000 transitions hit max treedepth (10).
// diagnose: Treedepth satisfactory for all transitions.
// diagnose: No divergent transitions found.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete, no problems detected.
