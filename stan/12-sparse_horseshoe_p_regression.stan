// run with 4 chains, 2k iters and adapt delta=0.99.
// all data should be scaled to mean 0 and std 1:
// sparse_regression data
// Horseshoe+ prior (Bhadra et al., 2017), as in the slides:
//   beta_i | lambda_i ~ Normal(0, lambda_i)
//   lambda_i | eta_i, tau ~ Cauchy+(0, tau * eta_i)
//   eta_i ~ Cauchy+(0, 1)
//   tau ~ Cauchy+(0, 1 / K)
// Implemented with a non-centered parameterization (same prior):
//   lambda_i = tau * eta_i * lambda_raw_i, lambda_raw_i ~ Cauchy+(0, 1)
//     (the Cauchy is a scale family)
//   beta_i = lambda_i * z_i, z_i ~ Normal(0, 1)
// The horseshoe+ has very heavy tails and a hard posterior geometry, and no
// setting tried here removes the divergent transitions. Over five seeds:
//   lambda non-centered, adapt delta=0.99: 0.5% to 1.5% (19 to 58 of 4000)
//   lambda non-centered, adapt delta=0.95: 2.4% to 3.8%
//   lambda centered,     adapt delta=0.99: 1.0% to 1.8%
//   lambda centered,     adapt delta=0.95: 2.9% to 5.4%
// (centered: lambda ~ cauchy(0, tau * eta)). With adapt delta=0.99 the step
// size gets so small that 14% to 33% of the transitions also stop at the
// maximum tree depth of 10. The coefficients (beta) and tau agree across seeds;
// the means and standard deviations of the heavy-tailed scales (eta,
// lambda_raw) do not, so read their quantiles instead. The regularized
// horseshoe (13-sparse_finnish_horseshoe_regression.stan) is much easier to sample.
data {
  int<lower=1> N;   // number of observations
  int<lower=1> K;   // number of independent variables
  matrix[N, K] X;   // data matrix
  vector[N] y;      // dependent variable vector
}
parameters {
  real alpha;                    // intercept
  vector<lower=0>[K] lambda_raw; // standardized local shrinkage factor
  vector<lower=0>[K] eta;        // additional local shrinkage factor
  real<lower=0> sigma;           // model error
  real<lower=0> tau;             // global shrinkage factor
  vector[K] z;                   // standard normal for coefficients
}
transformed parameters {
  vector[K] lambda = tau * eta .* lambda_raw; // local shrinkage factor
  vector[K] beta = lambda .* z;               // coefficients for independent variables
}
model {
  // priors
  alpha ~ student_t(3, 0, 2.5);
  lambda_raw ~ cauchy(0, 1); // => lambda ~ cauchy(0, tau * eta)
  eta ~ cauchy(0, 1);
  sigma ~ exponential(1);
  tau ~ cauchy(0, 1.0 / K);  // real division: 1 / K would be integer division (= 0)
  z ~ std_normal();          // => beta ~ normal(0, lambda)

  // likelihood
  y ~ normal(alpha + X * beta, sigma);
}
// results (CmdStan 2.40.0, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.99, random seed=123):
// (table truncated to the key parameters: alpha, sigma, tau, beta)
// Inference for Stan model: _12_sparse_horseshoe_p_regression_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
//                       Mean      MCSE    StdDev       MAD         5%        50%        95%  ESS_bulk  ESS_tail  ESS_bulk/s  R_hat
//
// lp__             -7.26e+00  1.87e-01  6.77e+00  6.93e+00  -1.88e+01  -6.99e+00   3.37e+00      1334      2455        60.0   1.00
// accept_stat__     9.89e-01  9.26e-04  5.03e-02  3.34e-03   9.72e-01   9.97e-01   1.00e+00      54.1      3508        2.43   1.05
// stepsize__        5.97e-03       nan  1.32e-03  8.90e-04   3.81e-03   6.41e-03   7.25e-03       nan       nan         nan    nan
// treedepth__       9.32e+00  3.00e-01  4.96e-01  0.00e+00   9.00e+00   9.00e+00   1.00e+01       nan       nan         nan    nan
// n_leapfrog__      7.11e+02  1.50e+02  2.52e+02  0.00e+00   5.11e+02   5.11e+02   1.02e+03       nan       nan         nan    nan
// divergent__       4.75e-03       nan  6.88e-02  0.00e+00   0.00e+00   0.00e+00   0.00e+00       nan       nan         nan    nan
// energy__          3.87e+01  2.56e-01  8.73e+00  8.82e+00   2.52e+01   3.83e+01   5.37e+01      1176      1866        52.9   1.00
//
// alpha             3.92e-04  4.83e-04  3.28e-02  3.29e-02  -5.32e-02   4.30e-04   5.39e-02      4704      2621         212   1.00
// sigma             3.27e-01  3.97e-04  2.51e-02  2.52e-02   2.89e-01   3.26e-01   3.72e-01      4222      2803         190  1.000
// tau               5.74e-02  6.74e-04  3.20e-02  2.57e-02   2.02e-02   5.01e-02   1.19e-01      2170      2736        97.6   1.00
// beta[1]           4.97e-01  6.82e-04  3.70e-02  3.73e-02   4.37e-01   4.97e-01   5.59e-01      3031      2914         136   1.00
// beta[2]           5.06e-03  2.72e-04  2.01e-02  1.11e-02  -2.57e-02   1.05e-03   4.38e-02      5460      3908         246  1.000
// beta[3]           2.61e-01  5.34e-04  3.46e-02  3.37e-02   2.06e-01   2.61e-01   3.18e-01      4185      3241         188  1.000
// beta[4]           7.80e-03  3.36e-04  2.22e-02  1.21e-02  -2.12e-02   1.88e-03   5.27e-02      4187      3617         188  1.000
// beta[5]          -2.87e-01  5.53e-04  3.50e-02  3.47e-02  -3.43e-01  -2.87e-01  -2.29e-01      4033      3238         181   1.00
// beta[6]           2.13e-01  5.40e-04  3.47e-02  3.37e-02   1.56e-01   2.13e-01   2.70e-01      4149      3127         187   1.00
// beta[7]           1.26e-02  3.78e-04  2.41e-02  1.41e-02  -1.61e-02   4.97e-03   6.03e-02      3384      4199         152   1.00
// beta[8]           1.32e-01  6.57e-04  3.59e-02  3.52e-02   7.09e-02   1.32e-01   1.89e-01      3100      2130         139   1.00
// beta[9]          -2.18e-03  2.84e-04  1.97e-02  1.04e-02  -3.80e-02  -3.51e-04   2.89e-02      4983      3607         224   1.00
// beta[10]          1.24e-02  4.05e-04  2.37e-02  1.31e-02  -1.52e-02   4.50e-03   6.14e-02      3112      3566         140   1.00
// beta[11]          5.68e-02  9.71e-04  4.07e-02  4.66e-02  -1.35e-03   5.61e-02   1.24e-01      1706      2239        76.7   1.00
// beta[12]         -7.17e-03  3.49e-04  2.21e-02  1.14e-02  -5.06e-02  -1.51e-03   2.27e-02      3893      4077         175  1.000
// beta[13]         -6.91e-03  3.03e-04  2.10e-02  1.11e-02  -4.74e-02  -1.55e-03   2.12e-02      4850      3520         218   1.00
// beta[14]         -4.22e-01  5.73e-04  3.58e-02  3.54e-02  -4.80e-01  -4.22e-01  -3.64e-01      3900      3164         175  1.000
// beta[15]         -1.18e-02  3.74e-04  2.42e-02  1.42e-02  -5.99e-02  -4.24e-03   1.75e-02      3753      3958         169   1.00
// beta[16]         -4.72e-03  2.73e-04  1.98e-02  1.13e-02  -4.25e-02  -9.18e-04   2.35e-02      5273      3825         237   1.00
// beta[17]         -2.24e-03  2.86e-04  1.96e-02  1.06e-02  -3.68e-02  -2.52e-04   2.94e-02      4642      3867         209   1.00
// beta[18]          5.45e-03  3.03e-04  2.08e-02  1.00e-02  -2.36e-02   1.05e-03   4.66e-02      4837      3831         218   1.00
// beta[19]         -2.92e-04  2.86e-04  1.88e-02  1.04e-02  -3.30e-02  -8.75e-06   3.11e-02      4629      3719         208   1.00
// beta[20]         -3.40e-01  5.95e-04  3.59e-02  3.53e-02  -3.99e-01  -3.41e-01  -2.80e-01      3664      3269         165  1.000
//
// Samples were drawn using hmc with nuts.
// diagnostics: 19 of 4000 divergent transitions; 1300 of 4000 transitions hit max treedepth (10).
// diagnose: 1300 of 4000 (32.50%) transitions hit the maximum treedepth limit of 10, or 2^10 leapfrog steps.
// diagnose: Trajectories that are prematurely terminated due to this limit will result in slow exploration.
// diagnose: For optimal performance, increase this limit.
// diagnose: 19 of 4000 (0.47%) transitions ended with a divergence.
// diagnose: These divergent transitions indicate that HMC is not fully able to explore the posterior distribution.
// diagnose: Try increasing adapt delta closer to 1.
// diagnose: If this doesn't remove all divergences, try to reparameterize the model.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete.
// other seeds (1, 2, 3, 4), same settings: 25, 43, 58 and 25 divergent transitions;
// 1000, 1150, 550 and 1260 transitions hit max treedepth.
