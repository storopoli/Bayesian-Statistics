// run with 4 chains, 2k iters and adapt delta=0.99.
// all data should be scaled to mean 0 and std 1:
// sparse_regression data
// R2-D2 prior (Zhang et al., 2022), in the Gaussian-kernel form used by brms
// (the prior of the paper has a Laplace kernel):
//   R^2 ~ Beta(mean_r2 * prec_r2, (1 - mean_r2) * prec_r2)  (mean_r2 = 0.5, prec_r2 = 1)
//   phi ~ Dirichlet(cons_d2, ..., cons_d2)                  (cons_d2 = 0.2)
//   tau^2 = sigma^2 * R^2 / (1 - R^2)
//   beta = z .* sqrt(phi * tau^2),  z ~ Normal(0, 1)
// The hyperparameters put the prior in its sparse regime:
// - cons_d2 < 0.5 gives the marginal prior of each beta_i an infinite spike at
//   zero, and the smaller it is, the more the small coefficients are shrunk.
//   It is a free choice here, as in brms (default 0.5); the paper ties it to
//   the number of predictors instead (cons_d2 = mean_r2 * prec_r2 / K).
// - b = (1 - mean_r2) * prec_r2 = 0.5 gives Cauchy-like tails (heavier if
//   b < 0.5), so the large coefficients are left alone. brms defaults to
//   prec_r2 = 2, i.e. b = 1.
// The Dirichlet is written as normalized Gamma variables, which is the same
// distribution:
//   phi = phi_raw / sum(phi_raw),  phi_raw_i ~ Gamma(cons_d2, 1)
// Declaring `simplex[K] phi` with `phi ~ dirichlet(rep_vector(0.2, K))` gives
// the same posterior and samples as well in Stan, but the built-in Dirichlet
// of the Turing version of this model left about 3% of divergent transitions
// at any target acceptance, so both versions use the form that samples cleanly
// in both languages.
// A small cons_d2 is also harder to sample. Over five seeds, the default adapt
// delta=0.8 leaves 4 to 7 divergent transitions of 4000, 0.95 leaves 0 to 8,
// and 0.99 none.
data {
  int<lower=1> N;   // number of observations
  int<lower=1> K;   // number of independent variables
  matrix[N, K] X;   // data matrix
  vector[N] y;      // dependent variable vector
}
parameters {
  real alpha;                 // intercept
  vector[K] z;                // standard normal for coefficients
  real<lower=0> sigma;        // model error
  real<lower=0, upper=1> r2;  // coefficient of determination
  vector<lower=0>[K] phi_raw; // unnormalized local shrinkage parameter
}
transformed parameters {
  simplex[K] phi = phi_raw / sum(phi_raw); // local shrinkage parameter
  real tau_2 = sigma^2 * r2 / (1 - r2);    // squared global scale tau^2
  vector[K] beta = z .* sqrt(phi * tau_2); // coefficients
}
model {
  // priors
  alpha ~ student_t(3, 0, 2.5);
  sigma ~ exponential(1);
  r2 ~ beta(0.5 * 1, (1 - 0.5) * 1); // mean_r2 = 0.5 and prec_r2 = 1
  phi_raw ~ gamma(0.2, 1);           // cons_d2 = 0.2
  z ~ std_normal();

  // likelihood
  y ~ normal(alpha + X * beta, sigma);
}
// results (CmdStan 2.40.0, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.99, random seed=123):
// (table truncated to the key parameters: alpha, sigma, r2, tau_2, beta)
// Inference for Stan model: _14_sparse_r2d2_regression_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
//                      Mean      MCSE    StdDev       MAD         5%        50%        95%  ESS_bulk  ESS_tail  ESS_bulk/s  R_hat
//
// lp__             2.32e+01  1.86e-01  5.75e+00  5.79e+00   1.33e+01   2.35e+01   3.21e+01       955      1841         134   1.00
// accept_stat__    9.90e-01  2.44e-03  1.86e-02  5.13e-03   9.63e-01   9.96e-01   1.00e+00      42.8      2193        6.00   1.06
// stepsize__       1.92e-02       nan  4.10e-03  3.61e-03   1.28e-02   2.03e-02   2.36e-02       nan       nan         nan    nan
// treedepth__      7.67e+00  2.44e-01  5.16e-01  0.00e+00   7.00e+00   8.00e+00   8.00e+00     10.00      10.0        1.40   1.31
// n_leapfrog__     2.48e+02  4.10e+01  9.62e+01  0.00e+00   1.27e+02   2.55e+02   5.11e+02      12.0      17.1        1.68   1.24
// divergent__      0.00e+00       nan  0.00e+00  0.00e+00   0.00e+00   0.00e+00   0.00e+00       nan       nan         nan    nan
// energy__        -1.68e+00  2.46e-01  7.46e+00  7.38e+00  -1.33e+01  -2.02e+00   1.14e+01       912      1756         128   1.00
//
// alpha            5.91e-04  4.53e-04  3.31e-02  3.21e-02  -5.44e-02   1.65e-04   5.56e-02      5373      2730         753   1.00
// sigma            3.28e-01  4.20e-04  2.60e-02  2.57e-02   2.89e-01   3.27e-01   3.73e-01      4051      2820         568   1.00
// r2               8.92e-01  1.25e-03  5.12e-02  4.91e-02   7.94e-01   8.99e-01   9.62e-01      1636      2233         229   1.00
// tau_2            1.17e+00  1.88e-02  7.96e-01  4.93e-01   4.36e-01   9.66e-01   2.61e+00      1830      2086         256   1.00
// beta[1]          4.94e-01  6.21e-04  3.64e-02  3.55e-02   4.33e-01   4.94e-01   5.54e-01      3519      3506         493   1.00
// beta[2]          4.60e-03  3.37e-04  2.14e-02  8.76e-03  -2.69e-02   1.93e-04   4.62e-02      3978      3999         557   1.00
// beta[3]          2.60e-01  5.51e-04  3.50e-02  3.49e-02   2.01e-01   2.61e-01   3.17e-01      4064      3517         569  1.000
// beta[4]          7.92e-03  3.56e-04  2.28e-02  9.55e-03  -2.16e-02   8.53e-04   5.31e-02      4012      4130         562   1.00
// beta[5]         -2.85e-01  5.77e-04  3.51e-02  3.47e-02  -3.41e-01  -2.86e-01  -2.27e-01      3774      3583         529   1.00
// beta[6]          2.13e-01  6.02e-04  3.69e-02  3.67e-02   1.53e-01   2.13e-01   2.74e-01      3804      3142         533  1.000
// beta[7]          1.42e-02  4.81e-04  2.55e-02  1.43e-02  -1.44e-02   4.45e-03   6.58e-02      2547      4204         357   1.00
// beta[8]          1.36e-01  5.63e-04  3.52e-02  3.43e-02   7.66e-02   1.37e-01   1.92e-01      4054      2515         568   1.00
// beta[9]         -2.09e-03  2.92e-04  2.00e-02  8.46e-03  -3.78e-02  -6.14e-05   2.97e-02      4614      4200         646   1.00
// beta[10]         1.40e-02  4.68e-04  2.51e-02  1.41e-02  -1.48e-02   4.10e-03   6.45e-02      2590      3978         363   1.00
// beta[11]         6.21e-02  1.18e-03  4.10e-02  4.42e-02  -2.00e-04   6.37e-02   1.29e-01      1279      1776         179   1.00
// beta[12]        -7.44e-03  3.78e-04  2.40e-02  1.04e-02  -5.53e-02  -6.20e-04   2.51e-02      3873      4004         543   1.00
// beta[13]        -7.11e-03  3.70e-04  2.18e-02  9.90e-03  -4.99e-02  -7.09e-04   2.14e-02      3177      4041         445   1.00
// beta[14]        -4.23e-01  5.65e-04  3.56e-02  3.52e-02  -4.82e-01  -4.23e-01  -3.64e-01      3984      3814         558   1.00
// beta[15]        -1.19e-02  4.46e-04  2.55e-02  1.24e-02  -6.32e-02  -2.55e-03   1.93e-02      3058      4049         429   1.00
// beta[16]        -5.34e-03  3.23e-04  2.07e-02  8.99e-03  -4.44e-02  -3.50e-04   2.39e-02      3809      4146         534   1.00
// beta[17]        -2.58e-03  3.31e-04  2.02e-02  8.24e-03  -4.12e-02  -3.47e-05   2.85e-02      3482      3654         488   1.00
// beta[18]         5.55e-03  3.46e-04  2.18e-02  9.82e-03  -2.57e-02   4.16e-04   4.83e-02      3670      4189         514   1.00
// beta[19]         3.44e-04  2.81e-04  1.93e-02  8.04e-03  -3.38e-02   3.94e-07   3.44e-02      4552      4167         638   1.00
// beta[20]        -3.39e-01  5.84e-04  3.64e-02  3.62e-02  -3.99e-01  -3.39e-01  -2.79e-01      3919      3622         549  1.000
//
// Samples were drawn using hmc with nuts.
// diagnostics: 0 of 4000 divergent transitions; 0 of 4000 transitions hit max treedepth (10).
// diagnose: Treedepth satisfactory for all transitions.
// diagnose: No divergent transitions found.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete, no problems detected.
// other seeds (1, 2, 3, 4), same settings: 0, 0, 0 and 0 divergent transitions;
// 0, 0, 0 and 0 transitions hit max treedepth.
