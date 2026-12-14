// run with 4 chains and 2k iters.
// esoph data, grouped: one row per age x alcohol x tobacco group (88 cells),
// y = ncases (cancer cases) out of n = ncases + ncontrols people in the cell.
// No cell has n = 0, so none is dropped.
// X is the integer level codes of the ordered factors (as in 04-ordinal_regression),
// scaled to mean 0 and std 1 (as in the other regressions):
// esoph$agegp <- ordered( # 6 levels
//    esoph$agegp,
//    levels=c("25-34", "35-44", "45-54", "55-64", "65-74", "75+"))
// esoph$alcgp <- ordered( # 4 levels
//    esoph$alcgp,
//    levels=c("0-39g/day", "40-79", "80-119", "120+"))
// esoph$tobgp <- ordered( # 4 levels
//    esoph$tobgp,
//    levels=c("0-9g/day", "10-19", "20-29", "30+"))
// X <- scale(data.matrix(esoph[1:3]))
// beta[K] is:
// 1. agegp
// 2. alcgp
// 3. tobgp
// NOTE: the beta-binomial needs grouped data (n_i > 1 trials per row): with
// n = 1 it is exactly Bernoulli(p) for every phi, so phi cannot be learned.
// Here phi is learned, but read it with care: once age, alcohol and tobacco are
// in the model these cells show almost no overdispersion (a plain binomial fits
// as well, Pearson X^2 / df = 1.1), so the data only rule out small phi and the
// exponential(1) prior keeps it from growing (with phi ~ exponential(0.1) the
// posterior mean goes from 7 to 23).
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
//                      Mean      MCSE    StdDev       MAD     5%        50%        95%  ESS_bulk  ESS_tail  R_hat
//
// lp__            -3.77e+02  3.49e-02      1.63      1.43   -380  -3.76e+02  -3.75e+02      2172      2708   1.00
// accept_stat__       0.907  4.76e-03  1.08e-01  7.49e-02  0.681      0.945       1.00      5320      4072   1.01
// stepsize__          0.664       nan  5.94e-02  6.74e-02  0.577      0.670      0.737       nan       nan    nan
// treedepth__          2.60       nan  4.98e-01  0.00e+00   2.00       3.00       3.00       245       261   1.02
// n_leapfrog__         6.00  1.48e-01  1.78e+00  0.00e+00   3.00       7.00       7.00       293       221   1.02
// divergent__         0.000       nan  0.00e+00  0.00e+00  0.000      0.000      0.000       nan       nan    nan
// energy__              379  5.37e-02  2.29e+00  2.18e+00    376        379        383      1825      2579   1.00
//
// alpha           -9.25e-01  2.31e-03     0.150     0.150  -1.17  -9.22e-01  -6.77e-01      4301      2791   1.00
// beta[1]          1.19e+00  2.75e-03     0.175     0.174  0.911   1.19e+00   1.48e+00      4097      3262   1.00
// beta[2]          1.14e+00  2.53e-03     0.159     0.154  0.877   1.15e+00   1.41e+00      4000      3238   1.00
// beta[3]          3.94e-01  2.21e-03     0.151     0.153  0.147   3.93e-01   6.44e-01      4668      3193   1.00
// phi              7.31e+00  3.07e-02      2.02      1.98   4.40   7.06e+00   1.10e+01      4465      3191   1.00
//
// Samples were drawn using hmc with nuts.
// diagnostics: 0 of 4000 divergent transitions; 0 of 4000 transitions hit max treedepth (10).
// diagnose: Treedepth satisfactory for all transitions.
// diagnose: No divergent transitions found.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete, no problems detected.
