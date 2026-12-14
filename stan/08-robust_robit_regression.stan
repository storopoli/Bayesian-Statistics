// run with 4 chains and 2k iters.
// X data should be scaled to mean 0 and std 1:
// wells[2:5] <- as.data.frame(scale(wells[2:5]))
// wells data
// beta[K] is:
// 1. arsenic
// 2. dist
// 3. assoc
// 4. educ
// Robit: latent z_i = alpha + X_i * beta + eps_i, eps_i ~ Student(nu, 0, s), s = sqrt((nu - 2) / nu),
// so P(y_i = 1) = Student_t_CDF(alpha + X_i * beta | nu, 0, s).
// The scale s gives the errors unit variance for every nu (the probit is the
// limit nu -> infinity), while the logistic errors of 03-logistic_regression
// have variance pi^2 / 3. So the coefficients here are about half the logit
// ones: that is the scale of the latent errors, not robustness.
// nu is fixed at 4 (transformed data). It could be given a prior instead, e.g.
// nu ~ gamma(2, 0.1) with lower bound 2, but these binary data do not identify
// it (its posterior stays at the prior), s -> 0 as nu -> 2 makes a funnel that
// causes divergent transitions, and the gradient of the CDF w.r.t. nu is expensive.
// The likelihood uses the vectorized log CDF, P(y_i) = F((2 y_i - 1) * eta_i),
// which is faster and numerically more stable than bernoulli(student_t_cdf(...)).
data {
  int<lower=1> N;                     // number of observations
  int<lower=1> K;                     // number of independent variables
  matrix[N, K] X;                     // data matrix
  array[N] int<lower=0, upper=1> y;   // dependent variable vector
}
transformed data {
  real<lower=2> nu = 4;                 // degrees of freedom (fixed, see header)
  real s = sqrt((nu - 2) / nu);         // unit-variance scale of the latent errors
  vector[N] sgn = 2 * to_vector(y) - 1; // +1 if y = 1, -1 if y = 0
}
parameters {
  real alpha;                         // intercept
  vector[K] beta;                     // coefficients for independent variables
}
model {
  // priors
  alpha ~ student_t(3, 0, 2.5);
  beta ~ student_t(3, 0, 2.5);

  // likelihood
  {
    vector[N] eta = alpha + X * beta;
    // P(y = 1) = P(z > 0) = F(eta) and, by symmetry, P(y = 0) = F(-eta)
    target += student_t_lcdf(sgn .* eta | nu, 0, s);
  }
}
// results (CmdStan 2.40.0, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.8, random seed=123):
// Inference for Stan model: _08_robust_robit_regression_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
//                      Mean      MCSE    StdDev       MAD         5%        50%        95%  ESS_bulk  ESS_tail  R_hat
//
// lp__            -1.96e+03  3.34e-02  1.56e+00  1.40e+00  -1.96e+03  -1.96e+03  -1.95e+03      2192      3105   1.00
// accept_stat__       0.900  1.47e-03  1.07e-01  8.63e-02      0.682      0.937       1.00      6075      4026   1.00
// stepsize__          0.732       nan  3.71e-02  2.37e-02      0.671      0.745      0.768       nan       nan    nan
// treedepth__          2.51  1.08e-02  5.07e-01  0.00e+00       2.00       3.00       3.00      2682      2482   1.01
// n_leapfrog__         5.59  4.78e-02  1.93e+00  0.00e+00       3.00       7.00       7.00      2998      2620   1.01
// divergent__         0.000       nan  0.00e+00  0.00e+00      0.000      0.000      0.000       nan       nan    nan
// energy__             1958  5.38e-02  2.24e+00  2.12e+00       1955       1958       1963      1750      2893   1.00
//
// alpha            1.61e-01  2.67e-04  1.82e-02  1.81e-02   1.32e-01   1.61e-01   1.91e-01      4712      3045   1.00
// beta[1]          2.52e-01  3.53e-04  2.26e-02  2.27e-02   2.14e-01   2.51e-01   2.89e-01      4142      3208   1.00
// beta[2]         -1.66e-01  3.11e-04  1.93e-02  1.94e-02  -1.98e-01  -1.65e-01  -1.34e-01      3934      3264   1.00
// beta[3]         -2.85e-02  2.68e-04  1.82e-02  1.81e-02  -5.89e-02  -2.84e-02   1.03e-03      4649      2981   1.00
// beta[4]          8.07e-02  2.67e-04  1.84e-02  1.87e-02   5.02e-02   8.10e-02   1.11e-01      4827      3120  1.000
//
// Samples were drawn using hmc with nuts.
// diagnostics: 0 of 4000 divergent transitions; 0 of 4000 transitions hit max treedepth (10).
// diagnose: Treedepth satisfactory for all transitions.
// diagnose: No divergent transitions found.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete, no problems detected.
