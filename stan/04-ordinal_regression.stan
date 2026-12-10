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
  y ~ ordered_logistic(X * beta, cutpoints);
}
// results (CmdStan 2.40.0, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.8):
// Inference for Stan model: _04_ordinal_regression_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
// Warmup took (0.65, 0.57, 0.54, 0.58) seconds, 2.3 seconds total
// Sampling took (0.61, 0.54, 0.47, 0.49) seconds, 2.1 seconds total
//
//                      Mean      MCSE    StdDev       MAD         5%        50%        95%  ESS_bulk  ESS_tail  ESS_bulk/s  R_hat
//
// lp__            -1.24e+02  3.72e-02      1.58      1.39  -1.27e+02  -1.23e+02  -1.22e+02      1827      2601         865   1.00
// accept_stat__       0.933  3.86e-03  9.30e-02  4.01e-02      0.726      0.972       1.00      3034      3619        1436   1.01
// stepsize__          0.224       nan  1.36e-02  1.35e-02      0.204      0.227      0.240       nan       nan         nan    nan
// treedepth__          3.80       nan  5.64e-01  0.00e+00       3.00       4.00       4.00      2594      3418        1228   1.01
// n_leapfrog__         16.0  1.04e+00  6.22e+00  0.00e+00       7.00       15.0       31.0       149      85.7        70.4   1.03
// divergent__         0.000       nan  0.00e+00  0.00e+00      0.000      0.000      0.000       nan       nan         nan    nan
// energy__              126  5.67e-02  2.20e+00  2.13e+00        123        126        130      1503      2460         712   1.00
//
// cutpoints[1]    -1.47e+00  1.42e-02     0.634     0.629  -2.55e+00  -1.46e+00  -4.43e-01      2004      2331         949   1.00
// cutpoints[2]    -2.67e-01  1.34e-02     0.621     0.603  -1.29e+00  -2.70e-01   7.67e-01      2167      2372        1026   1.00
// cutpoints[3]     8.24e-01  1.34e-02     0.631     0.627  -2.28e-01   8.21e-01   1.85e+00      2266      2705        1073   1.00
// beta[1]         -7.62e-02  2.39e-03     0.117     0.119  -2.65e-01  -7.51e-02   1.20e-01      2409      2306        1141   1.00
// beta[2]         -7.85e-02  3.14e-03     0.170     0.167  -3.56e-01  -7.81e-02   2.02e-01      2941      2692        1393   1.00
//
// Samples were drawn using hmc with nuts.
// diagnostics: 0 of 4000 divergent transitions; 0 of 4000 transitions hit max treedepth (10).
// diagnose: Treedepth satisfactory for all transitions.
// diagnose: No divergent transitions found.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete, no problems detected.
