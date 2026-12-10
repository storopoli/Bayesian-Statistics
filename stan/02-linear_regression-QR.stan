// run with 4 chains and 2k iters.
// all data should be scaled to mean 0 and std 1:
// kidiq <- as.data.frame(scale(kidiq))
// kidiq data
// beta[K] is:
// 1. mom_hs
// 2. mom_iq
// 3. mom_age
data {
  int<lower=2> N;   // number of observations (>= 2 for the sqrt(N - 1) scaling)
  int<lower=1> K;   // number of independent variables
  matrix[N, K] X;   // data matrix
  vector[N] y;      // dependent variable vector
}
// new block with the QR transformations:
transformed data {
  matrix[N, K] Q_ast;
  matrix[K, K] R_ast;
  matrix[K, K] R_ast_inverse;
  // thin and scale the QR decomposition:
  Q_ast = qr_thin_Q(X) * sqrt(N - 1);
  R_ast = qr_thin_R(X) / sqrt(N - 1);
  R_ast_inverse = inverse(R_ast);
}
parameters {
  real alpha;           // intercept
  vector[K] theta;      // coefficients on Q_ast scale
  real<lower=0> sigma;  // model error
}
model {
  // priors
  alpha ~ student_t(3, 0, 2.5);
  // Following the Stan User's Guide, the prior is placed on theta (the
  // coefficients on the orthogonal Q_ast scale), not on beta. Since
  // beta = R_ast_inverse * theta, this induces a (slightly different,
  // correlated) prior on beta compared to 02-linear_regression.stan.
  theta ~ student_t(3, 0, 2.5);
  sigma ~ exponential(1);

  // likelihood
  y ~ normal(alpha + Q_ast * theta, sigma);
}
// We need to construct back our betas from the thetas:
generated quantities {
  vector[K] beta;
  beta = R_ast_inverse * theta; // coefficients on X scale
}
// results (CmdStan 2.40.0, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.8):
// Inference for Stan model: _02_linear_regression_QR_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
// Warmup took (0.12, 0.10, 0.12, 0.13) seconds, 0.47 seconds total
// Sampling took (0.16, 0.14, 0.16, 0.16) seconds, 0.62 seconds total
//
//                      Mean      MCSE    StdDev       MAD         5%        50%       95%  ESS_bulk  ESS_tail  ESS_bulk/s  R_hat
//
// lp__            -1.68e+02  3.61e-02  1.62e+00  1.39e+00  -1.71e+02  -1.67e+02 -1.66e+02      2041      2534        3308   1.00
// accept_stat__       0.908  1.42e-03  1.04e-01  7.79e-02      0.693      0.945      1.00      5753      3671        9324   1.00
// stepsize__          0.730       nan  3.61e-02  1.91e-02      0.694      0.719     0.790       nan       nan         nan    nan
// treedepth__          2.58       nan  5.00e-01  0.00e+00       2.00       3.00      3.00      3348      3321        5426   1.01
// n_leapfrog__         5.64       nan  1.90e+00  0.00e+00       3.00       7.00      7.00      2481      2411        4021   1.01
// divergent__         0.000       nan  0.00e+00  0.00e+00      0.000      0.000     0.000       nan       nan         nan    nan
// energy__              170  5.61e-02  2.28e+00  2.13e+00        167        170       174      1655      2332        2683   1.00
//
// alpha           -2.12e-04  5.74e-04  4.37e-02  4.38e-02  -7.15e-02  -4.53e-04  7.12e-02      5830      3265        9450   1.00
// theta[1]         2.37e-01  6.23e-04  4.27e-02  4.29e-02   1.67e-01   2.37e-01  3.07e-01      4727      2938        7662   1.00
// theta[2]         3.97e-01  6.48e-04  4.29e-02  4.26e-02   3.27e-01   3.98e-01  4.65e-01      4454      2678        7219   1.00
// theta[3]         3.04e-02  6.15e-04  4.25e-02  4.14e-02  -4.09e-02   3.06e-02  1.00e-01      4821      3068        7813   1.00
// sigma            8.91e-01  4.35e-04  3.05e-02  3.01e-02   8.42e-01   8.90e-01  9.42e-01      4988      3368        8084   1.00
// beta[1]          1.14e-01  6.59e-04  4.55e-02  4.53e-02   3.76e-02   1.15e-01  1.89e-01      4786      3080        7758   1.00
// beta[2]          4.13e-01  6.77e-04  4.48e-02  4.45e-02   3.40e-01   4.14e-01  4.84e-01      4451      2665        7213   1.00
// beta[3]          3.11e-02  6.30e-04  4.35e-02  4.24e-02  -4.19e-02   3.13e-02  1.02e-01      4821      3068        7813   1.00
//
// Samples were drawn using hmc with nuts.
// diagnostics: 0 of 4000 divergent transitions; 0 of 4000 transitions hit max treedepth (10).
// diagnose: Treedepth satisfactory for all transitions.
// diagnose: No divergent transitions found.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete, no problems detected.
