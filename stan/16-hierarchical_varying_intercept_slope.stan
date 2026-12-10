// run with 4 chains, 2k iters and adapt delta=0.99.
// all data should be scaled to mean 0 and std 1:
// cheese$y <- as.numeric(scale(cheese$y))
// cheese$cheese_A <- ifelse(cheese$cheese == "A", 1, 0)
// cheese$cheese_B <- ifelse(cheese$cheese == "B", 1, 0)
// cheese$cheese_C <- ifelse(cheese$cheese == "C", 1, 0)
// cheese$cheese_D <- ifelse(cheese$cheese == "D", 1, 0)
// cheese$background_int <- ifelse(cheese$background == "urban", 1, 2)
// X <- as.matrix(cbind(1, cheese[5:8]))
// cheese data
// beta[K, J] rows are:
// 1. intercept
// 2. cheese_A
// 3. cheese_B
// 4. cheese_C
// 5. cheese_D
// beta [K, J] columns are:
// 1. urban
// 2. rural
// data file: cheese_intercept.data.json (K = 5: column of 1s + 4 cheese dummies;
// cheese.data.json, with K = 4 and no intercept column, is for the 15-* models).
// Model (non-centered multivariate normal):
//   beta[, j] ~ MultiNormal(gamma, diag(tau) * Omega * diag(tau)), j = 1..J
//   beta = rep_matrix(gamma, J) + diag(tau) * L_Omega * Z,  Z ~ Normal(0, 1)
// gamma is the population-level mean shared by all groups (partial pooling).
// Note: the intercept column plus all 4 cheese dummies are collinear
// (cheese_A + cheese_B + cheese_C + cheese_D = 1), so the intercept and the
// cheese coefficients are only identified through their priors; the group
// predictions (and sigma) are well identified. This collinearity (plus only J = 2
// groups to estimate a 5x5 covariance) makes sampling hard: adapt delta=0.8 gives
// ~1% divergent transitions; adapt delta=0.99 leaves ~0-2 divergences, but about half
// of the transitions hit the maximum treedepth (an efficiency, not a validity issue:
// R-hat and ESS are fine). Dropping one cheese dummy would remove the collinearity.
data {
  int<lower=1> N;                        // number of observations
  int<lower=1> K;                        // number of independent variables + column of 1s as intercept
  matrix[N, K] X;                        // data matrix
  vector[N] y;                           // dependent variable vector
  int<lower=2> J;                        // number of groups
  array[N] int<lower=1, upper=J> idx;    // group membership
}
parameters {
  real<lower=0> sigma;                   // model error
  vector<lower=0>[K] tau;                // group SDs
  matrix[K, J] Z;                        // group coeffs non-centered
  cholesky_factor_corr[K] L_Omega;       // Cholesky decomposition
  vector[K] gamma;                       // population-level (mean) coeffs
}
transformed parameters {
  matrix[K, J] beta = rep_matrix(gamma, J) + diag_pre_multiply(tau, L_Omega) * Z; // group coefficients
}
model {
  // priors
  sigma ~ exponential(1);
  tau ~ cauchy(0, 2);
  to_vector(Z) ~ std_normal();
  L_Omega ~ lkj_corr_cholesky(2);
  gamma ~ normal(0, 5);

  // likelihood
  y ~ normal(rows_dot_product(X, beta[, idx]'), sigma);
}
// results (CmdStan 2.40.0, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.99):
// (table truncated to the key parameters: sigma, tau, gamma, beta)
// Inference for Stan model: _16_hierarchical_varying_intercept_slope_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
// Warmup took (36, 32, 34, 30) seconds, 2.2 minutes total
// Sampling took (19, 33, 37, 32) seconds, 2.0 minutes total
//
//                      Mean      MCSE    StdDev       MAD         5%        50%       95%  ESS_bulk  ESS_tail  ESS_bulk/s  R_hat
//
// lp__            -1.54e+01  1.23e-01  4.56e+00  4.60e+00  -2.33e+01  -1.51e+01     -8.45      1374      2284        11.4   1.00
// accept_stat__    9.88e-01  2.03e-03  3.04e-02  5.96e-03   9.56e-01   9.95e-01  1.00e+00       154      2191    1.27e+00   1.02
// stepsize__       5.64e-03       nan  7.91e-04  5.20e-04   4.88e-03   5.36e-03  6.93e-03       nan       nan         nan    nan
// treedepth__      9.52e+00  2.37e-01  5.04e-01  0.00e+00   9.00e+00   1.00e+01  1.00e+01      9.88      9.85    8.16e-02   1.32
// n_leapfrog__     8.40e+02  1.23e+02  2.46e+02  0.00e+00   5.11e+02   1.02e+03  1.02e+03      8.77      8.72    7.25e-02   1.38
// divergent__      5.00e-04       nan  2.24e-02  0.00e+00   0.00e+00   0.00e+00  0.00e+00       nan       nan         nan    nan
// energy__         3.09e+01  1.71e-01  6.03e+00  5.89e+00   2.16e+01   3.06e+01  4.15e+01      1251      2278    1.03e+01   1.00
//
// sigma            6.07e-01  4.91e-04  3.47e-02  3.46e-02   5.54e-01   6.06e-01     0.666      5075      3033        41.9   1.00
// tau[1]           1.46e+00  3.17e-02  1.71e+00  7.97e-01   1.73e-01   9.80e-01      4.22      2741      2209        22.6   1.00
// tau[2]           1.03e+00  2.90e-02  1.52e+00  6.08e-01   4.58e-02   5.70e-01      3.50      2419      2222        20.0   1.00
// tau[3]           1.00e+00  2.91e-02  1.48e+00  5.81e-01   4.48e-02   5.43e-01      3.45      2305      2256        19.0   1.00
// tau[4]           1.05e+00  2.67e-02  1.43e+00  6.40e-01   4.55e-02   6.22e-01      3.43      2415      2205        19.9   1.00
// tau[5]           9.82e-01  2.31e-02  1.31e+00  6.00e-01   4.32e-02   5.64e-01      3.39      2441      2341        20.2   1.00
// gamma[1]         7.62e-04  6.42e-02  2.52e+00  2.51e+00  -4.16e+00  -1.97e-02      4.03      1540      2018        12.7   1.00
// gamma[2]         3.31e-01  6.25e-02  2.44e+00  2.47e+00  -3.59e+00   3.26e-01      4.34      1525      2045        12.6   1.00
// gamma[3]        -1.15e+00  6.44e-02  2.50e+00  2.53e+00  -5.16e+00  -1.16e+00      2.95      1510      1838        12.5   1.00
// gamma[4]         7.21e-01  6.19e-02  2.48e+00  2.45e+00  -3.21e+00   7.19e-01      4.79      1618      2135        13.4   1.00
// gamma[5]         1.66e-01  6.33e-02  2.48e+00  2.48e+00  -3.74e+00   1.44e-01      4.23      1534      1987        12.7   1.00
// beta[1,1]        2.40e-01  6.14e-02  2.34e+00  2.42e+00  -3.64e+00   2.31e-01      4.00      1459      1997        12.1   1.00
// beta[2,1]        4.46e-01  6.14e-02  2.35e+00  2.43e+00  -3.28e+00   4.61e-01      4.33      1458      1874        12.0   1.00
// beta[3,1]       -1.20e+00  6.14e-02  2.35e+00  2.39e+00  -4.96e+00  -1.19e+00      2.66      1464      1958        12.1   1.00
// beta[4,1]        8.72e-01  6.17e-02  2.34e+00  2.44e+00  -2.90e+00   8.68e-01      4.72      1443      1969        11.9   1.00
// beta[5,1]        1.67e-01  6.13e-02  2.34e+00  2.41e+00  -3.58e+00   1.70e-01      4.05      1466      1998        12.1   1.00
// beta[1,2]       -2.97e-01  6.23e-02  2.34e+00  2.38e+00  -4.16e+00  -3.16e-01      3.49      1417      2098        11.7   1.00
// beta[2,2]        2.90e-01  6.20e-02  2.34e+00  2.38e+00  -3.47e+00   3.01e-01      4.17      1429      2057        11.8   1.00
// beta[3,2]       -1.17e+00  6.24e-02  2.35e+00  2.38e+00  -4.98e+00  -1.18e+00      2.68      1411      2066        11.7   1.00
// beta[4,2]        6.88e-01  6.23e-02  2.34e+00  2.38e+00  -3.10e+00   6.80e-01      4.57      1413      2043        11.7   1.00
// beta[5,2]        1.47e-01  6.22e-02  2.35e+00  2.39e+00  -3.62e+00   1.61e-01      4.04      1422      2196        11.7   1.00
//
// Samples were drawn using hmc with nuts.
// diagnostics: 2 of 4000 divergent transitions; 2075 of 4000 transitions hit max treedepth (10).
// diagnose: 2075 of 4000 (51.88%) transitions hit the maximum treedepth limit of 10, or 2^10 leapfrog steps.
// diagnose: Trajectories that are prematurely terminated due to this limit will result in slow exploration.
// diagnose: For optimal performance, increase this limit.
// diagnose: 2 of 4000 (0.05%) transitions ended with a divergence.
// diagnose: These divergent transitions indicate that HMC is not fully able to explore the posterior distribution.
// diagnose: Try increasing adapt delta closer to 1.
// diagnose: If this doesn't remove all divergences, try to reparameterize the model.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete.
