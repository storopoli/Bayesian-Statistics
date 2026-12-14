// run with 4 chains, 2k iters and adapt delta=0.99.
// all data should be scaled to mean 0 and std 1:
// sparse_regression data
// Horseshoe prior (Carvalho et al., 2009), as in the slides:
//   beta_i | lambda_i, tau ~ Normal(0, lambda_i * tau)
//   lambda_i ~ Cauchy+(0, 1)
//   tau ~ Cauchy+(0, 1)
// Implemented with a non-centered parameterization (same prior):
//   beta_i = z_i * lambda_i * tau, z_i ~ Normal(0, 1)
// The centered version, beta ~ normal(0, lambda * tau), gives 10% to 18%
// divergent transitions on this data with the default adapt delta=0.8 (funnel
// between beta, lambda and tau; three seeds). Non-centered with adapt delta=0.8
// still gives 5% to 8% (three seeds); with adapt delta=0.99, 0.4% to 1.7%
// remain (16 to 68 of 4000 over fifteen seeds). This is a known difficulty of
// the horseshoe's heavy tails, which motivates the regularized horseshoe in
// 13-sparse_finnish_horseshoe_regression.stan.
// With adapt delta=0.99 the step size is small, and how many transitions stop
// at the maximum tree depth of 10 depends on the step size each chain adapts
// to: at most 2 of 4000 in eight of the fifteen seeds, more than 5% in five
// (up to 24%).
data {
  int<lower=1> N;   // number of observations
  int<lower=1> K;   // number of independent variables
  matrix[N, K] X;   // data matrix
  vector[N] y;      // dependent variable vector
}
parameters {
  real alpha;                // intercept
  vector<lower=0>[K] lambda; // local shrinkage factor
  real<lower=0> sigma;       // model error
  real<lower=0> tau;         // global shrinkage factor
  vector[K] z;               // standard normal for coefficients
}
transformed parameters {
  vector[K] beta = z .* lambda * tau; // coefficients for independent variables
}
model {
  // priors
  alpha ~ student_t(3, 0, 2.5);
  lambda ~ cauchy(0, 1);
  sigma ~ exponential(1);
  tau ~ cauchy(0, 1);
  z ~ std_normal();          // => beta ~ normal(0, lambda * tau)

  // likelihood
  y ~ normal(alpha + X * beta, sigma);
}
// results (CmdStan 2.40.0, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.99, random seed=123):
// (table truncated to the key parameters: alpha, sigma, tau, beta)
// Inference for Stan model: _11_sparse_horseshoe_regression_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
//                      Mean      MCSE    StdDev       MAD         5%        50%        95%  ESS_bulk  ESS_tail  ESS_bulk/s  R_hat
//
// lp__             2.09e+01  1.82e-01  5.71e+00  5.72e+00   1.11e+01   2.13e+01   2.97e+01       983      1806        92.3   1.00
// accept_stat__    9.84e-01  2.04e-03  7.06e-02  3.95e-03   9.55e-01   9.97e-01   1.00e+00       256      1732        24.0   1.02
// stepsize__       1.10e-02       nan  1.97e-03  2.14e-03   8.85e-03   1.07e-02   1.39e-02       nan       nan         nan    nan
// treedepth__      8.47e+00  2.78e-01  5.59e-01  0.00e+00   8.00e+00   8.00e+00   9.00e+00      7.90      2000       0.742   1.47
// n_leapfrog__     4.10e+02  6.60e+01  1.29e+02  0.00e+00   2.55e+02   5.11e+02   5.11e+02      8.98      7.72       0.843   1.39
// divergent__      6.50e-03       nan  8.04e-02  0.00e+00   0.00e+00   0.00e+00   0.00e+00       nan       nan         nan    nan
// energy__         4.47e-01  2.39e-01  7.35e+00  7.33e+00  -1.12e+01   1.68e-01   1.30e+01       949      1678        89.1   1.00
//
// alpha            1.83e-04  4.13e-04  3.20e-02  3.20e-02  -5.23e-02  -2.41e-04   5.41e-02      5961      2834         560   1.00
// sigma            3.28e-01  4.19e-04  2.61e-02  2.56e-02   2.88e-01   3.26e-01   3.75e-01      3948      2922         371   1.00
// tau              1.04e-01  1.27e-03  4.89e-02  4.04e-02   4.48e-02   9.44e-02   1.96e-01      1341      1736         126   1.00
// beta[1]          4.94e-01  5.93e-04  3.70e-02  3.73e-02   4.33e-01   4.94e-01   5.54e-01      3897      3443         366  1.000
// beta[2]          7.61e-03  3.69e-04  2.51e-02  2.02e-02  -2.97e-02   4.04e-03   5.24e-02      4432      3746         416   1.00
// beta[3]          2.58e-01  5.76e-04  3.66e-02  3.63e-02   1.97e-01   2.59e-01   3.19e-01      4067      3504         382  1.000
// beta[4]          1.11e-02  4.37e-04  2.68e-02  2.11e-02  -2.84e-02   6.16e-03   6.14e-02      3629      3446         341   1.00
// beta[5]         -2.86e-01  5.56e-04  3.52e-02  3.40e-02  -3.42e-01  -2.86e-01  -2.26e-01      4065      3534         382   1.00
// beta[6]          2.13e-01  5.86e-04  3.65e-02  3.64e-02   1.52e-01   2.14e-01   2.73e-01      3930      3092         369  1.000
// beta[7]          2.08e-02  4.99e-04  2.93e-02  2.51e-02  -1.89e-02   1.52e-02   7.48e-02      3113      3340         292   1.00
// beta[8]          1.31e-01  6.12e-04  3.61e-02  3.55e-02   7.00e-02   1.32e-01   1.89e-01      3535      2414         332   1.00
// beta[9]         -4.05e-03  3.69e-04  2.59e-02  1.93e-02  -4.85e-02  -2.04e-03   3.84e-02      5015      3614         471   1.00
// beta[10]         2.15e-02  5.17e-04  2.89e-02  2.66e-02  -1.75e-02   1.65e-02   7.50e-02      2810      3112         264   1.00
// beta[11]         6.47e-02  8.51e-04  3.83e-02  3.98e-02   1.53e-03   6.49e-02   1.29e-01      1993      1401         187   1.00
// beta[12]        -1.17e-02  4.25e-04  2.80e-02  2.19e-02  -6.39e-02  -6.44e-03   2.87e-02      4182      3963         393   1.00
// beta[13]        -1.09e-02  3.86e-04  2.58e-02  2.06e-02  -5.80e-02  -6.95e-03   2.76e-02      4443      3746         417  1.000
// beta[14]        -4.26e-01  5.70e-04  3.69e-02  3.70e-02  -4.87e-01  -4.27e-01  -3.66e-01      4195      3871         394   1.00
// beta[15]        -2.10e-02  5.12e-04  3.00e-02  2.67e-02  -7.44e-02  -1.60e-02   2.15e-02      3272      3826         307  1.000
// beta[16]        -7.81e-03  3.61e-04  2.53e-02  2.01e-02  -5.38e-02  -4.01e-03   3.17e-02      4785      4080         449   1.00
// beta[17]        -5.19e-03  3.82e-04  2.57e-02  1.93e-02  -5.16e-02  -2.01e-03   3.56e-02      4551      3450         427  1.000
// beta[18]         8.09e-03  3.52e-04  2.49e-02  1.95e-02  -3.07e-02   4.27e-03   5.33e-02      4914      3778         461   1.00
// beta[19]        -7.15e-04  3.41e-04  2.43e-02  1.87e-02  -4.22e-02  -3.66e-04   3.87e-02      5004      3946         470   1.00
// beta[20]        -3.40e-01  5.69e-04  3.70e-02  3.68e-02  -4.02e-01  -3.39e-01  -2.79e-01      4257      3394         400   1.00
//
// Samples were drawn using hmc with nuts.
// diagnostics: 26 of 4000 divergent transitions; 0 of 4000 transitions hit max treedepth (10).
// diagnose: Treedepth satisfactory for all transitions.
// diagnose: 26 of 4000 (0.65%) transitions ended with a divergence.
// diagnose: These divergent transitions indicate that HMC is not fully able to explore the posterior distribution.
// diagnose: Try increasing adapt delta closer to 1.
// diagnose: If this doesn't remove all divergences, try to reparameterize the model.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete.
// other seeds (1, 2, 3, 4), same settings: 68, 20, 30 and 46 divergent transitions;
// 2, 0, 0 and 0 transitions hit max treedepth.
