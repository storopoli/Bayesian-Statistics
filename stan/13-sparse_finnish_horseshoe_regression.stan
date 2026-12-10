// run with 4 chains, 2k iters and adapt delta=0.99.
// all data should be scaled to mean 0 and std 1:
// sparse_regression data
// Regularized ("Finnish") horseshoe (Piironen & Vehtari, 2017):
//   beta_i = z_i * tau * lambda_tilde_i,  z_i ~ Normal(0, 1)
//   lambda_tilde_i^2 = c^2 lambda_i^2 / (c^2 + tau^2 lambda_i^2)
//   lambda_i ~ Cauchy+(0, 1)                 (nu_local = 1, as in the slides)
//   tau ~ Student-t+(1, 0, tau_0 * sigma)    (nu_global = 1, tau_0 = 3)
//   c^2 ~ Inv-Gamma(slab_df / 2, slab_df * slab_scale^2 / 2)  (slab_df = 4, slab_scale = 2)
// tau_0 = 3 is a fixed, fairly wide choice; Piironen & Vehtari recommend
// tau_0 = p_0 / (K - p_0) / sqrt(N) (times sigma, as here), where p_0 is the
// prior guess of the number of relevant (non-zero) coefficients.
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
  real<lower=0> c_aux;       // auxiliary slab variable: c^2 = slab_scale^2 * c_aux
  vector[K] z;               // standard normal for coefficients
}
transformed parameters {
  real c = 2 * sqrt(c_aux);                 // slab_scale = 2
  vector[K] lambda_tilde = sqrt(c^2 * square(lambda) ./ (c^2 + tau^2 * square(lambda)));
  vector[K] beta = z .* lambda_tilde * tau;  // coefficients
}
model {
  // priors
  alpha ~ student_t(3, 0, 2.5);
  z ~ std_normal();
  lambda ~ student_t(1, 0, 1);           // nu_local = 1, i.e. Cauchy+(0, 1)
  sigma ~ exponential(1);
  tau ~ student_t(1, 0, 3 * sigma);      // tau_0 = 3 and nu_global = 1
  c_aux ~ inv_gamma(0.5 * 4 , 0.5 * 4 ); // slab_df = 4

  // likelihood
  y ~ normal(alpha + X * beta, sigma);
}
// results (CmdStan 2.40.0, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.99):
// (table truncated to the key parameters: alpha, sigma, tau, c, beta)
// Inference for Stan model: _13_sparse_finnish_horseshoe_regression_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
// Warmup took (5.1, 5.2, 5.3, 5.1) seconds, 21 seconds total
// Sampling took (4.1, 3.5, 3.8, 5.2) seconds, 17 seconds total
//
//                         Mean      MCSE    StdDev       MAD         5%        50%        95%  ESS_bulk  ESS_tail  ESS_bulk/s  R_hat
//
// lp__                1.78e+01  1.81e-01  5.98e+00  5.85e+00   7.24e+00   1.82e+01   2.72e+01      1132      2140        68.1   1.00
// accept_stat__       9.84e-01  3.59e-03  3.41e-02  8.25e-03   9.43e-01   9.93e-01   1.00e+00      69.3       574        4.17   1.04
// stepsize__          1.61e-02       nan  2.99e-03  3.91e-03   1.21e-02   1.62e-02   1.99e-02       nan       nan         nan    nan
// treedepth__         7.97e+00       nan  3.62e-01  0.00e+00   7.00e+00   8.00e+00   9.00e+00      21.5      2000        1.29   1.12
// n_leapfrog__        2.80e+02  3.48e+01  9.15e+01  0.00e+00   2.55e+02   2.55e+02   5.11e+02      16.3      2000       0.979   1.17
// divergent__         0.00e+00       nan  0.00e+00  0.00e+00   0.00e+00   0.00e+00   0.00e+00       nan       nan         nan    nan
// energy__            4.38e+00  2.42e-01  7.68e+00  7.58e+00  -7.85e+00   4.17e+00   1.77e+01      1030      2219        62.0   1.00
//
// alpha              -1.16e-04  4.61e-04  3.24e-02  3.20e-02  -5.17e-02  -4.98e-04   5.44e-02      5036      2861         303  1.000
// sigma               3.26e-01  4.03e-04  2.53e-02  2.56e-02   2.87e-01   3.26e-01   3.70e-01      4132      2991         249   1.00
// tau                 1.05e-01  1.28e-03  5.12e-02  4.41e-02   4.29e-02   9.44e-02   2.07e-01      1614      2161        97.1   1.00
// c                   2.30e+00  2.01e-02  1.04e+00  6.99e-01   1.24e+00   2.05e+00   4.18e+00      4307      2271         259   1.00
// beta[1]             4.94e-01  5.96e-04  3.76e-02  3.67e-02   4.32e-01   4.95e-01   5.56e-01      3985      3774         240   1.00
// beta[2]             6.86e-03  3.70e-04  2.54e-02  1.92e-02  -3.26e-02   3.38e-03   5.26e-02      4654      3852         280   1.00
// beta[3]             2.58e-01  5.75e-04  3.63e-02  3.64e-02   1.98e-01   2.59e-01   3.17e-01      4036      3582         243   1.00
// beta[4]             1.08e-02  4.11e-04  2.68e-02  2.07e-02  -2.86e-02   6.36e-03   5.99e-02      4104      3481         247   1.00
// beta[5]            -2.85e-01  5.63e-04  3.65e-02  3.62e-02  -3.46e-01  -2.85e-01  -2.25e-01      4200      3516         253   1.00
// beta[6]             2.14e-01  5.87e-04  3.60e-02  3.63e-02   1.55e-01   2.15e-01   2.74e-01      3827      3417         230   1.00
// beta[7]             2.18e-02  4.84e-04  2.84e-02  2.62e-02  -1.65e-02   1.72e-02   7.46e-02      3159      3570         190   1.00
// beta[8]             1.32e-01  6.15e-04  3.65e-02  3.60e-02   7.04e-02   1.33e-01   1.91e-01      3655      2458         220   1.00
// beta[9]            -4.33e-03  3.41e-04  2.52e-02  1.96e-02  -4.87e-02  -1.81e-03   3.64e-02      5353      3977         322   1.00
// beta[10]            2.12e-02  4.62e-04  2.92e-02  2.58e-02  -1.96e-02   1.65e-02   7.56e-02      3645      3664         219   1.00
// beta[11]            6.61e-02  7.11e-04  3.89e-02  4.02e-02   2.77e-03   6.57e-02   1.33e-01      2907      1759         175   1.00
// beta[12]           -1.21e-02  4.55e-04  2.89e-02  2.36e-02  -6.55e-02  -7.18e-03   2.94e-02      3933      3993         237   1.00
// beta[13]           -9.77e-03  3.81e-04  2.57e-02  2.05e-02  -5.71e-02  -6.00e-03   3.02e-02      4391      3835         264   1.00
// beta[14]           -4.28e-01  6.07e-04  3.77e-02  3.76e-02  -4.88e-01  -4.28e-01  -3.66e-01      3885      3729         234   1.00
// beta[15]           -2.09e-02  5.15e-04  3.12e-02  2.67e-02  -7.64e-02  -1.56e-02   2.09e-02      3363      3259         202   1.00
// beta[16]           -7.23e-03  3.73e-04  2.54e-02  2.06e-02  -5.27e-02  -4.11e-03   3.18e-02      4487      3455         270  1.000
// beta[17]           -5.35e-03  3.68e-04  2.53e-02  1.94e-02  -5.03e-02  -2.52e-03   3.49e-02      4526      4007         272   1.00
// beta[18]            8.02e-03  3.86e-04  2.60e-02  1.99e-02  -3.26e-02   4.35e-03   5.50e-02      4399      3416         265  1.000
// beta[19]           -5.06e-04  3.35e-04  2.40e-02  1.84e-02  -3.98e-02  -1.21e-04   3.94e-02      5101      4104         307   1.00
// beta[20]           -3.40e-01  6.05e-04  3.68e-02  3.71e-02  -4.01e-01  -3.40e-01  -2.80e-01      3746      3243         225   1.00
//
// Samples were drawn using hmc with nuts.
// diagnostics: 0 of 4000 divergent transitions; 0 of 4000 transitions hit max treedepth (10).
// diagnose: Treedepth satisfactory for all transitions.
// diagnose: No divergent transitions found.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete, no problems detected.
