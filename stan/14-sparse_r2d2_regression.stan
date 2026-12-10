// run with 4 chains and 2k iters.
// all data should be scaled to mean 0 and std 1:
// sparse_regression data
// R2-D2 prior (Zhang et al., 2022):
//   R^2 ~ Beta(mean_r2 * prec_r2, (1 - mean_r2) * prec_r2)  (mean_r2 = 0.5, prec_r2 = 2)
//   phi ~ Dirichlet(cons_d2, ..., cons_d2)                  (cons_d2 = 1)
//   tau^2 = sigma^2 * R^2 / (1 - R^2)
//   beta = z .* sqrt(phi * tau^2),  z ~ Normal(0, 1)
data {
  int<lower=1> N;   // number of observations
  int<lower=1> K;   // number of independent variables
  matrix[N, K] X;   // data matrix
  vector[N] y;      // dependent variable vector
}
parameters {
  real alpha;                // intercept
  vector[K] z;               // standard normal for coefficients
  real<lower=0> sigma;       // model error
  real<lower=0, upper=1> r2; // coefficient of determination
  simplex[K] phi;            // local shrinkage parameter
}
transformed parameters {
  real tau_2 = sigma^2 * r2 / (1 - r2);    // squared global scale tau^2
  vector[K] beta = z .* sqrt(phi * tau_2);  // coefficients
}
model {
  // priors
  alpha ~ student_t(3, 0, 2.5);
  sigma ~ exponential(1);
  r2 ~ beta(0.5 * 2, (1 - 0.5) * 2); // mean_r2 = 0.5 and prec_r2 = 2
  phi ~ dirichlet(rep_vector(1, K)); // cons_d2 = 1
  z ~ std_normal();

  // likelihood
  y ~ normal(alpha + X * beta, sigma);
}
// results (CmdStan 2.40.0, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.8):
// (table truncated to the key parameters: alpha, sigma, r2, tau_2, beta)
// Inference for Stan model: _14_sparse_r2d2_regression_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
// Warmup took (0.92, 1.0, 1.1, 1.1) seconds, 4.1 seconds total
// Sampling took (0.73, 1.3, 1.4, 1.2) seconds, 4.6 seconds total
//
//                      Mean      MCSE    StdDev       MAD         5%        50%        95%  ESS_bulk  ESS_tail  ESS_bulk/s  R_hat
//
// lp__            -2.52e+01  1.88e-01  5.92e+00  5.97e+00  -3.54e+01  -2.49e+01  -1.59e+01      1006      1865         217   1.00
// accept_stat__    9.19e-01  1.38e-03  9.23e-02  5.64e-02   7.28e-01   9.52e-01      0.998      4630      3933         998   1.00
// stepsize__       9.39e-02       nan  4.72e-03  6.07e-03   8.75e-02   9.41e-02      0.100       nan       nan         nan    nan
// treedepth__      5.33e+00  7.73e-02  4.72e-01  0.00e+00   5.00e+00   5.00e+00       6.00      83.0      83.1        17.9   1.04
// n_leapfrog__     4.93e+01  1.95e+00  1.66e+01  0.00e+00   3.10e+01   6.30e+01       63.0       216       175        46.5   1.02
// divergent__      0.00e+00       nan  0.00e+00  0.00e+00   0.00e+00   0.00e+00      0.000       nan       nan         nan    nan
// energy__         4.61e+01  2.37e-01  7.43e+00  7.72e+00   3.46e+01   4.58e+01       58.8       987      1738         213   1.00
//
// alpha           -3.31e-04  4.84e-04  3.30e-02  3.28e-02  -5.44e-02  -4.79e-06   5.41e-02      4660      2875        1005  1.000
// sigma            3.34e-01  4.92e-04  2.66e-02  2.57e-02   2.94e-01   3.32e-01   3.80e-01      2989      2759         645   1.00
// r2               8.41e-01  1.37e-03  5.34e-02  5.27e-02   7.44e-01   8.46e-01   9.19e-01      1484      2514         320   1.00
// tau_2            6.70e-01  7.16e-03  2.86e-01  2.23e-01   3.42e-01   6.08e-01   1.20e+00      1579      2567         341   1.00
// beta[1]          4.86e-01  5.79e-04  3.73e-02  3.73e-02   4.25e-01   4.86e-01   5.46e-01      4175      3629         900  1.000
// beta[2]          1.05e-02  4.89e-04  3.25e-02  3.11e-02  -4.10e-02   9.50e-03   6.63e-02      4348      3650         937   1.00
// beta[3]          2.55e-01  5.63e-04  3.73e-02  3.72e-02   1.93e-01   2.55e-01   3.16e-01      4399      3512         948   1.00
// beta[4]          1.62e-02  4.93e-04  3.35e-02  3.18e-02  -3.66e-02   1.46e-02   7.25e-02      4586      3480         989   1.00
// beta[5]         -2.83e-01  5.87e-04  3.70e-02  3.76e-02  -3.43e-01  -2.83e-01  -2.22e-01      4018      3475         866   1.00
// beta[6]          2.17e-01  6.47e-04  3.78e-02  3.69e-02   1.54e-01   2.17e-01   2.78e-01      3473      2766         749   1.00
// beta[7]          3.27e-02  5.40e-04  3.31e-02  3.29e-02  -1.86e-02   3.16e-02   9.04e-02      3727      3363         804  1.000
// beta[8]          1.34e-01  5.69e-04  3.60e-02  3.60e-02   7.54e-02   1.34e-01   1.93e-01      4078      3191         879   1.00
// beta[9]         -8.61e-03  5.15e-04  3.31e-02  3.25e-02  -6.25e-02  -8.00e-03   4.76e-02      4113      3191         887   1.00
// beta[10]         3.25e-02  5.57e-04  3.39e-02  3.40e-02  -2.13e-02   3.16e-02   8.90e-02      3691      3283         796   1.00
// beta[11]         7.50e-02  5.27e-04  3.73e-02  3.71e-02   1.37e-02   7.44e-02   1.37e-01      4983      2716        1074   1.00
// beta[12]        -1.87e-02  5.17e-04  3.50e-02  3.43e-02  -7.87e-02  -1.72e-02   3.62e-02      4567      3735         985   1.00
// beta[13]        -1.26e-02  4.94e-04  3.15e-02  3.02e-02  -6.52e-02  -1.20e-02   3.86e-02      4070      3000         877   1.00
// beta[14]        -4.26e-01  5.88e-04  3.86e-02  3.80e-02  -4.88e-01  -4.26e-01  -3.62e-01      4320      3758         931   1.00
// beta[15]        -3.30e-02  5.83e-04  3.70e-02  3.77e-02  -9.69e-02  -3.13e-02   2.48e-02      3936      3666         849   1.00
// beta[16]        -1.13e-02  4.56e-04  3.19e-02  3.03e-02  -6.63e-02  -1.05e-02   4.15e-02      4872      3709        1050  1.000
// beta[17]        -1.04e-02  4.68e-04  3.14e-02  2.96e-02  -6.46e-02  -9.13e-03   3.91e-02      4401      3768         949  1.000
// beta[18]         1.46e-02  4.85e-04  3.14e-02  3.01e-02  -3.53e-02   1.41e-02   6.81e-02      4181      3734         901  1.000
// beta[19]        -1.77e-03  4.86e-04  3.22e-02  3.11e-02  -5.43e-02  -1.79e-03   5.15e-02      4382      3591         945   1.00
// beta[20]        -3.37e-01  5.81e-04  3.74e-02  3.82e-02  -3.98e-01  -3.37e-01  -2.76e-01      4172      3205         899   1.00
//
// Samples were drawn using hmc with nuts.
// diagnostics: 0 of 4000 divergent transitions; 0 of 4000 transitions hit max treedepth (10).
// diagnose: Treedepth satisfactory for all transitions.
// diagnose: No divergent transitions found.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete, no problems detected.
