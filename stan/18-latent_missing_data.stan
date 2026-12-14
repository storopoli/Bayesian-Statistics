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
