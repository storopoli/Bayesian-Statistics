// run with 4 chains, 2k iters and adapt delta=0.99.
// all data should be scaled to mean 0 and std 1:
// sparse_regression data
// Horseshoe prior (Carvalho et al., 2009), as in the slides:
//   beta_i | lambda_i, tau ~ Normal(0, lambda_i * tau)
//   lambda_i ~ Cauchy+(0, 1)
//   tau ~ Cauchy+(0, 1)
// Implemented with a non-centered parameterization (same prior):
//   beta_i = z_i * lambda_i * tau, z_i ~ Normal(0, 1)
// The centered version, beta ~ normal(0, lambda * tau), gives ~15% divergent
// transitions on this data (funnel between beta, lambda and tau). Non-centered
// with the default adapt delta=0.8 still gives ~4%; with adapt delta=0.99
// ~0.6% remain (a known difficulty of the horseshoe's heavy tails, which
// motivates the regularized horseshoe in 13-sparse_finnish_horseshoe_regression.stan).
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
// results (CmdStan 2.40.0, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.99):
// (table truncated to the key parameters: alpha, sigma, tau, beta)
// Inference for Stan model: _11_sparse_horseshoe_regression_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
// Warmup took (5.7, 6.3, 4.5, 6.5) seconds, 23 seconds total
// Sampling took (6.9, 8.2, 5.9, 6.4) seconds, 27 seconds total
//
//                      Mean      MCSE    StdDev       MAD         5%        50%        95%  ESS_bulk  ESS_tail  ESS_bulk/s  R_hat
//
// lp__             2.06e+01  1.78e-01  5.78e+00  5.80e+00   1.06e+01   2.08e+01   2.95e+01      1058      1868        38.6   1.00
// accept_stat__    9.88e-01  1.62e-03  6.22e-02  2.76e-03   9.71e-01   9.98e-01   1.00e+00       130      2097        4.74   1.03
// stepsize__       8.97e-03       nan  1.44e-03  1.60e-03   6.94e-03   9.25e-03   1.04e-02       nan       nan         nan    nan
// treedepth__      8.79e+00  1.46e-01  4.75e-01  0.00e+00   8.00e+00   9.00e+00   9.00e+00      19.8      18.8       0.724   1.14
// n_leapfrog__     4.95e+02  3.51e+01  1.26e+02  0.00e+00   2.55e+02   5.11e+02   5.11e+02      29.3      35.3        1.07   1.09
// divergent__      6.25e-03       nan  7.88e-02  0.00e+00   0.00e+00   0.00e+00   0.00e+00       nan       nan         nan    nan
// energy__         9.11e-01  2.28e-01  7.30e+00  7.04e+00  -1.07e+01   7.39e-01   1.34e+01      1039      1667        37.9   1.00
//
// alpha            6.14e-05  4.46e-04  3.33e-02  3.23e-02  -5.51e-02  -5.56e-06   5.53e-02      5889      2766         215   1.00
// sigma            3.28e-01  4.02e-04  2.58e-02  2.63e-02   2.89e-01   3.27e-01   3.74e-01      4372      2866         159   1.00
// tau              1.04e-01  1.28e-03  4.70e-02  4.11e-02   4.44e-02   9.52e-02   1.91e-01      1260      1820        46.0   1.00
// beta[1]          4.95e-01  5.80e-04  3.69e-02  3.64e-02   4.35e-01   4.95e-01   5.57e-01      4075      3553         149   1.00
// beta[2]          6.91e-03  3.80e-04  2.53e-02  2.03e-02  -3.25e-02   3.61e-03   5.11e-02      4417      3359         161  1.000
// beta[3]          2.58e-01  5.75e-04  3.69e-02  3.71e-02   1.98e-01   2.57e-01   3.19e-01      4133      3666         151   1.00
// beta[4]          1.15e-02  4.16e-04  2.67e-02  2.06e-02  -2.77e-02   6.77e-03   5.98e-02      3922      3491         143  1.000
// beta[5]         -2.84e-01  5.92e-04  3.68e-02  3.72e-02  -3.43e-01  -2.84e-01  -2.25e-01      3877      2766         141   1.00
// beta[6]          2.13e-01  6.01e-04  3.67e-02  3.66e-02   1.53e-01   2.14e-01   2.73e-01      3743      3237         137   1.00
// beta[7]          2.20e-02  4.60e-04  2.95e-02  2.71e-02  -1.72e-02   1.68e-02   7.69e-02      3722      3617         136   1.00
// beta[8]          1.33e-01  6.30e-04  3.64e-02  3.59e-02   7.24e-02   1.35e-01   1.91e-01      3454      2579         126   1.00
// beta[9]         -3.93e-03  3.70e-04  2.57e-02  1.88e-02  -4.91e-02  -1.91e-03   3.70e-02      4978      3714         182   1.00
// beta[10]         2.13e-02  4.87e-04  2.98e-02  2.61e-02  -1.88e-02   1.59e-02   7.75e-02      3214      3158         117   1.00
// beta[11]         6.48e-02  7.44e-04  3.83e-02  4.04e-02   1.30e-03   6.45e-02   1.27e-01      2573      1398        93.9   1.00
// beta[12]        -1.13e-02  4.09e-04  2.80e-02  2.16e-02  -6.28e-02  -6.69e-03   2.94e-02      4564      3828         166  1.000
// beta[13]        -9.43e-03  3.87e-04  2.50e-02  1.94e-02  -5.47e-02  -5.18e-03   2.77e-02      4095      3714         149   1.00
// beta[14]        -4.27e-01  5.71e-04  3.68e-02  3.67e-02  -4.87e-01  -4.27e-01  -3.66e-01      4162      3451         152   1.00
// beta[15]        -2.08e-02  4.70e-04  3.04e-02  2.67e-02  -7.76e-02  -1.55e-02   2.07e-02      3843      4045         140   1.00
// beta[16]        -7.56e-03  3.51e-04  2.54e-02  1.95e-02  -5.34e-02  -3.30e-03   3.16e-02      5081      3900         185  1.000
// beta[17]        -5.13e-03  3.66e-04  2.51e-02  1.92e-02  -5.08e-02  -2.37e-03   3.42e-02      4612      4101         168   1.00
// beta[18]         7.96e-03  3.66e-04  2.60e-02  2.02e-02  -3.21e-02   4.20e-03   5.49e-02      4911      3473         179  1.000
// beta[19]        -3.85e-04  3.34e-04  2.42e-02  1.86e-02  -4.00e-02  -5.18e-04   4.13e-02      5135      3898         187   1.00
// beta[20]        -3.40e-01  6.00e-04  3.73e-02  3.67e-02  -4.01e-01  -3.40e-01  -2.79e-01      3900      3422         142   1.00
//
// Samples were drawn using hmc with nuts.
// diagnostics: 25 of 4000 divergent transitions; 8 of 4000 transitions hit max treedepth (10).
// diagnose: 8 of 4000 (0.20%) transitions hit the maximum treedepth limit of 10, or 2^10 leapfrog steps.
// diagnose: Trajectories that are prematurely terminated due to this limit will result in slow exploration.
// diagnose: For optimal performance, increase this limit.
// diagnose: 25 of 4000 (0.62%) transitions ended with a divergence.
// diagnose: These divergent transitions indicate that HMC is not fully able to explore the posterior distribution.
// diagnose: Try increasing adapt delta closer to 1.
// diagnose: If this doesn't remove all divergences, try to reparameterize the model.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete.
