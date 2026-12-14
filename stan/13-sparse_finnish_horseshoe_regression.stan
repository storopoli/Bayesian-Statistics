// run with 4 chains, 2k iters and adapt delta=0.99.
// all data should be scaled to mean 0 and std 1:
// sparse_regression data
// Regularized ("Finnish") horseshoe (Piironen & Vehtari, 2017):
//   beta_i = z_i * tau * lambda_tilde_i,  z_i ~ Normal(0, 1)
//   lambda_tilde_i^2 = c^2 lambda_i^2 / (c^2 + tau^2 lambda_i^2)
//   lambda_i ~ Cauchy+(0, 1)                 (nu_local = 1, as in the slides)
//   tau ~ Student-t+(1, 0, tau_0 * sigma)    (nu_global = 1, i.e. Cauchy+)
//   c^2 ~ Inv-Gamma(slab_df / 2, slab_df * slab_scale^2 / 2)  (slab_df = 4, slab_scale = 2)
// The global scale follows Piironen & Vehtari's eq. 3.12:
//   tau_0 = p_0 / (K - p_0) / sqrt(N)   (times sigma, in the prior of tau)
// where p_0 is the prior guess of the number of relevant (non-zero) coefficients.
// Here p_0 = 5: a guess, made before looking at the data, that about a quarter
// of the K = 20 predictors matter. A rough guess is enough, because the prior
// of tau is heavy-tailed: p_0 = 3 and p_0 = 8 give practically the same
// posterior on this data. For comparison, tau ~ Cauchy+(0, 1) of the plain
// horseshoe (11-sparse_horseshoe_regression.stan) corresponds to p_0 = 19 of
// 20 (with sigma around 0.33), i.e. to no sparsity information at all.
data {
  int<lower=1> N;   // number of observations
  int<lower=1> K;   // number of independent variables
  matrix[N, K] X;   // data matrix
  vector[N] y;      // dependent variable vector
}
transformed data {
  real p_0 = 5;                           // prior guess of non-zero coefficients
  real tau_0 = p_0 / (K - p_0) / sqrt(N); // global scale (0.033 here)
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
  tau ~ student_t(1, 0, tau_0 * sigma);  // nu_global = 1
  c_aux ~ inv_gamma(0.5 * 4 , 0.5 * 4 ); // slab_df = 4

  // likelihood
  y ~ normal(alpha + X * beta, sigma);
}
// results (CmdStan 2.40.0, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.99, random seed=123):
// (table truncated to the key parameters: alpha, sigma, tau, c, beta)
// Inference for Stan model: _13_sparse_finnish_horseshoe_regression_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
//                         Mean      MCSE    StdDev       MAD         5%        50%        95%  ESS_bulk  ESS_tail  ESS_bulk/s  R_hat
//
// lp__                1.64e+01  1.63e-01  5.71e+00  5.67e+00   6.44e+00   1.67e+01   2.51e+01      1246      2247         118   1.00
// accept_stat__       9.88e-01  4.08e-03  2.51e-02  5.78e-03   9.56e-01   9.95e-01   1.00e+00      29.7       235        2.80   1.09
// stepsize__          1.34e-02       nan  4.03e-03  3.55e-03   7.22e-03   1.40e-02   1.85e-02       nan       nan         nan    nan
// treedepth__         8.23e+00  3.20e-01  4.78e-01  0.00e+00   8.00e+00   8.00e+00   9.00e+00      4.89      2000       0.461   2.79
// n_leapfrog__        3.29e+02  7.99e+01  1.25e+02  0.00e+00   2.55e+02   2.55e+02   5.11e+02      5.33      2000       0.503   2.33
// divergent__         7.50e-04       nan  2.74e-02  0.00e+00   0.00e+00   0.00e+00   0.00e+00       nan       nan         nan    nan
// energy__            5.55e+00  2.21e-01  7.30e+00  7.23e+00  -5.99e+00   5.22e+00   1.83e+01      1105      1914         104   1.00
//
// alpha               3.30e-04  4.02e-04  3.21e-02  3.31e-02  -5.19e-02   3.09e-04   5.38e-02      6416      2916         606  1.000
// sigma               3.29e-01  3.85e-04  2.60e-02  2.64e-02   2.89e-01   3.28e-01   3.74e-01      4807      2728         454   1.00
// tau                 6.98e-02  8.12e-04  3.37e-02  2.87e-02   2.75e-02   6.34e-02   1.36e-01      1582      2516         149   1.00
// c                   2.42e+00  2.77e-02  1.32e+00  7.70e-01   1.26e+00   2.10e+00   4.48e+00      4850      2208         458   1.00
// beta[1]             4.95e-01  6.04e-04  3.69e-02  3.65e-02   4.34e-01   4.95e-01   5.56e-01      3783      3555         357   1.00
// beta[2]             6.06e-03  3.32e-04  2.36e-02  1.73e-02  -2.93e-02   2.42e-03   4.83e-02      4743      3702         448  0.999
// beta[3]             2.59e-01  6.09e-04  3.71e-02  3.71e-02   1.98e-01   2.59e-01   3.20e-01      3765      3197         355  1.000
// beta[4]             1.03e-02  3.50e-04  2.56e-02  1.84e-02  -2.54e-02   5.46e-03   5.86e-02      4901      3910         463  1.000
// beta[5]            -2.85e-01  5.38e-04  3.52e-02  3.46e-02  -3.45e-01  -2.86e-01  -2.28e-01      4290      3666         405  0.999
// beta[6]             2.12e-01  5.97e-04  3.60e-02  3.65e-02   1.52e-01   2.12e-01   2.70e-01      3747      2463         354   1.00
// beta[7]             1.81e-02  4.28e-04  2.79e-02  2.24e-02  -1.92e-02   1.18e-02   7.14e-02      3557      3186         336   1.00
// beta[8]             1.31e-01  5.96e-04  3.56e-02  3.48e-02   7.17e-02   1.32e-01   1.88e-01      3663      2602         346  1.000
// beta[9]            -3.34e-03  3.43e-04  2.35e-02  1.62e-02  -4.45e-02  -9.05e-04   3.36e-02      4753      3605         449   1.00
// beta[10]            1.71e-02  4.70e-04  2.76e-02  2.17e-02  -1.96e-02   1.15e-02   6.91e-02      3196      3588         302   1.00
// beta[11]            6.04e-02  8.02e-04  3.97e-02  4.24e-02  -8.92e-04   5.99e-02   1.26e-01      2357      2278         222   1.00
// beta[12]           -1.04e-02  4.07e-04  2.66e-02  1.87e-02  -6.09e-02  -5.04e-03   2.86e-02      4083      3492         385  1.000
// beta[13]           -9.08e-03  3.31e-04  2.40e-02  1.76e-02  -5.34e-02  -4.61e-03   2.54e-02      5012      4080         473  0.999
// beta[14]           -4.25e-01  5.73e-04  3.66e-02  3.72e-02  -4.85e-01  -4.25e-01  -3.66e-01      4098      3716         387   1.00
// beta[15]           -1.69e-02  4.14e-04  2.86e-02  2.27e-02  -7.12e-02  -9.97e-03   2.09e-02      4216      3331         398  1.000
// beta[16]           -6.30e-03  3.47e-04  2.35e-02  1.66e-02  -4.90e-02  -3.03e-03   2.97e-02      4724      3824         446   1.00
// beta[17]           -4.08e-03  3.41e-04  2.41e-02  1.70e-02  -4.69e-02  -1.68e-03   3.35e-02      5066      3489         478  1.000
// beta[18]            7.14e-03  3.43e-04  2.45e-02  1.77e-02  -3.04e-02   3.12e-03   5.28e-02      4913      3735         464   1.00
// beta[19]           -8.83e-04  3.15e-04  2.31e-02  1.66e-02  -4.11e-02  -4.00e-04   3.83e-02      5868      3873         554   1.00
// beta[20]           -3.39e-01  5.65e-04  3.61e-02  3.69e-02  -3.98e-01  -3.39e-01  -2.79e-01      4092      3146         386   1.00
//
// Samples were drawn using hmc with nuts.
// diagnostics: 3 of 4000 divergent transitions; 3 of 4000 transitions hit max treedepth (10).
// diagnose: 3 of 4000 (0.07%) transitions hit the maximum treedepth limit of 10, or 2^10 leapfrog steps.
// diagnose: Trajectories that are prematurely terminated due to this limit will result in slow exploration.
// diagnose: For optimal performance, increase this limit.
// diagnose: 3 of 4000 (0.07%) transitions ended with a divergence.
// diagnose: These divergent transitions indicate that HMC is not fully able to explore the posterior distribution.
// diagnose: Try increasing adapt delta closer to 1.
// diagnose: If this doesn't remove all divergences, try to reparameterize the model.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete.
// other seeds (1, 2, 3, 4), same settings: 0, 2, 3 and 0 divergent transitions;
// 0, 0, 0 and 0 transitions hit max treedepth.
