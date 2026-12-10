// run with 4 chains and 2k iters.
// X data should be scaled to mean 0 and std 1:
// roaches[2:5] <- as.data.frame(scale(roaches[2:5]))
// roaches data
// beta[K] is:
// 1. roach1
// 2. treatment
// 3. senior
// 4. exposure2
// loo_zero_inflated_poisson <- zero_inflated_poisson_fit$loo()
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
}
model {
  // priors
  alpha ~ student_t(3, 0, 2.5);
  beta ~ student_t(3, 0, 2.5);
  gamma ~ beta(1, 1);

  // likelihood
  for (n in 1:N) {
    if (y[n] == 0) {
      target += log_sum_exp(bernoulli_lpmf(1 | gamma),
                            bernoulli_lpmf(0 | gamma) +
                            poisson_log_lpmf(y[n] | alpha + X[n] * beta));
    } else {
      target += bernoulli_lpmf(0 | gamma) +
                poisson_log_lpmf(y[n] | alpha + X[n] * beta);
    }
  }
}
generated quantities {
  vector[N] log_lik;
  for (n in 1:N) {
    if (y[n] == 0) {
      log_lik[n] = log_sum_exp(bernoulli_lpmf(1 | gamma),
                               bernoulli_lpmf(0 | gamma) +
                               poisson_log_lpmf(y[n] | alpha + X[n] * beta));
    } else {
      log_lik[n] = bernoulli_lpmf(0 | gamma) +
                   poisson_log_lpmf(y[n] | alpha + X[n] * beta);
    }
  }
}
// results (CmdStan 2.40.0, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.8):
// (table truncated to the key parameters: alpha, beta, gamma)
// Inference for Stan model: _17_model_comparison_zero_inflated_poisson_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
// Warmup took (1.9, 1.8, 2.0, 2.0) seconds, 7.7 seconds total
// Sampling took (2.0, 1.9, 2.4, 1.8) seconds, 8.1 seconds total
//
//                      Mean      MCSE    StdDev       MAD         5%        50%        95%  ESS_bulk  ESS_tail  ESS_bulk/s  R_hat
//
// lp__            -4.41e+03  4.27e-02  1.76e+00  1.61e+00  -4.41e+03  -4.41e+03  -4.40e+03      1724      2352         214   1.00
// accept_stat__       0.917  1.37e-03  9.28e-02  6.65e-02      0.727      0.949       1.00      4735      4102         588   1.00
// stepsize__          0.544       nan  1.18e-02  9.72e-03      0.529      0.542      0.562       nan       nan         nan    nan
// treedepth__          2.80  7.16e-03  4.05e-01  0.00e+00       2.00       3.00       3.00      3268      3323         406   1.00
// n_leapfrog__         6.65       nan  1.56e+00  0.00e+00       3.00       7.00       7.00       nan       nan         nan    nan
// divergent__         0.000       nan  0.00e+00  0.00e+00      0.000      0.000      0.000       nan       nan         nan    nan
// energy__             4409  6.31e-02  2.47e+00  2.39e+00       4405       4408       4413      1557      2510         193   1.00
//
// alpha            3.41e+00  2.30e-04  1.47e-02  1.44e-02   3.38e+00   3.41e+00   3.43e+00      4110      2812         511   1.00
// beta[1]          3.87e-01  9.75e-05  6.79e-03  6.73e-03   3.76e-01   3.87e-01   3.98e-01      4894      3542         608  1.000
// beta[2]         -2.15e-01  1.57e-04  1.18e-02  1.15e-02  -2.35e-01  -2.15e-01  -1.96e-01      5728      2911         711   1.00
// beta[3]         -7.71e-02  2.11e-04  1.55e-02  1.51e-02  -1.03e-01  -7.67e-02  -5.18e-02      5401      2823         671   1.00
// beta[4]          3.25e-02  1.38e-04  1.14e-02  1.17e-02   1.36e-02   3.27e-02   5.12e-02      6938      3002         862   1.00
// gamma            3.60e-01  3.85e-04  2.96e-02  2.95e-02   3.12e-01   3.60e-01   4.10e-01      5969      2987         741  1.000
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
