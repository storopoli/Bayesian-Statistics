// run with 4 chains, 2k iters and adapt delta=0.95.
// all data should be scaled to mean 0 and std 1:
// sparse_regression data
// Horseshoe+ prior (Bhadra et al., 2017), as in the slides:
//   beta_i | lambda_i ~ Normal(0, lambda_i)
//   lambda_i | eta_i, tau ~ Cauchy+(0, tau * eta_i)
//   eta_i ~ Cauchy+(0, 1)
//   tau ~ Cauchy+(0, 1 / K)
// beta uses a non-centered parameterization (same prior):
//   beta_i = lambda_i * z_i, z_i ~ Normal(0, 1)
// lambda is kept centered: making it non-centered too
// (lambda = tau * eta .* lambda_raw) gave more divergences and treedepth hits.
// The horseshoe+ has very heavy tails and a hard posterior geometry: even with
// adapt delta=0.95 a small fraction (~2%) of transitions diverge on this data
// (centered beta: ~4%). The regularized horseshoe
// (13-sparse_finnish_horseshoe_regression.stan) samples cleanly.
data {
  int<lower=1> N;   // number of observations
  int<lower=1> K;   // number of independent variables
  matrix[N, K] X;   // data matrix
  vector[N] y;      // dependent variable vector
}
parameters {
  real alpha;                // intercept
  vector<lower=0>[K] lambda; // local shrinkage factor
  vector<lower=0>[K] eta;    // additional local shrinkage factor
  real<lower=0> sigma;       // model error
  real<lower=0> tau;         // global shrinkage factor
  vector[K] z;               // standard normal for coefficients
}
transformed parameters {
  vector[K] beta = lambda .* z; // coefficients for independent variables
}
model {
  // priors
  alpha ~ student_t(3, 0, 2.5);
  lambda ~ cauchy(0, tau * eta);
  eta ~ cauchy(0, 1);
  sigma ~ exponential(1);
  tau ~ cauchy(0, 1.0 / K);  // real division: 1 / K would be integer division (= 0)
  z ~ std_normal();          // => beta ~ normal(0, lambda)

  // likelihood
  y ~ normal(alpha + X * beta, sigma);
}
// results (CmdStan 2.40.0, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.95):
// (table truncated to the key parameters: alpha, sigma, tau, beta)
// Inference for Stan model: _12_sparse_horseshoe_p_regression_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
// Warmup took (8.3, 8.4, 7.9, 8.0) seconds, 33 seconds total
// Sampling took (7.3, 13, 9.3, 12) seconds, 42 seconds total
//
//                      Mean      MCSE    StdDev       MAD         5%        50%        95%  ESS_bulk  ESS_tail  ESS_bulk/s  R_hat
//
// lp__            -7.64e+00  2.01e-01  6.88e+00  6.89e+00  -1.96e+01  -7.30e+00   3.31e+00      1163      2368        27.5  1.000
// accept_stat__    9.74e-01  2.13e-03  8.29e-02  6.35e-03   8.95e-01   9.95e-01   1.00e+00       187      2430        4.42   1.02
// stepsize__       1.28e-02       nan  2.49e-03  1.72e-03   1.04e-02   1.20e-02   1.69e-02       nan       nan         nan    nan
// treedepth__      8.30e+00  2.40e-01  5.52e-01  0.00e+00   8.00e+00   8.00e+00   9.00e+00      10.8      2000       0.256   1.28
// n_leapfrog__     3.70e+02  6.64e+01  1.31e+02  0.00e+00   2.55e+02   2.55e+02   5.11e+02      9.26      8.20       0.219   1.39
// divergent__      1.82e-02       nan  1.34e-01  0.00e+00   0.00e+00   0.00e+00   0.00e+00       nan       nan         nan    nan
// energy__         3.92e+01  2.66e-01  8.92e+00  8.79e+00   2.51e+01   3.89e+01   5.44e+01      1127      2027        26.7   1.00
//
// alpha           -4.63e-04  4.70e-04  3.21e-02  3.18e-02  -5.23e-02  -9.26e-04   5.34e-02      4839      2807         115   1.00
// sigma            3.27e-01  4.23e-04  2.59e-02  2.50e-02   2.88e-01   3.26e-01   3.74e-01      3988      2679        94.5   1.00
// tau              5.66e-02  7.69e-04  3.19e-02  2.59e-02   1.95e-02   4.99e-02   1.14e-01      2049      2392        48.5   1.00
// beta[1]          4.98e-01  6.24e-04  3.73e-02  3.75e-02   4.37e-01   4.98e-01   5.60e-01      3606      3225        85.4   1.00
// beta[2]          4.73e-03  3.09e-04  2.04e-02  1.07e-02  -2.57e-02   8.39e-04   4.31e-02      4560      3583         108   1.00
// beta[3]          2.60e-01  5.75e-04  3.56e-02  3.52e-02   2.02e-01   2.60e-01   3.19e-01      3894      2746        92.2   1.00
// beta[4]          7.42e-03  3.55e-04  2.22e-02  1.16e-02  -2.16e-02   1.70e-03   4.93e-02      3787      3742        89.7  0.999
// beta[5]         -2.87e-01  5.72e-04  3.53e-02  3.43e-02  -3.46e-01  -2.87e-01  -2.29e-01      3821      3308        90.5   1.00
// beta[6]          2.11e-01  5.97e-04  3.63e-02  3.60e-02   1.52e-01   2.11e-01   2.72e-01      3733      2771        88.4   1.00
// beta[7]          1.27e-02  3.98e-04  2.35e-02  1.38e-02  -1.61e-02   5.37e-03   6.10e-02      3266      3479        77.4   1.00
// beta[8]          1.32e-01  6.89e-04  3.64e-02  3.60e-02   7.07e-02   1.33e-01   1.89e-01      2899      2157        68.7   1.00
// beta[9]         -2.14e-03  3.25e-04  1.93e-02  1.00e-02  -3.58e-02  -2.81e-04   3.02e-02      3748      3867        88.8  1.000
// beta[10]         1.34e-02  3.79e-04  2.42e-02  1.44e-02  -1.45e-02   5.04e-03   6.27e-02      3617      3644        85.7   1.00
// beta[11]         5.53e-02  1.02e-03  4.08e-02  4.72e-02  -1.81e-03   5.49e-02   1.24e-01      1559      2038        36.9   1.00
// beta[12]        -7.14e-03  3.71e-04  2.34e-02  1.15e-02  -5.35e-02  -1.35e-03   2.41e-02      3742      3980        88.6   1.00
// beta[13]        -6.71e-03  3.01e-04  2.02e-02  1.12e-02  -4.55e-02  -1.75e-03   2.00e-02      4205      3502        99.6   1.00
// beta[14]        -4.24e-01  5.54e-04  3.65e-02  3.62e-02  -4.84e-01  -4.24e-01  -3.64e-01      4356      3264         103   1.00
// beta[15]        -1.15e-02  3.97e-04  2.43e-02  1.30e-02  -6.02e-02  -3.93e-03   1.81e-02      3663      3806        86.8  1.000
// beta[16]        -4.50e-03  2.99e-04  2.03e-02  1.09e-02  -4.21e-02  -8.59e-04   2.52e-02      4659      4192         110  1.000
// beta[17]        -1.87e-03  3.09e-04  1.99e-02  1.00e-02  -3.88e-02  -1.31e-04   2.97e-02      4396      3823         104   1.00
// beta[18]         5.01e-03  3.12e-04  2.05e-02  1.13e-02  -2.34e-02   8.17e-04   4.32e-02      4052      3954        96.0   1.00
// beta[19]        -2.60e-05  2.67e-04  1.89e-02  1.03e-02  -3.23e-02  -2.46e-05   3.23e-02      5344      3828         127   1.00
// beta[20]        -3.39e-01  6.07e-04  3.64e-02  3.74e-02  -3.98e-01  -3.39e-01  -2.79e-01      3603      2968        85.3   1.00
//
// Samples were drawn using hmc with nuts.
// diagnostics: 73 of 4000 divergent transitions; 0 of 4000 transitions hit max treedepth (10).
// diagnose: Treedepth satisfactory for all transitions.
// diagnose: 73 of 4000 (1.82%) transitions ended with a divergence.
// diagnose: These divergent transitions indicate that HMC is not fully able to explore the posterior distribution.
// diagnose: Try increasing adapt delta closer to 1.
// diagnose: If this doesn't remove all divergences, try to reparameterize the model.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete.
