// Posterior predictive check for the coin flip (Bernoulli) model.
// run with 4 chains and 2k iters.
data {
  int<lower=1> N;
  array[N] int<lower=0, upper=1> y;
}
parameters {
  real<lower=0, upper=1> p;
}
model {
  p ~ beta(1, 1);
  y ~ bernoulli(p);
}
// just create a generated quantities block:
generated quantities {
  array[N] int y_rep = bernoulli_rng(rep_vector(p, N));
}
// results (CmdStan 2.40.0, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.8):
// (table truncated to the key parameters: p, y_rep[1], y_rep[2], y_rep[3])
// Inference for Stan model: _01_predictive_checks_posterior_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
// Warmup took (0.023, 0.012, 0.023, 0.012) seconds, 0.070 seconds total
// Sampling took (1.2, 0.65, 1.0, 0.67) seconds, 3.5 seconds total
//
//                  Mean      MCSE    StdDev       MAD     5%    50%    95%  ESS_bulk  ESS_tail  ESS_bulk/s  R_hat
//
// lp__             -561  1.72e-02  7.07e-01  3.08e-01   -563   -561   -561      1726      2294         489   1.00
// accept_stat__   0.928  1.57e-03  1.02e-01  4.19e-02  0.721  0.972   1.00      4886      3586        1384   1.01
// stepsize__      0.989       nan  6.67e-02  7.62e-02  0.897   1.00   1.06       nan       nan         nan    nan
// treedepth__      1.39  8.04e-03  4.87e-01  0.00e+00   1.00   1.00   2.00      3744      3744        1061   1.00
// n_leapfrog__     2.57  2.17e-02  1.30e+00  0.00e+00   1.00   3.00   3.00      3470      3100         983   1.00
// divergent__     0.000       nan  0.00e+00  0.00e+00  0.000  0.000  0.000       nan       nan         nan    nan
// energy__          562  2.42e-02  9.88e-01  7.25e-01    561    561    564      1665      2327         472   1.00
//
// p               0.753  3.41e-04  1.36e-02  1.36e-02  0.731  0.753  0.775      1597      1801         452   1.00
// y_rep[1]        0.749  7.16e-03  4.34e-01  0.00e+00  0.000   1.00   1.00      3695      3695        1047   1.00
// y_rep[2]        0.742  7.24e-03  4.38e-01  0.00e+00  0.000   1.00   1.00      3702      3702        1049  1.000
// y_rep[3]        0.743  6.74e-03  4.37e-01  0.00e+00  0.000   1.00   1.00      4210      4210        1193  1.000
//
// Samples were drawn using hmc with nuts.
// diagnostics: 0 of 4000 divergent transitions; 0 of 4000 transitions hit max treedepth (10).
// diagnose: Treedepth satisfactory for all transitions.
// diagnose: No divergent transitions found.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete, no problems detected.
