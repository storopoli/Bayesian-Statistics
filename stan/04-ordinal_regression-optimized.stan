// run with 4 chains and 2k iters.
// esoph data: datasets/esoph.csv is an aggregated table, not one row per person.
// Each of its 88 rows is one cell (age group x alcohol group x tobacco group)
// with the number of people in it, split into cases (ncases) and controls
// (ncontrols). The model needs one observation per person, so every row is
// repeated by its cell count: 88 cells become N = 975 people (200 cases + 775
// controls). Every cell has at least one person, so no row is lost.
// This is a case-control sample, in which cases are over-represented, so the
// fitted association describes the people in the study, not the population.
// esoph <- esoph[rep(seq_len(nrow(esoph)), esoph$ncases + esoph$ncontrols), ]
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
// beta[K] is:
// 1. agegp
// 2. alcgp
// agegp and alcgp enter as integer level codes (1..6 and 1..4), which assumes
// that every step from one level to the next has the same effect: the
// equal-spacing assumption that the ordinal likelihood avoids for the outcome y.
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
// results (CmdStan 2.40.0, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.8, random seed=123):
// Inference for Stan model: _04_ordinal_regression_optimized_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
//                      Mean      MCSE    StdDev       MAD         5%        50%       95%  ESS_bulk  ESS_tail  ESS_bulk/s  R_hat
//
// lp__            -1.11e+03  3.76e-02  1.59e+00  1.46e+00  -1.12e+03  -1.11e+03 -1.11e+03      1840      2433         246   1.00
// accept_stat__       0.933  1.44e-03  9.26e-02  3.88e-02      0.740      0.973      1.00      3784      4028         506   1.01
// stepsize__          0.225       nan  1.56e-02  1.40e-02      0.201      0.228     0.244       nan       nan         nan    nan
// treedepth__          3.80  9.96e-03  5.50e-01  0.00e+00       3.00       4.00      4.00      1530      3474         205   1.01
// n_leapfrog__         15.8       nan  5.95e+00  0.00e+00       7.00       15.0      31.0       nan       nan         nan    nan
// divergent__         0.000       nan  0.00e+00  0.00e+00      0.000      0.000     0.000       nan       nan         nan    nan
// energy__             1117  5.77e-02  2.28e+00  2.09e+00       1114       1117      1122      1576      2371         211   1.00
//
// cutpoints[1]     6.44e-01  4.54e-03  2.02e-01  2.00e-01   3.10e-01   6.43e-01  9.82e-01      1994      2111         267   1.00
// cutpoints[2]     1.79e+00  4.70e-03  2.11e-01  2.06e-01   1.44e+00   1.79e+00  2.14e+00      2025      2060         271   1.00
// cutpoints[3]     2.93e+00  4.82e-03  2.29e-01  2.28e-01   2.56e+00   2.92e+00  3.32e+00      2274      2323         304   1.00
// beta[1]         -5.26e-02  9.54e-04  4.67e-02  4.52e-02  -1.30e-01  -5.25e-02  2.55e-02      2427      2273         325   1.00
// beta[2]          3.55e-01  1.23e-03  6.66e-02  6.65e-02   2.49e-01   3.54e-01  4.64e-01      2956      2173         395   1.00
//
// Samples were drawn using hmc with nuts.
// diagnostics: 0 of 4000 divergent transitions; 0 of 4000 transitions hit max treedepth (10).
// diagnose: Treedepth satisfactory for all transitions.
// diagnose: No divergent transitions found.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete, no problems detected.
