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
