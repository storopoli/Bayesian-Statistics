// run with 4 chains, 2k iters and adapt delta=0.99.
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
// With only J = 2 groups and lots of data per group, the non-centered
// parameterization is NOT the better one here: with adapt delta=0.8 ~1% of the
// transitions diverge (the centered model in 15-hierarchical_varying_intercept.stan
// has none); adapt delta=0.99 reduces this to ~0-2 divergences.
// Note: alpha + 4 cheese dummies (which sum to 1) are collinear, so alpha,
// alpha_j and beta are only identified through their priors.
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
  vector[J] z;                           // group-level non-centered intercepts
}
transformed parameters {
  vector[J] alpha_j = z * tau + alpha;           // group-level intercepts
}
model {
  // priors
  alpha ~ student_t(3, 0, 2.5);
  beta ~ student_t(3, 0, 2.5);
  sigma ~ exponential(1);
  tau ~ cauchy(0, 2);
  z ~ std_normal();

  // likelihood
  y ~ normal(alpha_j[idx] + X * beta, sigma);
}
// results (CmdStan 2.40.0, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.99):
// Inference for Stan model: _15_hierarchical_varying_intercept_non_centered_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
// Warmup took (4.9, 4.5, 4.7, 5.0) seconds, 19 seconds total
// Sampling took (5.8, 6.1, 6.7, 4.6) seconds, 23 seconds total
//
//                      Mean      MCSE    StdDev       MAD         5%        50%       95%  ESS_bulk  ESS_tail  ESS_bulk/s  R_hat
//
// lp__            -2.22e+00  7.38e-02  2.27e+00  2.12e+00  -6.45e+00  -1.88e+00     0.825       997      1592        43.1   1.00
// accept_stat__    9.90e-01  6.39e-04  2.70e-02  4.41e-03   9.63e-01   9.97e-01  1.00e+00       972      1956        42.1   1.01
// stepsize__       9.62e-03       nan  1.09e-03  4.43e-04   8.69e-03   9.16e-03  1.15e-02       nan       nan         nan    nan
// treedepth__      7.59e+00  8.08e-02  1.46e+00  1.48e+00   5.00e+00   8.00e+00  9.00e+00       319       110        13.8   1.02
// n_leapfrog__     3.54e+02  2.26e+01  2.36e+02  2.37e+02   3.10e+01   3.51e+02  7.67e+02       362      2940        15.7   1.02
// divergent__      2.50e-04       nan  1.58e-02  0.00e+00   0.00e+00   0.00e+00  0.00e+00       nan       nan         nan    nan
// energy__         6.75e+00  9.71e-02  3.10e+00  2.93e+00   2.35e+00   6.35e+00  1.25e+01      1056      1809        45.7   1.00
//
// alpha            5.25e-03  4.45e-02  1.37e+00  1.19e+00  -2.18e+00   2.70e-02      2.22       942      1244        40.7   1.00
// beta[1]          3.52e-01  3.62e-02  1.15e+00  1.09e+00  -1.52e+00   3.68e-01      2.21       999      1201        43.2   1.00
// beta[2]         -1.20e+00  3.62e-02  1.15e+00  1.09e+00  -3.11e+00  -1.18e+00     0.639       995      1182        43.0   1.00
// beta[3]          7.61e-01  3.61e-02  1.14e+00  1.11e+00  -1.12e+00   7.69e-01      2.57      1002      1114        43.3   1.00
// beta[4]          1.39e-01  3.60e-02  1.15e+00  1.10e+00  -1.74e+00   1.56e-01      2.00      1007      1126        43.6   1.00
// sigma            6.04e-01  7.44e-04  3.48e-02  3.38e-02   5.50e-01   6.01e-01     0.663      2330      2060         101   1.00
// tau              1.26e+00  4.35e-02  1.35e+00  6.30e-01   2.64e-01   8.54e-01      3.46       897      1525        38.8   1.00
// z[1]             4.50e-01  1.95e-02  7.52e-01  7.42e-01  -7.25e-01   4.12e-01      1.74      1501      1816        64.9   1.01
// z[2]            -4.67e-01  2.00e-02  7.49e-01  7.27e-01  -1.75e+00  -4.34e-01     0.708      1445      1849        62.5   1.00
// alpha_j[1]       3.01e-01  3.62e-02  1.14e+00  1.10e+00  -1.54e+00   2.82e-01      2.20       997      1142        43.1   1.00
// alpha_j[2]      -3.23e-01  3.62e-02  1.14e+00  1.10e+00  -2.15e+00  -3.31e-01      1.59       999      1164        43.2   1.00
//
// Samples were drawn using hmc with nuts.
// diagnostics: 1 of 4000 divergent transitions; 11 of 4000 transitions hit max treedepth (10).
// diagnose: 11 of 4000 (0.28%) transitions hit the maximum treedepth limit of 10, or 2^10 leapfrog steps.
// diagnose: Trajectories that are prematurely terminated due to this limit will result in slow exploration.
// diagnose: For optimal performance, increase this limit.
// diagnose: 1 of 4000 (0.03%) transitions ended with a divergence.
// diagnose: These divergent transitions indicate that HMC is not fully able to explore the posterior distribution.
// diagnose: Try increasing adapt delta closer to 1.
// diagnose: If this doesn't remove all divergences, try to reparameterize the model.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete.
