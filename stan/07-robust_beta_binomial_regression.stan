// run with 4 chains and 2k iters.
// X data should be scaled to mean 0 and std 1:
// wells[2:5] <- as.data.frame(scale(wells[2:5]))
// wells data
// beta[K] is:
// 1. arsenic
// 2. dist
// 3. assoc
// 4. educ
// NOTE: the outcome here is binary (switch, n = 1 trial per observation).
// With n = 1, BetaBinomial(1, p * phi, (1 - p) * phi) is exactly Bernoulli(p)
// for every phi, so phi is NOT identified by the data: its posterior is
// expected to equal its Exponential(1) prior (and alpha/beta equal the
// logistic regression ones). The overdispersion parameter only becomes
// informative with grouped binomial data (n_i > 1 trials per observation).
data {
  int<lower=1> N;                     // number of observations
  int<lower=1> K;                     // number of independent variables
  matrix[N, K] X;                     // data matrix
  array[N] int<lower=0, upper=1> y;   // dependent variable vector
}
parameters {
  real alpha;                         // intercept
  vector[K] beta;                     // coefficients for independent variables
  real<lower=0> phi;                  // precision (reciprocal overdispersion) of the beta mixing distribution
}
model {
  // priors
  alpha ~ student_t(3, 0, 2.5);
  beta ~ student_t(3, 0, 2.5);
  phi ~ exponential(1);

  // likelihood
  // mean/precision parameterization: Beta(p * phi, (1 - p) * phi)
  vector[N] p = inv_logit(alpha + X * beta);
  y ~ beta_binomial(
    1,                 // n in beta binomial (1 trial per row)
    p * phi,           // alpha in beta binomial
    (1 - p) * phi);    // beta in beta binomial
  // with grouped data (n_i trials, y_i successes) use beta_binomial(n, p * phi, (1 - p) * phi)
}
// results (CmdStan 2.40.0, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.8):
// Inference for Stan model: _07_robust_beta_binomial_regression_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
// Warmup took (48, 47, 50, 51) seconds, 3.3 minutes total
// Sampling took (42, 40, 41, 42) seconds, 2.7 minutes total
//
//                      Mean      MCSE    StdDev       MAD         5%        50%        95%  ESS_bulk  ESS_tail  ESS_bulk/s  R_hat
//
// lp__            -1.96e+03  4.12e-02  1.74e+00  1.60e+00  -1.96e+03  -1.96e+03  -1.96e+03      1832      2323        11.1   1.00
// accept_stat__       0.903  2.30e-03  1.28e-01  7.17e-02      0.675      0.945       1.00      4578      3718        27.8   1.01
// stepsize__          0.608       nan  4.72e-02  5.35e-02      0.547      0.605      0.677       nan       nan         nan    nan
// treedepth__          2.77  1.14e-02  4.22e-01  0.00e+00       2.00       3.00       3.00      2919      3050        17.8   1.01
// n_leapfrog__         6.48  6.20e-02  1.35e+00  0.00e+00       3.00       7.00       7.00       833       876        5.06   1.01
// divergent__         0.000       nan  0.00e+00  0.00e+00      0.000      0.000      0.000       nan       nan         nan    nan
// energy__             1961  6.34e-02  2.44e+00  2.30e+00       1958       1961       1966      1504      2312        9.15   1.00
//
// alpha            3.37e-01  4.99e-04  3.78e-02  3.77e-02   2.76e-01   3.38e-01   4.00e-01      5792      2912        35.2   1.00
// beta[1]          5.19e-01  6.41e-04  4.67e-02  4.84e-02   4.43e-01   5.18e-01   5.98e-01      5345      3121        32.5   1.00
// beta[2]         -3.46e-01  5.42e-04  4.01e-02  4.07e-02  -4.13e-01  -3.46e-01  -2.82e-01      5512      3385        33.5   1.00
// beta[3]         -6.11e-02  5.07e-04  3.78e-02  3.83e-02  -1.23e-01  -6.17e-02   2.80e-03      5704      3013        34.7   1.00
// beta[4]          1.72e-01  5.17e-04  4.01e-02  4.15e-02   1.05e-01   1.72e-01   2.37e-01      6121      2873        37.2   1.00
// phi              1.02e+00  1.41e-02  1.02e+00  7.23e-01   5.31e-02   6.99e-01   2.99e+00      3834      1939        23.3  1.000
//
// Samples were drawn using hmc with nuts.
// diagnostics: 0 of 4000 divergent transitions; 0 of 4000 transitions hit max treedepth (10).
// diagnose: Treedepth satisfactory for all transitions.
// diagnose: No divergent transitions found.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete, no problems detected.
