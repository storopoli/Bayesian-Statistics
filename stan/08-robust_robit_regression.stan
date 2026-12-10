// run with 4 chains and 2k iters.
// X data should be scaled to mean 0 and std 1:
// wells[2:5] <- as.data.frame(scale(wells[2:5]))
// wells data
// beta[K] is:
// 1. arsenic
// 2. dist
// 3. assoc
// 4. educ
// Robit: latent z_i = alpha + X_i * beta + eps_i, eps_i ~ Student(nu, 0, sqrt((nu - 2) / nu)),
// so P(y_i = 1) = Student_t_CDF(alpha + X_i * beta | nu, 0, sqrt((nu - 2) / nu)).
// nu ~ Gamma(2, 0.1) truncated to [2, 100]. The slides specify (2, inf), but
// without the upper bound the sampler fails in CmdStan 2.40: when nu jumps to
// very large values (e.g. during step size initialization) the gradient of the
// Student-t CDF w.r.t. nu overflows (boost hypergeometric_pFq numeric overflow)
// and most chains die. Gamma(2, 0.1) puts only ~0.05% of its mass above 100,
// so the bound barely changes the prior. The truncation constant does not
// depend on any parameter, so no T[2, 100] is needed.
// The likelihood uses the vectorized log CDF, P(y_i) = F((2 y_i - 1) * eta_i),
// which is faster and numerically more stable than bernoulli(student_t_cdf(...)).
data {
  int<lower=1> N;                     // number of observations
  int<lower=1> K;                     // number of independent variables
  matrix[N, K] X;                     // data matrix
  array[N] int<lower=0, upper=1> y;   // dependent variable vector
}
transformed data {
  vector[N] sgn = 2 * to_vector(y) - 1; // +1 if y = 1, -1 if y = 0
}
parameters {
  real alpha;                         // intercept
  vector[K] beta;                     // coefficients for independent variables
  real<lower=2, upper=100> nu;        // degrees of freedom (see header)
}
model {
  // priors
  alpha ~ student_t(3, 0, 2.5);
  beta ~ student_t(3, 0, 2.5);
  nu ~ gamma(2, 0.1);

  // likelihood
  {
    vector[N] eta = alpha + X * beta;
    real s = sqrt((nu - 2) / nu);     // unit-variance scale of the latent errors
    // P(y = 1) = P(z > 0) = F(eta) and, by symmetry, P(y = 0) = F(-eta)
    target += student_t_lcdf(sgn .* eta | nu, 0, s);
  }
}
// results (CmdStan 2.40.0, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.8, nu upper bound 100):
// Inference for Stan model: _08_robust_robit_regression_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
// Warmup took (184, 171, 162, 162) seconds, 11 minutes total
// Sampling took (91, 95, 106, 90) seconds, 6.4 minutes total
//
//                      Mean      MCSE    StdDev       MAD         5%        50%        95%  ESS_bulk  ESS_tail  ESS_bulk/s  R_hat
//
// lp__            -1.95e+03  3.87e-02  1.69e+00  1.51e+00  -1.96e+03  -1.95e+03  -1.95e+03      1871      2564        4.90   1.00
// accept_stat__       0.883  6.20e-03  1.66e-01  8.23e-02      0.553      0.937       1.00      1632      1455        4.28   1.01
// stepsize__          0.580       nan  4.75e-02  4.25e-02      0.508      0.585      0.641       nan       nan         nan    nan
// treedepth__          2.74  1.36e-02  4.52e-01  0.00e+00       2.00       3.00       3.00      1289      1694        3.38   1.02
// n_leapfrog__         6.54       nan  1.87e+00  0.00e+00       3.00       7.00       7.00       321      1974       0.842   1.02
// divergent__         0.000       nan  0.00e+00  0.00e+00      0.000      0.000      0.000       nan       nan         nan    nan
// energy__             1957  5.81e-02  2.40e+00  2.33e+00       1953       1956       1961      1717      2357        4.50   1.00
//
// alpha            1.94e-01  4.69e-04  2.43e-02  2.43e-02   1.53e-01   1.94e-01   2.33e-01      2873      1561        7.53   1.00
// beta[1]          2.94e-01  5.69e-04  2.87e-02  2.85e-02   2.47e-01   2.95e-01   3.41e-01      2620      2078        6.87   1.00
// beta[2]         -2.00e-01  4.69e-04  2.45e-02  2.43e-02  -2.41e-01  -1.99e-01  -1.59e-01      2728      2502        7.15   1.00
// beta[3]         -3.61e-02  3.48e-04  2.29e-02  2.24e-02  -7.43e-02  -3.60e-02   1.72e-03      4394      2827        11.5   1.00
// beta[4]          9.98e-02  3.77e-04  2.26e-02  2.30e-02   6.24e-02   9.98e-02   1.37e-01      3593      2237        9.42   1.00
// nu               1.95e+01  2.39e-01  1.29e+01  1.10e+01   5.19e+00   1.64e+01   4.53e+01      2019      1395        5.29   1.00
//
// Samples were drawn using hmc with nuts.
// diagnostics: 0 of 4000 divergent transitions; 0 of 4000 transitions hit max treedepth (10).
// diagnose: Treedepth satisfactory for all transitions.
// diagnose: No divergent transitions found.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete, no problems detected.
