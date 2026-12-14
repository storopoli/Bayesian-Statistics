// run with 4 chains and 2k iters.
// coal data: the number of coal-mining disasters (explosions with 10 or more
// deaths) in the United Kingdom in each of the T = 112 years from 1851 to 1962
// (Jarrett, 1979); year t of the data is 1850 + t. The dates are the `coal`
// data of the R package boot, counted per year; 1962 ends on March 22nd.
// Change-point model of the Stan User's Guide ("Latent Discrete Parameters"):
// the disasters happen at an early rate e until some year, and at a late rate
// l from year s on,
//   s ~ uniform over 1, ..., T
//   D[t] ~ poisson(t < s ? e : l)
// The change point s is a latent discrete parameter. Stan has no discrete
// parameters (NUTS needs the gradient of the log posterior), so s is
// marginalized: summed out of the likelihood,
//   p(D | e, l) = sum over s of 1 / T * prod over t of poisson(D[t] | t < s ? e : l)
// Unlike the component of a mixture (17-latent_mixture.stan), s is one
// variable shared by all observations: the likelihood is a single sum of T
// terms instead of a product of N small sums.
functions {
  // lp[s] = log p(s, D | e, l), for every s in 1:T.
  // Computing each of the T terms by itself takes T^2 evaluations of
  // poisson_lpmf. The cumulative sums lp_e and lp_l need 2 T of them:
  // lp[s] = log(1 / T) + (the years before s at rate e) + (the years from s on at rate l).
  vector change_point_log_joint(array[] int D, real e, real l) {
    int T = size(D);
    vector[T + 1] lp_e;   // lp_e[t + 1]: log likelihood of years 1 to t at rate e
    vector[T + 1] lp_l;   // lp_l[t + 1]: log likelihood of years 1 to t at rate l
    lp_e[1] = 0;
    lp_l[1] = 0;
    for (t in 1:T) {
      lp_e[t + 1] = lp_e[t] + poisson_lpmf(D[t] | e);
      lp_l[t + 1] = lp_l[t] + poisson_lpmf(D[t] | l);
    }
    return rep_vector(-log(T) + lp_l[T + 1], T) + head(lp_e, T) - head(lp_l, T);
  }
}
data {
  int<lower=1> T;                 // number of years
  array[T] int<lower=0> D;        // number of disasters in each year
}
parameters {
  real<lower=0> e;                // early rate: disasters per year before year s
  real<lower=0> l;                // late rate: disasters per year from year s on
}
model {
  // priors
  e ~ exponential(1);
  l ~ exponential(1);

  // likelihood, with s summed out
  target += log_sum_exp(change_point_log_joint(D, e, l));
}
generated quantities {
  // s is not lost: by Bayes' rule, softmax(lp) is P(s | D, e, l), and its
  // posterior mean is P(s | D). Normalize in every draw and then average:
  // averaging exp(lp) over the draws and normalizing afterwards is not the
  // same, and is wrong.
  vector[T] p_s;
  // A draw of s, for comparison: the expectations above use every possible
  // value of s in every draw, so they are much more precise than counting
  // how often each value is drawn.
  int<lower=1, upper=T> s;
  {
    vector[T] lp = change_point_log_joint(D, e, l);
    p_s = softmax(lp);
    s = categorical_logit_rng(lp);
  }
}
