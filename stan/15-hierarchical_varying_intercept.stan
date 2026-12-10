// run with 4 chains and 2k iters.
// all data should be scaled to mean 0 and std 1:
// cheese$y <- as.numeric(scale(cheese$y))
// cheese$cheese_A <- ifelse(cheese$cheese == "A", 1, 0)
// cheese$cheese_B <- ifelse(cheese$cheese == "B", 1, 0)
// cheese$cheese_C <- ifelse(cheese$cheese == "C", 1, 0)
// cheese$cheese_D <- ifelse(cheese$cheese == "D", 1, 0)
// cheese$background_int <- ifelse(cheese$background == "urban", 1, 2)
// cheese data
// beta[K] is:
// 1. cheese_A
// 2. cheese_B
// 3. cheese_C
// 4. cheese_D
data {
  int<lower=1> N;                        // number of observations
  int<lower=1> K;                        // number of independent variables
  matrix[N, K] X;                        // data matrix
  vector[N] y;                           // dependent variable vector
  int<lower=2> J;                        // number of groups
  array[N] int<lower=1, upper=J> idx;    // group membership
}
parameters {
  real alpha;                            // intercept
  vector[K] beta;                        // coefficients for independent variables
  real<lower=0> sigma;                   // model error
  real<lower=0> tau;                     // group-level SD intercepts
  vector[J] alpha_j;                     // group-level intercepts
}
model {
  // priors
  alpha ~ student_t(3, 0, 2.5);
  beta ~ student_t(3, 0, 2.5);
  sigma ~ exponential(1);
  tau ~ cauchy(0, 2);
  alpha_j ~ normal(alpha, tau);

  // likelihood
  y ~ normal(alpha_j[idx] + X * beta, sigma);
}
// results (CmdStan 2.40.0, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.8):
// Note: alpha + 4 cheese dummies (which sum to 1) are collinear, so alpha, alpha_j and beta are only
// identified through their priors (large posterior SDs); sigma and the fitted group means are well identified.
// Inference for Stan model: _15_hierarchical_varying_intercept_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
// Warmup took (0.95, 0.94, 0.88, 0.90) seconds, 3.7 seconds total
// Sampling took (1.1, 0.86, 1.1, 0.87) seconds, 4.0 seconds total
//
//                      Mean      MCSE    StdDev       MAD        5%        50%       95%  ESS_bulk  ESS_tail  ESS_bulk/s  R_hat
//
// lp__            -2.01e+00  6.73e-02  2.26e+00  2.17e+00     -6.22  -1.69e+00      1.12      1155      2286         291   1.00
// accept_stat__    9.11e-01  1.39e-03  9.49e-02  6.93e-02  7.20e-01   9.42e-01  9.99e-01      4928      3632        1244   1.00
// stepsize__       4.82e-02       nan  4.12e-03  5.45e-03  4.38e-02   4.78e-02  5.33e-02       nan       nan         nan    nan
// treedepth__      5.13e+00  2.44e-02  1.28e+00  1.48e+00  3.00e+00   5.00e+00  7.00e+00      2723      2142         687   1.01
// n_leapfrog__     6.53e+01  9.60e-01  4.68e+01  4.74e+01  7.00e+00   6.30e+01  1.35e+02      2552      3339         644   1.01
// divergent__      0.00e+00       nan  0.00e+00  0.00e+00  0.00e+00   0.00e+00  0.00e+00       nan       nan         nan    nan
// energy__         6.50e+00  8.54e-02  3.05e+00  2.99e+00  2.07e+00   6.22e+00  1.20e+01      1287      2217         325   1.00
//
// alpha            4.46e-02  4.34e-02  1.31e+00  1.26e+00     -2.04   6.04e-02      2.25       947      1159         239   1.00
// beta[1]          2.63e-01  4.08e-02  1.11e+00  1.09e+00     -1.60   3.12e-01      2.02       752       889         190   1.00
// beta[2]         -1.29e+00  4.08e-02  1.12e+00  1.10e+00     -3.16  -1.24e+00     0.460       754       895         190   1.00
// beta[3]          6.73e-01  4.09e-02  1.11e+00  1.11e+00     -1.18   7.28e-01      2.42       752       888         190   1.00
// beta[4]          5.15e-02  4.07e-02  1.11e+00  1.10e+00     -1.82   9.71e-02      1.80       758       876         191   1.00
// sigma            6.05e-01  7.81e-04  3.53e-02  3.67e-02     0.550   6.04e-01     0.664      2046      1947         516   1.00
// tau              1.31e+00  4.28e-02  1.35e+00  6.63e-01     0.275   8.86e-01      3.78      1021      1478         258   1.00
// alpha_j[1]       3.88e-01  4.09e-02  1.11e+00  1.10e+00     -1.35   3.38e-01      2.24       749       914         189   1.00
// alpha_j[2]      -2.37e-01  4.07e-02  1.11e+00  1.10e+00     -1.98  -2.91e-01      1.63       757       886         191   1.00
//
// Samples were drawn using hmc with nuts.
// diagnostics: 0 of 4000 divergent transitions; 0 of 4000 transitions hit max treedepth (10).
// diagnose: Treedepth satisfactory for all transitions.
// diagnose: No divergent transitions found.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete, no problems detected.
