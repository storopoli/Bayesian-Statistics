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
  int<lower=1> N;               // number of observations
  int<lower=1> K;               // number of independent variables
  matrix[N, K] X;               // data matrix
  array[N] int<lower=0> y;      // dependent variable vector
}
parameters {
  real alpha;                   // intercept
  vector[K] beta;               // coefficients for independent variables
  real<lower=0, upper=1> gamma; // zero-inflation probability (P of a structural zero)
  real<lower=0> phi;            // reciprocal dispersion (precision) of the negative binomial
}
model {
  // priors
  alpha ~ student_t(3, 0, 2.5);
  beta ~ student_t(3, 0, 2.5);
  gamma ~ beta(1, 1);
  phi ~ gamma(0.01, 0.01);     // shape = rate = 0.01, heavy-tailed positive prior on phi

  // likelihood
  for (n in 1:N) {
    if (y[n] == 0) {
      target += log_sum_exp(bernoulli_lpmf(1 | gamma),
                            bernoulli_lpmf(0 | gamma) +
                            neg_binomial_2_log_lpmf(y[n] | alpha + X[n] * beta, phi));
    } else {
      target += bernoulli_lpmf(0 | gamma) +
                neg_binomial_2_log_lpmf(y[n] | alpha + X[n] * beta, phi);
    }
  }
}
// results (CmdStan 2.40.0, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.8):
// Inference for Stan model: _10_robust_zero_inflated_regression_negative_binomial_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
// Warmup took (3.1, 3.1, 3.0, 2.9) seconds, 12 seconds total
// Sampling took (3.8, 4.4, 3.0, 3.7) seconds, 15 seconds total
//
//                      Mean      MCSE    StdDev       MAD         5%        50%        95%  ESS_bulk  ESS_tail  ESS_bulk/s  R_hat
//
// lp__            -8.98e+02  4.87e-02  1.94e+00  1.75e+00  -9.02e+02  -8.98e+02  -8.96e+02      1653      2359         111   1.00
// accept_stat__       0.893  1.59e-02  1.87e-01  4.45e-02      0.430      0.965       1.00       406      1591        27.4   1.02
// stepsize__          0.351       nan  4.17e-02  5.70e-02      0.302      0.350      0.404       nan       nan         nan    nan
// treedepth__          3.33  1.14e-01  5.29e-01  0.00e+00       3.00       3.00       4.00      51.9      43.5        3.50   1.06
// n_leapfrog__         11.3  9.52e-01  4.13e+00  0.00e+00       7.00       15.0       15.0      48.3      41.3        3.25   1.06
// divergent__         0.000       nan  0.00e+00  0.00e+00      0.000      0.000      0.000       nan       nan         nan    nan
// energy__              902  7.09e-02  2.69e+00  2.64e+00        898        901        906      1467      2257        98.9   1.00
//
// alpha            2.90e+00  2.59e-03  1.29e-01  1.30e-01   2.70e+00   2.90e+00   3.12e+00      2462      2395         166   1.00
// beta[1]          9.32e-01  3.48e-03  1.88e-01  1.89e-01   6.38e-01   9.23e-01   1.26e+00      2988      2469         201   1.00
// beta[2]         -3.68e-01  2.09e-03  1.22e-01  1.17e-01  -5.73e-01  -3.69e-01  -1.65e-01      3445      2419         232   1.00
// beta[3]         -1.40e-01  2.05e-03  1.22e-01  1.17e-01  -3.41e-01  -1.39e-01   6.04e-02      3613      2791         243   1.00
// beta[4]          1.84e-01  3.62e-03  1.95e-01  1.92e-01  -1.10e-01   1.70e-01   5.25e-01      3092      2500         208   1.00
// gamma            6.23e-02  1.17e-03  4.97e-02  4.84e-02   4.21e-03   5.07e-02   1.62e-01      1760      1638         119   1.00
// phi              3.01e-01  1.12e-03  4.42e-02  3.82e-02   2.41e-01   2.94e-01   3.81e-01      1957      1381         132   1.00
//
// Samples were drawn using hmc with nuts.
// diagnostics: 0 of 4000 divergent transitions; 0 of 4000 transitions hit max treedepth (10).
// diagnose: Treedepth satisfactory for all transitions.
// diagnose: No divergent transitions found.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete, no problems detected.
