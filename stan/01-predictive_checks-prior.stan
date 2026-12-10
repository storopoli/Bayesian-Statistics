// Prior predictive check for the coin flip (Bernoulli) model.
// There is no parameters or model block: everything is drawn in
// generated quantities from the prior p ~ Beta(1, 1).
// So, run the model with the fixed parameter sampler:
// CmdStan: sample algorithm=fixed_param
// cmdstanr: model$sample(fixed_param = TRUE)
// y is only used for its length N; it has the same type as in
// 01-predictive_checks-posterior.stan so both models share the same data file.
data {
  int<lower=1> N;
  array[N] int<lower=0, upper=1> y;
}
generated quantities {
  real<lower=0, upper=1> p = beta_rng(1, 1);
  array[N] int y_rep = bernoulli_rng(rep_vector(p, N));
}
// results (CmdStan 2.40.0, algorithm=fixed_param, 4 chains, 1000 draws):
// (table truncated to the key parameters: p, y_rep[1], y_rep[2], y_rep[3])
// Inference for Stan model: _01_predictive_checks_prior_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
// Warmup took (0.00, 0.00, 0.00, 0.00) seconds, 0.00 seconds total
// Sampling took (0.50, 0.75, 0.43, 0.75) seconds, 2.4 seconds total
//
//                  Mean      MCSE  StdDev    MAD        5%    50%    95%  ESS_bulk  ESS_tail  ESS_bulk/s  R_hat
//
// lp__            0.000       nan   0.000  0.000  0.00e+00  0.000  0.000       nan       nan         nan    nan
// accept_stat__   0.000       nan   0.000  0.000     0.000  0.000  0.000       nan       nan         nan    nan
//
// p               0.500  4.69e-03   0.293  0.382  4.78e-02  0.498  0.955      3836      3683        1576  1.000
// y_rep[1]        0.496  8.23e-03   0.500  0.000  0.00e+00  0.000   1.00      3716      3716        1527  0.999
// y_rep[2]        0.506  8.31e-03   0.500  0.000  0.00e+00   1.00   1.00      3679      3679        1512  1.000
// y_rep[3]        0.511       nan   0.500  0.000  0.00e+00   1.00   1.00      3960      3960        1628  1.000
//
// Samples were drawn using fixed_param with .
