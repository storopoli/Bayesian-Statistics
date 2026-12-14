// run with 4 chains, 2k iters and adapt delta=0.9.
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
// Centered or non-centered? Here the non-centered parameterization is NOT the
// better one. Every rater has 8 ratings and sigma (~0.4) is small next to tau
// (~0.6), so the data pin down each alpha_j and tau stays away from zero: there
// is no funnel to remove. The centered model in
// 15-hierarchical_varying_intercept.stan gets about 5 to 8 times the effective
// sample size for alpha and tau (ESS_bulk 2398 and 4456 against 483 and 578
// here) with about a third of the leapfrog steps (7.5 against 20.4 per
// iteration); beta and alpha_j mix well in both.
// The non-centered parameterization pays off in the opposite situation: groups
// with little data each and a small tau.
// adapt delta=0.9: with the default 0.8 the Turing version of this model has a
// few divergent transitions for some seeds (Stan has none); with 0.9 neither has.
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
// results (CmdStan 2.40.0, seed 123, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.9):
// (table truncated: the 20 non-centered intercepts z are left out)
// Inference for Stan model: _15_hierarchical_varying_intercept_non_centered_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
//                      Mean      MCSE    StdDev       MAD         5%        50%        95%  ESS_bulk  ESS_tail  R_hat
//
// lp__             5.71e+01  2.06e-01  5.04e+00  5.03e+00   4.84e+01   5.75e+01   6.47e+01       593      1459   1.01
// accept_stat__       0.934  3.99e-03  8.00e-02  4.64e-02      0.770      0.963      1.000      3289      3887   1.01
// stepsize__          0.172       nan  6.58e-03  8.02e-03      0.163      0.173      0.179       nan       nan    nan
// treedepth__          4.11  3.32e-02  3.46e-01  0.00e+00       4.00       4.00       5.00       265       364   1.02
// n_leapfrog__         20.4  7.24e-01  9.80e+00  0.00e+00       15.0       15.0       31.0       341       625   1.02
// divergent__         0.000       nan  0.00e+00  0.00e+00      0.000      0.000      0.000       nan       nan    nan
// energy__            -44.1  2.41e-01  6.19e+00  6.32e+00      -53.7      -44.5      -33.5       660      1557   1.00
//
// alpha            3.31e-01  7.04e-03  1.53e-01  1.53e-01   7.57e-02   3.36e-01   5.82e-01       483       925   1.01
// beta[1]         -1.55e+00  2.20e-03  8.78e-02  8.86e-02  -1.70e+00  -1.55e+00  -1.41e+00      1598      2437   1.00
// beta[2]          4.14e-01  2.24e-03  8.77e-02  8.87e-02   2.73e-01   4.14e-01   5.59e-01      1561      2442   1.00
// beta[3]         -2.10e-01  2.13e-03  8.87e-02  8.59e-02  -3.53e-01  -2.11e-01  -6.20e-02      1754      2417   1.00
// sigma            3.96e-01  4.47e-04  2.39e-02  2.33e-02   3.59e-01   3.95e-01   4.38e-01      2924      2795   1.00
// tau              5.99e-01  4.87e-03  1.16e-01  1.08e-01   4.44e-01   5.83e-01   8.11e-01       578      1311   1.01
// alpha_j[1]      -1.73e-01  2.20e-03  1.44e-01  1.45e-01  -4.09e-01  -1.78e-01   6.53e-02      4423      3011   1.00
// alpha_j[2]       6.22e-01  2.31e-03  1.46e-01  1.46e-01   3.78e-01   6.21e-01   8.59e-01      4068      3181   1.00
// alpha_j[3]       7.43e-01  2.24e-03  1.46e-01  1.49e-01   5.09e-01   7.42e-01   9.85e-01      4288      3015  1.000
// alpha_j[4]       5.23e-01  2.14e-03  1.47e-01  1.45e-01   2.78e-01   5.24e-01   7.66e-01      4794      3141   1.00
// alpha_j[5]       3.00e-01  2.27e-03  1.43e-01  1.41e-01   6.93e-02   2.99e-01   5.37e-01      4109      2938   1.00
// alpha_j[6]      -2.69e-01  2.29e-03  1.45e-01  1.44e-01  -5.09e-01  -2.69e-01  -2.70e-02      4083      2942   1.00
// alpha_j[7]      -4.69e-01  2.50e-03  1.52e-01  1.48e-01  -7.18e-01  -4.67e-01  -2.18e-01      3734      2922   1.00
// alpha_j[8]      -2.46e-01  2.12e-03  1.45e-01  1.43e-01  -4.84e-01  -2.46e-01   1.43e-03      4576      2843   1.00
// alpha_j[9]      -7.44e-01  2.48e-03  1.52e-01  1.52e-01  -1.00e+00  -7.42e-01  -5.00e-01      3838      2843   1.00
// alpha_j[10]      9.73e-02  2.30e-03  1.49e-01  1.46e-01  -1.43e-01   9.40e-02   3.47e-01      4328      2688  1.000
// alpha_j[11]     -2.29e-01  2.32e-03  1.44e-01  1.45e-01  -4.60e-01  -2.30e-01   6.02e-03      4034      3111   1.00
// alpha_j[12]      7.53e-01  2.34e-03  1.49e-01  1.45e-01   5.13e-01   7.50e-01   9.95e-01      4098      2962   1.00
// alpha_j[13]      1.47e-01  2.52e-03  1.45e-01  1.43e-01  -8.63e-02   1.48e-01   3.81e-01      3395      3141  1.000
// alpha_j[14]      6.65e-01  2.42e-03  1.50e-01  1.49e-01   4.24e-01   6.66e-01   9.14e-01      3889      3007   1.00
// alpha_j[15]      7.53e-01  2.50e-03  1.49e-01  1.50e-01   5.05e-01   7.57e-01   9.98e-01      3700      2878   1.00
// alpha_j[16]      8.85e-01  2.31e-03  1.46e-01  1.47e-01   6.44e-01   8.84e-01   1.12e+00      4046      3169   1.00
// alpha_j[17]      1.35e+00  2.35e-03  1.47e-01  1.48e-01   1.11e+00   1.35e+00   1.59e+00      3949      2952   1.00
// alpha_j[18]      7.23e-01  2.13e-03  1.48e-01  1.50e-01   4.86e-01   7.21e-01   9.64e-01      4899      3215  1.000
// alpha_j[19]      4.71e-01  2.39e-03  1.44e-01  1.48e-01   2.31e-01   4.71e-01   7.07e-01      3679      2964  1.000
// alpha_j[20]      8.36e-01  2.42e-03  1.48e-01  1.50e-01   5.97e-01   8.34e-01   1.08e+00      3800      2927   1.00
//
// Samples were drawn using hmc with nuts.
// diagnostics: 0 of 4000 divergent transitions; 0 of 4000 transitions hit max treedepth (10).
// diagnose: Treedepth satisfactory for all transitions.
// diagnose: No divergent transitions found.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete, no problems detected.
