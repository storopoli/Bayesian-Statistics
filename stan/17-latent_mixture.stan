// run with 4 chains and 2k iters.
// y should be scaled to mean 0 and std 1:
// faithful$y <- as.numeric(scale(faithful$waiting))
// faithful data: the waiting time in minutes until the next eruption of the
// Old Faithful geyser, for 272 eruptions.
// Mixture of two Normal components. Every waiting time is either a "short" or
// a "long" one, but nobody recorded which: the component z[n] of observation n
// is a latent discrete variable,
//   z[n] ~ categorical([w, 1 - w])
//   y[n] ~ normal(mu[z[n]], sigma[z[n]])
// Stan has no discrete parameters (NUTS needs the gradient of the log
// posterior), so z[n] is marginalized: summed out of the likelihood,
//   p(y[n] | w, mu, sigma) = w * normal(y[n] | mu[1], sigma[1])
//                          + (1 - w) * normal(y[n] | mu[2], sigma[2])
// On the log scale the sum becomes a log_sum_exp, as in the zero-inflated
// models (10-robust_zero_inflated_regression-*.stan), which are mixtures too.
// log_mix(w, lp1, lp2) is a shorthand for the same sum (see
// 18-latent_missing_data.stan).
// mu is ordered: without it the two components could swap their labels from
// one chain or iteration to another (label switching), since the likelihood
// is the same with (w, mu[1], sigma[1]) and (1 - w, mu[2], sigma[2]) exchanged.
data {
  int<lower=1> N;                 // number of observations
  vector[N] y;                    // observed variable vector
}
parameters {
  ordered[2] mu;                  // component means, mu[1] < mu[2]
  vector<lower=0>[2] sigma;       // component standard deviations
  real<lower=0, upper=1> w;       // mixing proportion: P(z[n] = 1), a short wait
}
model {
  // priors
  mu ~ student_t(3, 0, 2.5);
  sigma ~ exponential(1);
  w ~ beta(2, 2);

  // likelihood, with z[n] summed out
  for (n in 1:N) {
    target += log_sum_exp(log(w) + normal_lpdf(y[n] | mu[1], sigma[1]),
                          log1m(w) + normal_lpdf(y[n] | mu[2], sigma[2]));
  }
}
generated quantities {
  // z[n] is not lost: by Bayes' rule, each term of the sum divided by the sum is
  // P(z[n] = 1 | y[n], w, mu, sigma), and its posterior mean is P(z[n] = 1 | y)
  vector[N] p_short;
  for (n in 1:N) {
    real lp_short = log(w) + normal_lpdf(y[n] | mu[1], sigma[1]);
    real lp_long = log1m(w) + normal_lpdf(y[n] | mu[2], sigma[2]);
    p_short[n] = exp(lp_short - log_sum_exp(lp_short, lp_long));
  }
}
// results (CmdStan 2.40.0, seed 123, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.8):
// Inference for Stan model: _17_latent_mixture_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
//                      Mean      MCSE    StdDev       MAD         5%        50%        95%  ESS_bulk  ESS_tail  R_hat
//
// lp__            -3.32e+02  3.94e-02  1.62e+00  1.44e+00  -3.35e+02  -3.31e+02  -3.30e+02      1727      2418   1.00
// accept_stat__       0.918  4.10e-03  1.05e-01  5.66e-02      0.698      0.958       1.00      4678      3853   1.01
// stepsize__          0.425       nan  2.84e-02  4.03e-02      0.394      0.424      0.458       nan       nan    nan
// treedepth__          2.95  1.11e-02  5.32e-01  0.00e+00       2.00       3.00       4.00      2607       356   1.01
// n_leapfrog__         8.96  4.61e-01  4.02e+00  0.00e+00       3.00       7.00       15.0       432       235   1.02
// divergent__         0.000       nan  0.00e+00  0.00e+00      0.000      0.000      0.000       nan       nan    nan
// energy__              334  5.97e-02  2.30e+00  2.12e+00        331        334        339      1482      2193   1.00
//
// mu[1]           -1.19e+00  1.16e-03  5.34e-02  5.25e-02  -1.28e+00  -1.20e+00  -1.10e+00      2138      1941   1.00
// mu[2]            6.75e-01  5.92e-04  3.81e-02  3.72e-02   6.12e-01   6.77e-01   7.37e-01      4160      3248   1.00
// sigma[1]         4.41e-01  7.91e-04  4.31e-02  4.16e-02   3.78e-01   4.38e-01   5.17e-01      3046      2896   1.00
// sigma[2]         4.37e-01  5.49e-04  3.11e-02  2.99e-02   3.91e-01   4.34e-01   4.92e-01      3377      2519   1.00
// w                3.63e-01  5.68e-04  3.08e-02  2.99e-02   3.14e-01   3.63e-01   4.16e-01      2987      2632  1.000
// p_short[1]       4.11e-04  1.79e-05  8.48e-04  1.74e-04   5.26e-06   1.35e-04   1.69e-03      2562      2400   1.00
// p_short[2]       1.00e+00  1.07e-05  5.19e-04  1.19e-04   9.99e-01   1.00e+00   1.00e+00      3329      2545   1.00
// p_short[3]       8.15e-03  2.09e-04  9.78e-03  5.07e-03   5.42e-04   4.96e-03   2.63e-02      2446      2243   1.00
// p_short[4]       9.54e-01  8.83e-04  4.26e-02  2.48e-02   8.77e-01   9.66e-01   9.92e-01      2797      2438   1.00
// (p_short[5] to p_short[272] are left out. The waiting times of the first
// four observations are 79, 54, 74 and 62 minutes.)
//
// Samples were drawn using hmc with nuts.
// diagnostics: 0 of 4000 divergent transitions; 0 of 4000 transitions hit max treedepth (10).
// diagnose: Treedepth satisfactory for all transitions.
// diagnose: No divergent transitions found.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete, no problems detected.
