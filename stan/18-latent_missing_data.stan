// run with 4 chains and 2k iters.
// oxen data: simulated as in McElreath (2018), "Algebra and the Missing Oxen",
// https://elevanth.org/blog/2018/01/29/algebra-and-missingness/
// 51 children; a child with an ox to stable (s = 1) drinks tea when the ox is
// stabled, and a child without one (s = 0) sometimes drinks tea anyway:
//   s[n] ~ bernoulli(0.75)
//   tea[n] ~ bernoulli(s[n] == 1 ? 1 : 0.5)
// Nobody saw whether 21 of the children, chosen completely at random, have an
// ox: their s is coded as -1 (Stan has no missing values).
// A missing s[n] is a latent discrete variable. Stan has no discrete
// parameters (NUTS needs the gradient of the log posterior), so it is
// marginalized: summed out of the likelihood,
//   P(tea[n]) = sigma * P(tea[n] | ox) + (1 - sigma) * P(tea[n] | no ox)
// log_mix(sigma, lp1, lp2) is log_sum_exp(log(sigma) + lp1, log1m(sigma) + lp2),
// the sum written out in 17-latent_mixture.stan.
// The parameters have the names of the blog post: mind that sigma is a
// probability here, not a standard deviation.
data {
  int<lower=1> N;                       // number of children
  array[N] int<lower=0, upper=1> tea;   // 1 if the child drank tea
  array[N] int<lower=-1, upper=1> s;    // 1 if the child has an ox, 0 if not, -1 if not seen
}
parameters {
  real<lower=0, upper=1> p_drink;       // P(tea | ox)
  real<lower=0, upper=1> p_cheat;       // P(tea | no ox)
  real<lower=0, upper=1> sigma;         // P(ox)
}
model {
  // priors
  p_drink ~ beta(2, 2);
  p_cheat ~ beta(2, 2);
  sigma ~ beta(2, 2);

  // likelihood
  for (n in 1:N) {
    if (s[n] == -1) {
      // ox not seen: s[n] summed out
      target += log_mix(sigma,
                        bernoulli_lpmf(tea[n] | p_drink),
                        bernoulli_lpmf(tea[n] | p_cheat));
    } else {
      // ox seen: both s[n] and tea[n] are data
      s[n] ~ bernoulli(sigma);
      tea[n] ~ bernoulli(s[n] == 1 ? p_drink : p_cheat);
    }
  }
}
generated quantities {
  // the missing values are not lost: by Bayes' rule,
  //   P(ox | tea[n]) = sigma * P(tea[n] | ox) / P(tea[n])
  // and its posterior mean is the probability that child n has an ox.
  // Where the ox was seen, p_ox[n] is the observed s[n].
  vector[N] p_ox;
  for (n in 1:N) {
    if (s[n] == -1) {
      real lp_ox = log(sigma) + bernoulli_lpmf(tea[n] | p_drink);
      real lp_no_ox = log1m(sigma) + bernoulli_lpmf(tea[n] | p_cheat);
      p_ox[n] = exp(lp_ox - log_sum_exp(lp_ox, lp_no_ox));
    } else {
      p_ox[n] = s[n];
    }
  }
}
// results (CmdStan 2.40.0, seed 123, 4 chains, 1000 warmup + 1000 sampling iterations, adapt delta=0.8):
// Inference for Stan model: _18_latent_missing_data_model
// 4 chains: each with iter=1000; warmup=1000; thin=1; 1000 iterations saved.
//
//                  Mean      MCSE    StdDev       MAD        5%    50%    95%  ESS_bulk  ESS_tail  R_hat
//
// lp__            -45.8  2.97e-02  1.26e+00  1.03e+00 -4.83e+01  -45.5  -44.4      1957      2564   1.00
// accept_stat__   0.935  1.57e-03  9.02e-02  4.68e-02     0.770  0.966   1.00      4753      3919   1.01
// stepsize__      0.627       nan  6.49e-02  4.16e-02     0.521  0.652  0.682       nan       nan    nan
// treedepth__      2.45  1.35e-02  5.57e-01  1.48e+00      2.00   2.00   3.00      3327      3364   1.01
// n_leapfrog__     5.57  5.03e-02  1.96e+00  0.00e+00      3.00   7.00   7.00      2062      1556   1.01
// divergent__     0.000       nan  0.00e+00  0.00e+00     0.000  0.000  0.000       nan       nan    nan
// energy__         47.3  4.35e-02  1.76e+00  1.56e+00      45.1   46.9   50.6      1689      2174   1.00
//
// p_drink         0.931  7.42e-04  4.37e-02  4.14e-02  8.47e-01  0.939  0.986      2848      2007   1.00
// p_cheat         0.373  2.23e-03  1.30e-01  1.35e-01  1.70e-01  0.367  0.597      3343      1931   1.00
// sigma           0.744  1.21e-03  6.76e-02  6.70e-02  6.29e-01  0.747  0.849      3059      2238   1.00
// p_ox[1]         0.877  1.11e-03  5.79e-02  5.63e-02  7.71e-01  0.886  0.956      2939      2369   1.00
// p_ox[2]         0.244  2.75e-03  1.40e-01  1.46e-01  5.37e-02  0.222  0.502      2413      2075   1.00
// p_ox[3]         0.000       nan  0.00e+00  0.00e+00  0.00e+00  0.000  0.000       nan       nan    nan
// p_ox[4]          1.00       nan  0.00e+00  0.00e+00  1.00e+00   1.00   1.00       nan       nan    nan
// (p_ox[5] to p_ox[51] are left out. Child 1: ox not seen, drank tea; child 2:
// ox not seen, no tea; child 3: no ox; child 4: has an ox. The other children
// whose ox was not seen have the p_ox of child 1 or of child 2.)
//
// Samples were drawn using hmc with nuts.
// diagnostics: 0 of 4000 divergent transitions; 0 of 4000 transitions hit max treedepth (10).
// diagnose: Treedepth satisfactory for all transitions.
// diagnose: No divergent transitions found.
// diagnose: E-BFMI satisfactory.
// diagnose: Rank-normalized split effective sample size satisfactory for all parameters.
// diagnose: Rank-normalized split R-hat values satisfactory for all parameters.
// diagnose: Processing complete, no problems detected.
