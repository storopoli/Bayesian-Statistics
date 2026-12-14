// run with 4 chains and 2k iters.
// esoph data, grouped: one row per age x alcohol x tobacco group (88 cells),
// y = ncases (cancer cases) out of n = ncases + ncontrols people in the cell.
// No cell has n = 0, so none is dropped.
// X is the integer level codes of the ordered alcohol and tobacco factors
// (as in 04-ordinal_regression), scaled to mean 0 and std 1 (as in the other
// regressions):
// esoph$alcgp <- ordered( # 4 levels
//    esoph$alcgp,
//    levels=c("0-39g/day", "40-79", "80-119", "120+"))
// esoph$tobgp <- ordered( # 4 levels
//    esoph$tobgp,
//    levels=c("0-9g/day", "10-19", "20-29", "30+"))
// X <- scale(data.matrix(esoph[2:3]))
// beta[K] is:
// 1. alcgp
// 2. tobgp
// NOTE: the beta-binomial needs grouped data (n_i > 1 trials per row): with
// n = 1 it is exactly Bernoulli(p) for every phi, so phi cannot be learned.
// Age is left out of X on purpose: cells with the same alcohol and tobacco
// group differ in age, the strongest risk factor, so the counts vary more than
// a binomial allows (Pearson X^2 / df = 2.2 for the plain binomial fit). That
// unexplained variation is the overdispersion that phi absorbs. Adding agegp
// as a third predictor removes it (X^2 / df = 1.1), and then the data only
// rule out small values of phi.
data {
  int<lower=1> N;                     // number of observations (cells)
  int<lower=1> K;                     // number of independent variables
  matrix[N, K] X;                     // data matrix
  array[N] int<lower=1> n;            // number of trials (people) per cell
  array[N] int<lower=0> y;            // number of successes (cases) per cell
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
    n,                 // n in beta binomial (trials per cell)
    p * phi,           // alpha in beta binomial
    (1 - p) * phi);    // beta in beta binomial
}
// results (CmdStan 2.40.0, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.8, random seed=123):
// Inference for Stan model: _07_robust_beta_binomial_regression_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
//                      Mean      MCSE    StdDev       MAD         5%        50%        95%  ESS_bulk  ESS_tail  R_hat
//
// lp__            -4.01e+02  3.19e-02      1.48      1.22  -4.04e+02  -4.01e+02  -3.99e+02      2095      2792   1.00
// accept_stat__       0.910  1.37e-03  1.02e-01  7.33e-02      0.693      0.946       1.00      5759      4256   1.00
// stepsize__          0.702       nan  1.23e-02  7.42e-03      0.689      0.698      0.722       nan       nan    nan
// treedepth__          2.43       nan  5.24e-01  0.00e+00       2.00       2.00       3.00      3831      3887   1.00
// n_leapfrog__         5.47  3.33e-02  2.00e+00  0.00e+00       3.00       7.00       7.00      3650      3646  1.000
// divergent__         0.000       nan  0.00e+00  0.00e+00      0.000      0.000      0.000       nan       nan    nan
// energy__              403  4.84e-02  2.03e+00  1.88e+00        400        403        407      1784      2809   1.00
//
// alpha           -8.04e-01  2.38e-03     0.147     0.146  -1.04e+00  -8.05e-01  -5.60e-01      3873      3096  1.000
// beta[1]          9.86e-01  2.59e-03     0.163     0.157   7.27e-01   9.81e-01   1.26e+00      3971      2892   1.00
// beta[2]          2.27e-01  2.47e-03     0.150     0.151  -1.92e-02   2.29e-01   4.70e-01      3730      2960  1.000
// phi              4.26e+00  2.00e-02      1.20      1.14   2.59e+00   4.09e+00   6.51e+00      3493      3089   1.00
//
// Samples were drawn using hmc with nuts.
// diagnostics: 0 of 4000 divergent transitions; 0 of 4000 transitions hit max treedepth (10).
// diagnose: Treedepth satisfactory for all transitions.
// diagnose: No divergent transitions found.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete, no problems detected.
