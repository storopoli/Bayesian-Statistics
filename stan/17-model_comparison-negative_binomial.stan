// run with 4 chains and 2k iters.
// X data should be scaled to mean 0 and std 1:
// roaches[2:5] <- as.data.frame(scale(roaches[2:5]))
// roaches data
// beta[K] is:
// 1. roach1
// 2. treatment
// 3. senior
// 4. exposure2
// loo_neg_binomial <- neg_binomial_fit$loo()
// loo_compare(loo_poisson, loo_neg_binomial, loo_zero_inflated_poisson, loo_zero_inflated_neg_binomial)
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
  y ~ neg_binomial_2_log(alpha + X * beta, phi);
}
generated quantities {
  vector[N] log_lik;
  for (n in 1:N) {
    log_lik[n] = neg_binomial_2_log_lpmf(y[n] | alpha + X[n] * beta, phi);
  }
}
// results (CmdStan 2.40.0, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.8):
// (table truncated to the key parameters: alpha, beta, phi)
// Inference for Stan model: _17_model_comparison_negative_binomial_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
// Warmup took (1.6, 1.7, 1.6, 1.8) seconds, 6.7 seconds total
// Sampling took (2.5, 2.2, 2.4, 2.4) seconds, 9.6 seconds total
//
//                      Mean      MCSE    StdDev       MAD         5%        50%        95%  ESS_bulk  ESS_tail  ESS_bulk/s  R_hat
//
// lp__            -8.94e+02  4.18e-02  1.74e+00  1.58e+00  -8.98e+02  -8.94e+02  -8.92e+02      1801      2173         188   1.00
// accept_stat__       0.905  1.18e-02  1.08e-01  7.53e-02      0.685      0.941       1.00       691      2918        72.1   1.02
// stepsize__          0.662       nan  5.57e-02  6.57e-02      0.603      0.653      0.738       nan       nan         nan    nan
// treedepth__          2.69  4.08e-02  4.65e-01  0.00e+00       2.00       3.00       3.00       350       420        36.5   1.02
// n_leapfrog__         6.17  8.72e-02  1.64e+00  0.00e+00       3.00       7.00       7.00       537       593        56.1   1.02
// divergent__         0.000       nan  0.00e+00  0.00e+00      0.000      0.000      0.000       nan       nan         nan    nan
// energy__              897  6.31e-02  2.46e+00  2.36e+00        894        897        902      1594      1806         166   1.00
//
// alpha            2.84e+00  1.71e-03  1.23e-01  1.21e-01   2.64e+00   2.84e+00   3.05e+00      5225      3304         545   1.00
// beta[1]          9.78e-01  2.78e-03  1.92e-01  1.88e-01   6.80e-01   9.66e-01   1.31e+00      4958      2806         517   1.00
// beta[2]         -3.77e-01  1.75e-03  1.26e-01  1.25e-01  -5.90e-01  -3.72e-01  -1.74e-01      5302      2949         553   1.00
// beta[3]         -1.53e-01  1.83e-03  1.22e-01  1.21e-01  -3.51e-01  -1.54e-01   5.11e-02      4487      2971         468   1.00
// beta[4]          1.79e-01  2.91e-03  1.95e-01  1.98e-01  -1.13e-01   1.63e-01   5.25e-01      4998      2484         521   1.00
// phi              2.66e-01  3.40e-04  2.55e-02  2.51e-02   2.26e-01   2.65e-01   3.10e-01      5761      2856         601   1.00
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
