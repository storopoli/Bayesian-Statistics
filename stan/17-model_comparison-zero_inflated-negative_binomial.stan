// run with 4 chains and 2k iters.
// X data should be scaled to mean 0 and std 1:
// roaches[2:5] <- as.data.frame(scale(roaches[2:5]))
// roaches data
// beta[K] is:
// 1. roach1
// 2. treatment
// 3. senior
// 4. exposure2
// loo_zero_inflated_neg_binomial <- zero_inflated_neg_binomial_fit$loo()
// loo_compare(loo_poisson, loo_neg_binomial, loo_zero_inflated_poisson, loo_zero_inflated_neg_binomial)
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
generated quantities {
  vector[N] log_lik;
  for (n in 1:N) {
    if (y[n] == 0) {
      log_lik[n] = log_sum_exp(bernoulli_lpmf(1 | gamma),
                               bernoulli_lpmf(0 | gamma) +
                               neg_binomial_2_log_lpmf(y[n] | alpha + X[n] * beta, phi));
    } else {
      log_lik[n] = bernoulli_lpmf(0 | gamma) +
                   neg_binomial_2_log_lpmf(y[n] | alpha + X[n] * beta, phi);
    }
  }
}
// results (CmdStan 2.40.0, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.8):
// (table truncated to the key parameters: alpha, beta, gamma, phi)
// Inference for Stan model: _17_model_comparison_zero_inflated_negative_binomial_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
// Warmup took (5.5, 4.3, 6.5, 5.2) seconds, 22 seconds total
// Sampling took (5.0, 4.8, 5.1, 4.5) seconds, 19 seconds total
//
//                      Mean      MCSE    StdDev       MAD         5%        50%        95%  ESS_bulk  ESS_tail  ESS_bulk/s  R_hat
//
// lp__            -8.98e+02  4.94e-02  1.95e+00  1.76e+00  -9.02e+02  -8.98e+02  -8.96e+02      1640      2040        84.6   1.00
// accept_stat__       0.834  6.28e-03  2.34e-01  8.67e-02      0.247      0.935       1.00      1657      2586        85.5   1.01
// stepsize__          0.437       nan  3.58e-02  2.65e-02      0.403      0.425      0.495       nan       nan         nan    nan
// treedepth__          2.97  3.18e-02  3.77e-01  0.00e+00       2.00       3.00       4.00       331      2931        17.1   1.02
// n_leapfrog__         8.18  4.66e-01  3.23e+00  0.00e+00       7.00       7.00       15.0       124       128        6.41   1.03
// divergent__         0.000       nan  0.00e+00  0.00e+00      0.000      0.000      0.000       nan       nan         nan    nan
// energy__              902  7.20e-02  2.69e+00  2.58e+00        898        901        906      1434      2025        74.0   1.00
//
// alpha            2.90e+00  2.33e-03  1.28e-01  1.24e-01   2.70e+00   2.90e+00   3.11e+00      3083      2366         159  0.999
// beta[1]          9.25e-01  3.29e-03  1.82e-01  1.81e-01   6.47e-01   9.12e-01   1.24e+00      3190      2848         165   1.00
// beta[2]         -3.67e-01  2.06e-03  1.23e-01  1.21e-01  -5.75e-01  -3.65e-01  -1.70e-01      3570      2627         184   1.00
// beta[3]         -1.44e-01  2.11e-03  1.24e-01  1.24e-01  -3.44e-01  -1.46e-01   6.51e-02      3514      2320         181   1.00
// beta[4]          1.88e-01  3.87e-03  2.01e-01  2.03e-01  -1.13e-01   1.72e-01   5.33e-01      2992      1813         154   1.00
// gamma            6.22e-02  1.24e-03  4.86e-02  4.69e-02   5.29e-03   5.07e-02   1.60e-01      1431      1692        73.9   1.00
// phi              3.00e-01  1.10e-03  4.25e-02  3.80e-02   2.42e-01   2.94e-01   3.78e-01      1775      1248        91.6   1.00
//
// Samples were drawn using hmc with nuts.
// diagnostics: 0 of 4000 divergent transitions; 0 of 4000 transitions hit max treedepth (10).
// diagnose: Treedepth satisfactory for all transitions.
// diagnose: No divergent transitions found.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete, no problems detected.
//
// loo results (PSIS-LOO on log_lik, same algorithm as loo::loo / loo_compare;
// model1 = poisson, model2 = negative binomial, model3 = zero-inflated poisson,
// model4 = zero-inflated negative binomial):
//       elpd_diff se_diff
// model2       0.0     0.0
// model4      -0.7     0.5
// model3   -3654.5   546.6
// model1   -5359.6   717.2
// elpd_loo (SE): model1 -6257.4 (735.5), model2 -897.8 (37.9), model3 -4552.3 (567.6), model4 -898.5 (37.8)
// Pareto k > 0.7: model1 14, model2 1, model3 14, model4 1 observations (the Poisson models are badly misspecified)
