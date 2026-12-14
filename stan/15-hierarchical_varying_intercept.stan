// run with 4 chains and 2k iters.
// all data should be scaled to mean 0 and std 1:
// cheese$y <- as.numeric(scale(cheese$y))
// cheese$cheese_B <- ifelse(cheese$cheese == "B", 1, 0)
// cheese$cheese_C <- ifelse(cheese$cheese == "C", 1, 0)
// cheese$cheese_D <- ifelse(cheese$cheese == "D", 1, 0)
// cheese$rater_int <- cheese$rater + 10 * (cheese$background == "urban")
// cheese data: 10 rural and 10 urban raters rated 4 cheeses twice each, so
// there are 8 ratings per rater. The groups are the J = 20 raters (the rater
// ids 1 to 10 repeat within each background, hence rater_int: 1-10 rural,
// 11-20 urban).
// Cheese A is the reference level (no cheese_A column): alpha_j[j] is rater
// j's rating of cheese A and beta[K] are differences to cheese A:
// 1. cheese_B - cheese_A
// 2. cheese_C - cheese_A
// 3. cheese_D - cheese_A
// background is constant within rater, so it is not in the model; it could
// enter as a rater-level predictor.
// With 8 ratings per rater the data inform every alpha_j well, and this centered
// parameterization samples better than the non-centered one in
// 15-hierarchical_varying_intercept-non_centered.stan (see the comments there).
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
// results (CmdStan 2.40.0, seed 123, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.8):
// Inference for Stan model: _15_hierarchical_varying_intercept_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
//                      Mean      MCSE    StdDev       MAD         5%        50%        95%  ESS_bulk  ESS_tail  R_hat
//
// lp__             6.77e+01  1.08e-01  3.95e+00  3.87e+00   6.05e+01   6.80e+01   7.34e+01      1355      2052   1.00
// accept_stat__       0.890  1.55e-03  1.08e-01  9.67e-02      0.673      0.922       1.00      4732      3880   1.00
// stepsize__          0.453       nan  1.88e-02  1.05e-02      0.436      0.445      0.484       nan       nan    nan
// treedepth__          3.00       nan  6.88e-02  0.00e+00       3.00       3.00       3.00       nan       nan    nan
// n_leapfrog__         7.50       nan  1.94e+00  0.00e+00       7.00       7.00       15.0       nan       nan    nan
// divergent__         0.000       nan  0.00e+00  0.00e+00      0.000      0.000      0.000       nan       nan    nan
// energy__            -54.7  1.56e-01  5.46e+00  5.34e+00      -63.0      -55.0      -45.1      1244      2107   1.00
//
// alpha            3.36e-01  3.03e-03  1.47e-01  1.43e-01   1.01e-01   3.35e-01   5.81e-01      2398      2183   1.01
// beta[1]         -1.55e+00  2.45e-03  8.64e-02  8.50e-02  -1.69e+00  -1.55e+00  -1.41e+00      1252      1918   1.01
// beta[2]          4.15e-01  2.40e-03  8.91e-02  8.87e-02   2.70e-01   4.14e-01   5.64e-01      1384      2009   1.00
// beta[3]         -2.09e-01  2.42e-03  8.93e-02  8.77e-02  -3.54e-01  -2.09e-01  -5.83e-02      1379      2390   1.01
// sigma            3.95e-01  3.76e-04  2.35e-02  2.36e-02   3.58e-01   3.95e-01   4.36e-01      3931      3328   1.00
// tau              6.03e-01  1.88e-03  1.17e-01  1.06e-01   4.45e-01   5.86e-01   8.13e-01      4456      2770  1.000
// alpha_j[1]      -1.75e-01  2.59e-03  1.48e-01  1.49e-01  -4.14e-01  -1.76e-01   6.80e-02      3306      3320   1.00
// alpha_j[2]       6.23e-01  2.69e-03  1.42e-01  1.40e-01   3.91e-01   6.24e-01   8.56e-01      2833      3004   1.00
// alpha_j[3]       7.43e-01  2.76e-03  1.47e-01  1.48e-01   4.97e-01   7.44e-01   9.85e-01      2877      2455   1.00
// alpha_j[4]       5.23e-01  2.69e-03  1.48e-01  1.45e-01   2.80e-01   5.24e-01   7.67e-01      3082      2885   1.00
// alpha_j[5]       2.98e-01  2.75e-03  1.45e-01  1.44e-01   5.96e-02   2.98e-01   5.38e-01      2827      2668   1.00
// alpha_j[6]      -2.73e-01  2.76e-03  1.47e-01  1.48e-01  -5.17e-01  -2.74e-01  -2.97e-02      2859      2958   1.00
// alpha_j[7]      -4.73e-01  2.74e-03  1.45e-01  1.42e-01  -7.12e-01  -4.74e-01  -2.33e-01      2854      2501   1.00
// alpha_j[8]      -2.50e-01  2.81e-03  1.48e-01  1.46e-01  -4.92e-01  -2.50e-01  -2.95e-03      2844      2795   1.00
// alpha_j[9]      -7.39e-01  2.51e-03  1.47e-01  1.47e-01  -9.77e-01  -7.37e-01  -4.96e-01      3469      2856   1.00
// alpha_j[10]      9.81e-02  2.78e-03  1.46e-01  1.48e-01  -1.42e-01   1.00e-01   3.40e-01      2780      2702   1.00
// alpha_j[11]     -2.29e-01  2.71e-03  1.44e-01  1.42e-01  -4.69e-01  -2.31e-01   1.14e-02      2841      3188   1.00
// alpha_j[12]      7.51e-01  2.68e-03  1.47e-01  1.46e-01   5.12e-01   7.53e-01   9.97e-01      3020      2781   1.00
// alpha_j[13]      1.46e-01  2.62e-03  1.48e-01  1.51e-01  -9.91e-02   1.47e-01   3.85e-01      3241      2821   1.00
// alpha_j[14]      6.58e-01  2.65e-03  1.45e-01  1.40e-01   4.22e-01   6.55e-01   9.07e-01      3031      2986   1.00
// alpha_j[15]      7.51e-01  2.60e-03  1.48e-01  1.44e-01   5.07e-01   7.54e-01   9.94e-01      3268      2639   1.00
// alpha_j[16]      8.87e-01  2.94e-03  1.50e-01  1.53e-01   6.40e-01   8.86e-01   1.13e+00      2633      3022   1.00
// alpha_j[17]      1.35e+00  2.70e-03  1.46e-01  1.49e-01   1.11e+00   1.35e+00   1.59e+00      2974      3004   1.00
// alpha_j[18]      7.27e-01  2.83e-03  1.46e-01  1.47e-01   4.88e-01   7.26e-01   9.61e-01      2720      2503   1.00
// alpha_j[19]      4.70e-01  2.76e-03  1.46e-01  1.46e-01   2.27e-01   4.69e-01   7.06e-01      2845      2638   1.00
// alpha_j[20]      8.32e-01  2.97e-03  1.44e-01  1.45e-01   5.97e-01   8.31e-01   1.07e+00      2388      2955   1.00
//
// Samples were drawn using hmc with nuts.
// diagnostics: 0 of 4000 divergent transitions; 0 of 4000 transitions hit max treedepth (10).
// diagnose: Treedepth satisfactory for all transitions.
// diagnose: No divergent transitions found.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete, no problems detected.
