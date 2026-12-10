// run with 4 chains and 2k iters.
// esoph$agegp <- ordered( # 6 levels
//    esoph$agegp,
//    levels=c("25-34", "35-44", "45-54", "55-64", "65-74", "75+"))
// esoph$alcgp <- ordered( # 4 levels
//    esoph$alcgp,
//    levels=c("0-39g/day", "40-79", "80-119", "120+"))
// X <- data.matrix(esoph[1:2])
// y <- as.numeric(ordered(
//    esoph$tobgp,
//    levels=c("0-9g/day", "10-19", "20-29", "30+")))
// esoph data
// beta[K] is:
// 1. agegp
// 2. alcgp
data {
  int<lower=1> N;                       // number of observations
  int<lower=1> K;                       // number of independent variables
  int<lower=2> cat;                     // number of categories
  matrix[N, K] X;                       // data matrix
  array[N] int<lower=1, upper=cat> y;   // dependent variable vector
}
parameters {
  ordered[cat - 1] cutpoints;           // the cat-1 cutpoints (intercepts)
  vector[K] beta;                       // coefficients for independent variables
}
model {
  // priors
  cutpoints ~ student_t(3, 0, 5);
  beta ~ student_t(3, 0, 2.5);

  // likelihood
  y ~ ordered_logistic_glm(X, beta, cutpoints);
}
// results (CmdStan 2.40.0, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.8):
// Inference for Stan model: _04_ordinal_regression_optimized_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
// Warmup took (0.41, 0.50, 0.41, 0.54) seconds, 1.9 seconds total
// Sampling took (0.41, 0.32, 0.31, 0.42) seconds, 1.5 seconds total
//
//                      Mean      MCSE    StdDev       MAD         5%        50%        95%  ESS_bulk  ESS_tail  ESS_bulk/s  R_hat
//
// lp__            -1.24e+02  4.20e-02      1.64      1.43  -1.27e+02  -1.23e+02  -1.22e+02      1541      2415        1061   1.00
// accept_stat__       0.936  1.32e-03  8.70e-02  3.87e-02      0.753      0.972       1.00      4545      4074        3128   1.00
// stepsize__          0.224       nan  1.49e-02  1.33e-02      0.201      0.226      0.243       nan       nan         nan    nan
// treedepth__          3.80  3.81e-02  5.94e-01  0.00e+00       3.00       4.00       4.00       201      3444         139   1.02
// n_leapfrog__         16.1  1.46e+00  6.47e+00  0.00e+00       7.00       15.0       31.0      74.2      37.1        51.1   1.05
// divergent__         0.000       nan  0.00e+00  0.00e+00      0.000      0.000      0.000       nan       nan         nan    nan
// energy__              126  6.29e-02  2.32e+00  2.17e+00        123        126        131      1383      2181         952   1.00
//
// cutpoints[1]    -1.46e+00  1.50e-02     0.642     0.640  -2.52e+00  -1.45e+00  -4.47e-01      1820      2125        1253   1.00
// cutpoints[2]    -2.49e-01  1.39e-02     0.625     0.612  -1.28e+00  -2.38e-01   7.76e-01      2006      2314        1381   1.00
// cutpoints[3]     8.40e-01  1.40e-02     0.627     0.627  -2.17e-01   8.47e-01   1.87e+00      1980      1983        1362   1.00
// beta[1]         -7.17e-02  2.19e-03     0.115     0.112  -2.56e-01  -7.39e-02   1.19e-01      2753      2186        1895   1.00
// beta[2]         -7.80e-02  3.75e-03     0.175     0.173  -3.75e-01  -7.64e-02   2.02e-01      2187      2800        1505   1.00
//
// Samples were drawn using hmc with nuts.
// diagnostics: 0 of 4000 divergent transitions; 0 of 4000 transitions hit max treedepth (10).
// diagnose: Treedepth satisfactory for all transitions.
// diagnose: No divergent transitions found.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete, no problems detected.
