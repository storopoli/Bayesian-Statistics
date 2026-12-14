// run with 4 chains and 2k iters.
// all data should be scaled to mean 0 and std 1:
// cheese$y <- as.numeric(scale(cheese$y))
// cheese$cheese_B <- ifelse(cheese$cheese == "B", 1, 0)
// cheese$cheese_C <- ifelse(cheese$cheese == "C", 1, 0)
// cheese$cheese_D <- ifelse(cheese$cheese == "D", 1, 0)
// cheese$rater_int <- cheese$rater + 10 * (cheese$background == "urban")
// X <- as.matrix(cbind(1, cheese[c("cheese_B", "cheese_C", "cheese_D")]))
// cheese data: 10 rural and 10 urban raters rated 4 cheeses twice each, so
// there are 8 ratings per rater. The groups are the J = 20 raters (the rater
// ids 1 to 10 repeat within each background, hence rater_int: 1-10 rural,
// 11-20 urban).
// Cheese A is the reference level (no cheese_A column).
// beta[K, J] rows are:
// 1. intercept (the rating of cheese A)
// 2. cheese_B - cheese_A
// 3. cheese_C - cheese_A
// 4. cheese_D - cheese_A
// beta[K, J] columns are the J = 20 raters: every rater has an own intercept
// and own differences between the cheeses.
// background is constant within rater, so it is not in the model; it could
// enter as a rater-level predictor.
// data file: cheese_intercept.data.json (K = 4: column of 1s + 3 cheese dummies;
// cheese.data.json, with K = 3 and no intercept column, is for the 15-* models).
// Model (non-centered multivariate normal):
//   beta[, j] ~ MultiNormal(gamma, diag(tau) * Omega * diag(tau)), j = 1..J
//   beta = rep_matrix(gamma, J) + diag(tau) * L_Omega * Z,  Z ~ Normal(0, 1)
// gamma is the population-level mean shared by all groups (partial pooling).
// tau[k] is the standard deviation of coefficient k across raters and Omega
// the correlation matrix of the coefficients across raters.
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
generated quantities {
  // correlation matrix of the group coefficients: L_Omega is only its Cholesky
  // factor, whose entries outside the first column are not correlations
  corr_matrix[K] Omega = multiply_lower_tri_self_transpose(L_Omega);
}
// results (CmdStan 2.40.0, seed 123, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.8):
// (table truncated to the key parameters: sigma, tau, gamma and the 6 distinct
// correlations in Omega; Z, L_Omega and the 80 rater coefficients beta are left out)
// The 20 raters inform tau well. The correlations are learned only in part:
// their posterior SDs (0.21 to 0.33) are below the 0.38 of the LKJ(2) prior, but
// every 90% interval still includes zero.
// Inference for Stan model: _16_hierarchical_varying_intercept_slope_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
//                      Mean      MCSE    StdDev       MAD         5%        50%        95%  ESS_bulk  ESS_tail  R_hat
//
// lp__             8.06e+01  4.18e-01  1.09e+01  1.07e+01   6.20e+01   8.11e+01   9.73e+01       681      1299   1.00
// accept_stat__       0.905  1.60e-03  1.02e-01  6.98e-02      0.694      0.940      0.998      4201      4009   1.00
// stepsize__          0.111       nan  5.00e-03  6.09e-03      0.104      0.112      0.117       nan       nan    nan
// treedepth__          5.23       nan  4.22e-01  0.00e+00       5.00       5.00       6.00      1390      1432   1.01
// n_leapfrog__         47.8  5.52e-01  2.09e+01  0.00e+00       31.0       31.0       63.0      1501      1518   1.01
// divergent__         0.000       nan  0.00e+00  0.00e+00      0.000      0.000      0.000       nan       nan    nan
// energy__            -33.1  4.94e-01  1.29e+01  1.26e+01      -53.7      -33.7      -10.6       687      1362   1.00
//
// sigma            2.75e-01  5.32e-04  2.15e-02  2.09e-02   2.42e-01   2.73e-01   3.13e-01      1666      2227   1.00
// tau[1]           6.63e-01  3.68e-03  1.25e-01  1.18e-01   4.92e-01   6.46e-01   8.97e-01      1185      1554   1.00
// tau[2]           3.47e-01  2.57e-03  1.00e-01  8.89e-02   1.97e-01   3.39e-01   5.17e-01      1514      2200   1.00
// tau[3]           1.75e-01  2.72e-03  9.38e-02  9.59e-02   2.41e-02   1.72e-01   3.38e-01      1123      1109   1.00
// tau[4]           5.61e-01  3.30e-03  1.21e-01  1.15e-01   3.88e-01   5.48e-01   7.80e-01      1382      2262   1.00
// gamma[1]         3.37e-01  5.37e-03  1.55e-01  1.49e-01   8.79e-02   3.37e-01   5.89e-01       837      1401   1.00
// gamma[2]        -1.55e+00  2.38e-03  1.04e-01  1.00e-01  -1.72e+00  -1.55e+00  -1.38e+00      1944      2579   1.00
// gamma[3]         4.15e-01  1.34e-03  7.56e-02  7.26e-02   2.92e-01   4.14e-01   5.38e-01      3252      2744   1.00
// gamma[4]        -2.08e-01  3.29e-03  1.41e-01  1.37e-01  -4.34e-01  -2.12e-01   2.39e-02      1854      1979   1.00
// Omega[2,1]      -1.21e-02  4.81e-03  2.42e-01  2.52e-01  -4.09e-01  -1.24e-02   3.83e-01      2519      2581   1.00
// Omega[3,1]      -2.87e-01  5.58e-03  3.09e-01  3.04e-01  -7.27e-01  -3.29e-01   3.01e-01      3297      2630   1.00
// Omega[3,2]      -2.18e-01  6.15e-03  3.25e-01  3.42e-01  -7.09e-01  -2.38e-01   3.59e-01      2786      2835   1.00
// Omega[4,1]      -2.23e-01  4.53e-03  2.10e-01  2.20e-01  -5.55e-01  -2.29e-01   1.36e-01      2142      2121   1.00
// Omega[4,2]       4.87e-02  6.91e-03  2.51e-01  2.66e-01  -3.73e-01   5.85e-02   4.51e-01      1324      2261   1.00
// Omega[4,3]      -1.77e-02  1.24e-02  3.19e-01  3.29e-01  -5.52e-01  -1.29e-02   5.20e-01       670      1221   1.00
//
// Samples were drawn using hmc with nuts.
// diagnostics: 0 of 4000 divergent transitions; 0 of 4000 transitions hit max treedepth (10).
// diagnose: Treedepth satisfactory for all transitions.
// diagnose: No divergent transitions found.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete, no problems detected.
