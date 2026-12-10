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
  y ~ neg_binomial_2_log_glm(X, alpha, beta, phi);
}
// results (CmdStan 2.40.0, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.8):
// Inference for Stan model: _09_robust_negative_binomial_regression_optimized_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
// Warmup took (0.68, 0.62, 1.0, 0.98) seconds, 3.3 seconds total
// Sampling took (0.85, 0.72, 0.99, 0.97) seconds, 3.5 seconds total
//
//                      Mean      MCSE    StdDev       MAD         5%        50%        95%  ESS_bulk  ESS_tail  ESS_bulk/s  R_hat
//
// lp__             2.28e+04  4.05e-02  1.77e+00  1.62e+00   2.28e+04   2.28e+04   2.28e+04      1928      2640         547   1.00
// accept_stat__    9.21e-01  7.60e-03  8.99e-02  6.58e-02   7.43e-01   9.50e-01   1.00e+00      4728      4081        1342   1.01
// stepsize__       6.29e-01       nan  6.70e-02  6.02e-02   5.67e-01   6.09e-01   7.30e-01       nan       nan         nan    nan
// treedepth__      2.77e+00  5.10e-02  4.25e-01  0.00e+00   2.00e+00   3.00e+00   3.00e+00       148       158        42.1   1.03
// n_leapfrog__     6.41e+00  1.36e-01  1.42e+00  0.00e+00   3.00e+00   7.00e+00   7.00e+00       222       213        62.9   1.02
// divergent__      0.00e+00       nan  0.00e+00  0.00e+00   0.00e+00   0.00e+00   0.00e+00       nan       nan         nan    nan
// energy__        -2.28e+04  5.90e-02  2.41e+00  2.30e+00  -2.28e+04  -2.28e+04  -2.28e+04      1678      2274         476   1.00
//
// alpha            2.84e+00  1.55e-03  1.21e-01  1.18e-01   2.65e+00   2.84e+00   3.05e+00      6160      3088        1748   1.00
// beta[1]          9.87e-01  2.59e-03  1.94e-01  1.90e-01   6.81e-01   9.79e-01   1.32e+00      5929      3017        1682   1.00
// beta[2]         -3.78e-01  1.67e-03  1.27e-01  1.26e-01  -5.86e-01  -3.78e-01  -1.75e-01      5919      3112        1680   1.00
// beta[3]         -1.55e-01  1.57e-03  1.23e-01  1.23e-01  -3.53e-01  -1.57e-01   4.97e-02      6311      3061        1791   1.00
// beta[4]          1.75e-01  2.68e-03  1.96e-01  1.90e-01  -1.26e-01   1.65e-01   5.18e-01      5851      2754        1660  1.000
// phi              2.66e-01  3.26e-04  2.51e-02  2.55e-02   2.27e-01   2.66e-01   3.08e-01      5977      3003        1696   1.00
//
// Samples were drawn using hmc with nuts.
// diagnostics: 0 of 4000 divergent transitions; 0 of 4000 transitions hit max treedepth (10).
// diagnose: Treedepth satisfactory for all transitions.
// diagnose: No divergent transitions found.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete, no problems detected.
