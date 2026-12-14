#import "@preview/polylux:0.4.0": *
#import "theme.typ": *
#import "utils.typ": *
#import "@preview/cetz:0.5.2": *; #import "@preview/cetz-plot:0.1.4": plot

// DATA FOR THE FIGURES
//
// Typst cannot read `../datasets` from here, so the figures carry their data.

// datasets/faithful.csv: the number of waiting times in each 3-minute bin, from
// 42 to 99 minutes, as (middle of the bin, count).
#let faithful-bins = (
  (43.5, 1),
  (46.5, 12),
  (49.5, 13),
  (52.5, 18),
  (55.5, 19),
  (58.5, 14),
  (61.5, 10),
  (64.5, 10),
  (67.5, 4),
  (70.5, 11),
  (73.5, 14),
  (76.5, 29),
  (79.5, 33),
  (82.5, 39),
  (85.5, 22),
  (88.5, 11),
  (91.5, 8),
  (94.5, 3),
  (97.5, 1),
)
// Posterior means of stan/17-latent_mixture.stan, taken back from the
// standardized scale to minutes (mean 70.897, standard deviation 13.595).
#let faithful-fit = (
  w: 0.363,
  short: (70.897 - 1.19 * 13.595, 0.441 * 13.595),
  long: (70.897 + 0.675 * 13.595, 0.437 * 13.595),
)
#let faithful-short(x) = faithful-fit.w * gaussian(x, ..faithful-fit.short)
#let faithful-long(x) = (1 - faithful-fit.w) * gaussian(x, ..faithful-fit.long)

// datasets/coal.csv: the number of disasters in each year from 1851 to 1962.
// @typstyle off
#let coal = (
  4, 5, 4, 1, 0, 4, 3, 4, 0, 6, 3, 3, 4, 0, 2, 6, 3, 3, 5, 4,
  5, 3, 1, 4, 4, 1, 5, 5, 3, 4, 2, 5, 2, 2, 3, 4, 2, 1, 3, 2,
  2, 1, 1, 1, 1, 3, 0, 0, 1, 0, 1, 1, 0, 0, 3, 1, 0, 3, 2, 2,
  0, 1, 1, 1, 0, 1, 0, 1, 0, 0, 0, 2, 1, 0, 0, 0, 1, 1, 0, 2,
  3, 3, 1, 1, 2, 1, 1, 1, 1, 2, 3, 3, 0, 0, 0, 1, 4, 0, 0, 0,
  1, 0, 0, 0, 0, 0, 1, 0, 0, 1, 0, 1,
)
// The exact posterior of the change point s. With Exponential(1) priors the
// two rates integrate out of p(s, D | e, l) as two gamma integrals:
//   P(s | D) ∝ S_e! / (n_e + 1)^(S_e + 1) * S_l! / (n_l + 1)^(S_l + 1)
// where n_e and S_e are the number of years before s and their disasters, and
// n_l and S_l those from s on. The factorials overflow, hence the logarithms.
#let log-factorial(n) = range(1, n + 1).map(k => calc.ln(k)).sum(default: 0.0)
#let coal-posterior = {
  let T = coal.len()
  let lp = range(1, T + 1).map(s => {
    let (n-e, S-e) = (s - 1, coal.slice(0, s - 1).sum(default: 0))
    let (n-l, S-l) = (T - s + 1, coal.slice(s - 1).sum(default: 0))
    (
      log-factorial(S-e)
        - (S-e + 1) * calc.ln(n-e + 1)
        + log-factorial(S-l)
        - (S-l + 1) * calc.ln(n-l + 1)
    )
  })
  let largest = calc.max(..lp)
  let weights = lp.map(v => calc.exp(v - largest))
  weights.map(v => v / weights.sum())
}

// Text of a given size with its inline code at that size too: the deck sets
// all code at 20pt, which is too large next to smaller text.
#let small(size, body) = text(size: size, {
  show raw: set text(size: size)
  body
})

// The text of a figure: its ticks and labels.
#let figure-text = 12pt

#new-section-slide("Latent Variables and Marginalization")

#slide(title: "Recommended References")[
  #small(17pt)[
    - #cite(<stanUsersGuide>, form: "prose"):
      - Chapter #link("https://mc-stan.org/docs/stan-users-guide/latent-discrete.html")[Latent Discrete Parameters]
      - Chapter #link("https://mc-stan.org/docs/stan-users-guide/finite-mixtures.html")[Finite Mixtures]

    - #cite(<gelman2013bayesian>, form: "prose"):
      - Chapter 18: Models for missing data
      - Chapter 22: Finite mixture models

    - #cite(<mcelreath2020statistical>, form: "prose") - Chapter 15: Missing Data
      and Other Opportunities

    - #cite(<mcelreathAlgebraMissingOxen2018>, form: "prose")

    - #cite(<josephStepbystepGuideMarginalizing2020>, form: "prose")

    - #cite(<Blei_Workflow2014>, form: "prose")

    - #cite(<pullinStatisticalModelsRepeated2023>, form: "prose")
  ]
]

#focus-slide(background: julia-purple)[
  #align(center)[#image("images/memes/latent_variables.png")]
]

// WHAT ARE LATENT VARIABLES?

#slide(title: [What Are Latent Variables?])[
  A *latent variable* #footnote[from the Latin _latere_, to lie hidden.] is a
  variable that is part of the model but is *not observed*.

  #v(1em)

  In Bayesian statistics the parameters are not observed either, and they also
  have a probability distribution. So the line between "parameter" and "latent
  variable" is a convention @Blei_Workflow2014:

  #v(1em)

  - *global*: a parameter $θ$ is shared by all observations.

  - *local*: a latent variable $z_n$ belongs to one observation $y_n$ (or to one
    group).
]

#slide(title: [What Are Latent Variables?])[
  #side-by-side(columns: (3fr, 2fr))[
    #small(18pt)[
      The model tells how the data came to be: first the latent variable, then
      the observation that depends on it.

      $
        p(y, z, θ) = p(θ) product_(n=1)^N p(z_n | θ) p(y_n | z_n, θ)
      $

      Only $y$ is observed (shaded). The posterior is over everything else:

      $
        p(θ, z | y)
      $

      Often $z_n$ is what we want to know: which group does observation $n$
      belong to? What is the value that nobody recorded?
    ]
  ][
    #align(center)[
      #canvas(
        length: 1cm,
        {
          import draw: *
          set-style(
            mark: (end: ">", fill: black, length: 0.28, angle: 45deg),
            stroke: (thickness: 2pt),
            radius: 1,
          )
          circle((4, 3.8))
          content((4, 3.8), [$θ$])

          // the plate: one z and one y for each observation
          rect((-0.2, -1.9), (8.2, 1.5), stroke: (
            thickness: 1pt,
            dash: "dashed",
          ))
          content((6.5, -1.45), text(size: 14pt)[$n = 1, dots, N$])

          circle((1.5, 0))
          content((1.5, 0), [$z_n$])
          circle((6.5, 0), fill: julia-purple)
          content((6.5, 0), text(fill: white)[$y_n$])

          line((3.43, 2.98), (2.07, 0.82))
          line((4.57, 2.98), (5.93, 0.82))
          line((2.5, 0), (5.5, 0))
        },
      )
    ]
  ]
]

#slide(title: [You Have Already Met Them])[
  #small(15pt)[
    #table(
      columns: (auto, auto, auto, auto),
      inset: 8pt,
      align: (left + horizon, left + horizon, center + horizon, left + horizon),
      table.header([*Model*], [*Latent variable*], [*Type*], [*In the code*]),
      [Robit],
      [$z_i$, the scale behind the binary $y_i$],
      [continuous],
      [integrated out: the CDF $F_ν$],

      [Zero-inflated],
      [$S_i$, structural zero or not],
      [#text(fill: julia-red)[discrete]],
      [summed out: `log_sum_exp`],

      [Spike-and-slab],
      [$λ_i$, coefficient in or out],
      [#text(fill: julia-red)[discrete]],
      [not coded: we used the horseshoe],

      [Horseshoe], [$λ_i$, local shrinkage], [continuous], [sampled by NUTS],
      [Varying intercept],
      [$α_j$, group-level intercept],
      [continuous],
      [sampled by NUTS],
    )
  ]

  #small(18pt)[
    These are from the Robust Regression, Sparse Regression and Hierarchical
    Models lectures.

    A *continuous* latent variable can be sampled like any other parameter. A
    *discrete* one never showed up in a `parameters` block. This lecture is
    about why, and about what to do instead.
  ]
]

// NUTS AND DISCRETE PARAMETERS

#slide(title: [NUTS Needs Gradients])[
  #small(18pt)[
    HMC and NUTS (see the MCMC lecture) move along a trajectory made of *leapfrog steps*, and
    every step uses the *gradient* of the log posterior:

    $
      bold(φ) <- bold(φ) + 1 / 2 ε ∇_bold(θ) log P(bold(θ) | bold(y))
    $

    The gradient tells how the log posterior changes when $bold(θ)$ moves a tiny
    bit. A discrete $z$ cannot move a tiny bit: it jumps from $1$ to $2$.
  ]

  #set text(size: figure-text)

  #side-by-side[
    #align(center)[
      #figure(
        canvas(
          length: 0.7cm,
          {
            plot.plot(
              size: (12, 3.4),
              x-label: $θ$,
              y-label: none,
              x-tick-step: none,
              y-tick-step: none,
              x-min: -3,
              x-max: 3,
              y-min: -5,
              y-max: 0.8,
              {
                plot.add(
                  domain: (-3, 3),
                  samples: 100,
                  style: (stroke: 2pt + julia-blue),
                  x => -calc.pow(x, 2) / 2,
                )
                // the tangent at θ = 1.5, with slope -1.5
                plot.add(
                  domain: (0.5, 2.5),
                  samples: 2,
                  style: (stroke: 2pt + julia-red),
                  x => -1.125 - 1.5 * (x - 1.5),
                )
              },
            )
          },
        ),
        caption: [continuous: there is a slope to follow],
        numbering: none,
      )
    ]
  ][
    #align(center)[
      #figure(
        canvas(
          length: 0.7cm,
          {
            plot.plot(
              size: (12, 3.4),
              x-label: $z$,
              y-label: none,
              x-tick-step: 1,
              y-tick-step: none,
              x-min: 0.3,
              x-max: 3.7,
              y-min: 0,
              y-max: 0.75,
              {
                plot.add-bar(
                  ((1, 0.2), (2, 0.6), (3, 0.3)),
                  bar-width: 0.12,
                  style: (fill: julia-purple, stroke: none),
                )
              },
            )
          },
        ),
        caption: [discrete: nothing between $1$ and $2$],
        numbering: none,
      )
    ]
  ]
]

#slide(title: [What Happens If We Try?])[
  #small(16pt)[
    #side-by-side[
      *Stan* does not compile the model. It stops with a semantic error:

      #show raw: set text(size: 15pt)
      ```cpp
      parameters {
        real mu;
        int<lower=1, upper=2> z;
      }
      ```

      ```
      Parameters cannot be integers.
      ```

      Integers can only be data, or be drawn in `generated quantities`.
    ][
      *Turing* accepts the model, and NUTS refuses it before the first iteration:

      #show raw: set text(size: 15pt)
      ```julia
      z ~ Categorical([w, 1 - w])
      ```

      ```
      Warning: Variable z is sampled from
      a discrete distribution (Categorical).
      Discrete distributions are not
      differentiable, and thus not
      compatible with approaches that
      require gradient information,
      e.g. HMC / NUTS or optimisation.
      ERROR: ArgumentError: The model has
      one or more issues that may cause
      inference to fail. [...]
      ```
    ]
  ]
]

#slide(title: [Three Ways Out])[
  + *Marginalize*: sum the discrete variable out of the model, by hand. NUTS is
    left with continuous parameters only. Works in Stan and in Turing, and it is
    what this lecture is about.

    #v(1em)

  + *Mix samplers*: sample the discrete variables with an algorithm that needs
    no gradient, and the rest with NUTS, inside a Gibbs sampler.
    Turing can do it; Stan cannot.

    #v(1em)

  + *Change the model*: swap the discrete variable for a continuous one, as the
    horseshoe did for the spike-and-slab in the Sparse Regression lecture.
]

// MARGINALIZATION

#slide(title: [Marginalization])[
  We cannot sample $z$, but we can remove it from the model with the *sum rule*
  of probability:

  $
    p(y | θ) = sum_z p(y, z | θ) = sum_z p(z | θ) p(y | z, θ)
  $

  This is the rule that gave us $P("data")$ in the MCMC lecture. There the sum was
  over all values of $θ$, and it was intractable. Here $θ$ stays, and the sum is
  over the values of $z$ only: a finite sum that we can write in code.

  #v(1em)

  *Nothing is approximated*: the posterior $p(θ | y) ∝ p(θ) p(y | θ)$ is exactly
  the posterior of $θ$ in the model that has $z$ in it.
]

#slide(title: [From a Sum of Products to a Product of Sums])[
  #small(18pt)[
    With $N$ observations and a $z_n$ with $K$ possible values for each one, there
    are $K^N$ combinations of values to sum over.

    If the pairs $(z_n, y_n)$ are independent given $θ$, the sum of products
    turns into a product of sums:

    $
      p(y | θ) = sum_(z_1) dots sum_(z_N) product_(n=1)^N p(z_n | θ) p(y_n | z_n, θ)
      = product_(n=1)^N sum_(k=1)^K p(z_n = k | θ) p(y_n | z_n = k, θ)
    $

    This is the distributive law, $a c + a d + b c + b d = (a + b) (c + d)$, used
    $N$ times.

    #v(0.5em)

    In the first example of this lecture $N = 272$ and $K = 2$: there are
    $2^(272) ≈ 7.6 times 10^(81)$ combinations, and the right-hand side has
    $544$ terms.
  ]
]

#slide(title: [On the Log Scale: Log-Sum-Exp])[
  #small(18pt)[
    Stan and Turing work with log densities. Write the log of each term of the
    sum as

    $
      "lp"_k = log p(z_n = k | θ) + log p(y_n | z_n = k, θ)
    $

    Then the contribution of observation $n$ to the log likelihood is

    $
      log p(y_n | θ) = log sum_(k=1)^K exp("lp"_k)
      = m + log sum_(k=1)^K exp("lp"_k - m), quad m = max_k "lp"_k
    $

    The second form is the *log-sum-exp* function. It is the same number, but it
    does not underflow: $exp(-800)$ is $0$ in floating point, and its log is
    $-oo$.

    - Stan: `log_sum_exp(lp)`, `log_sum_exp(a, b)` and `log_mix(w, a, b)`

    - Julia: `logsumexp(lp)` and `logaddexp(a, b)`, from StatsFuns.jl
  ]
]

#slide(title: [You Have Already Marginalized])[
  #small(17pt)[
    The zero-inflated models of the Robust Regression lecture have a latent
    $S_i$: is this zero a structural one? For the Poisson, with
    $λ_i = e^(α + bold(X)_i bold(β))$ and $S_i$ summed out,

    $
      P(y_i | γ, λ_i) = cases(
        γ + (1 - γ) "Poisson"(0 | λ_i) & "if" y_i = 0,
        (1 - γ) "Poisson"(y_i | λ_i) & "if" y_i > 0,
      )
    $

    which is what `10-robust_zero_inflated_regression-poisson.stan` does:
  ]

  #show raw: set text(size: 14pt)
  ```cpp
  if (y[n] == 0) {
    target += log_sum_exp(bernoulli_lpmf(1 | gamma),
                          bernoulli_lpmf(0 | gamma) +
                          poisson_log_lpmf(y[n] | alpha + X[n] * beta));
  } else {
    target += bernoulli_lpmf(0 | gamma) +
              poisson_log_lpmf(y[n] | alpha + X[n] * beta);
  }
  ```
]

#slide(title: [Getting the Latent Variable Back])[
  #small(18pt)[
    Summing $z_n$ out does not lose it. In a posterior draw $θ^s$, Bayes' rule
    gives its distribution from the same terms $"lp"_k$:

    $
      P(z_n = k | y_n, θ^s) = exp("lp"_k^s) / (sum_(j=1)^K exp("lp"_j^s))
      = op("softmax")("lp"^s)_k
    $

    and the average over the $S$ draws integrates $θ$ out:

    $
      P(z_n = k | y) ≈ 1 / S sum_(s=1)^S op("softmax")("lp"^s)_k
    $

    - Stan: compute `softmax(lp)` in `generated quantities`.

    - Turing: return it from the model and collect it with
      `returned(model, chain)`.
  ]
]

#slide(title: [Normalize in Each Draw, Then Average])[
  #small(17pt)[
    The order matters. This is the posterior of $z_n$:

    $
      P(z_n = k | y) ≈ 1 / S sum_(s=1)^S
      exp("lp"_k^s) / (sum_(j=1)^K exp("lp"_j^s))
    $

    and this is not #footnote[the change-point example of the Stan User's Guide
      (version 2.40) writes the posterior of the change point this way; its
      code, a softmax in every draw, is right.]:

    $
      (sum_(s=1)^S exp("lp"_k^s)) / (sum_(j=1)^K sum_(s=1)^S exp("lp"_j^s))
    $

    The second one gives draw $s$ a weight of
    $sum_j exp("lp"_j^s) = p(y_n | θ^s)$. The draws already come from the
    posterior: the likelihood would count twice.
  ]
]

#slide(title: [Why Not Just Sample $z$?])[
  Even where we can sample a discrete variable, summing it out is usually the
  better choice @stanUsersGuide @pullinStatisticalModelsRepeated2023:

  - NUTS explores a smooth posterior of $θ$, with no jumps between discrete
    states that make chains mix slowly.

  - every draw uses *all* the $K$ values of $z_n$, each with its probability,
    and not only the one value that happened to be drawn: the estimates have a
    lower variance (this is the Rao-Blackwell theorem).

  - *rare values* are estimated well: a value with probability $0.0004$ comes up
    once or twice in $4000$ draws of $z$, or not at all.

  The price: we do the algebra, and the sum has to be small enough to compute.
]

// EXAMPLE 1: A MIXTURE

#slide(title: [Example 1 -- Old Faithful])[
  #side-by-side(columns: (2fr, 3fr))[
    #small(17pt)[
      The waiting time until the next eruption of the Old Faithful geyser, in
      Yellowstone, for $272$ eruptions @hardle1991smoothing
      @azzaliniLookSomeData1990.

      #v(0.5em)

      There are *short waits* and *long waits*, but nobody wrote down which wait
      was of which kind.

      #v(0.5em)

      The kind of wait $n$ is a latent $z_n ∈ {1, 2}$.
    ]
  ][
    #align(center)[
      #set text(size: figure-text)
      #canvas(
        length: 0.7cm,
        {
          plot.plot(
            size: (13, 8),
            x-label: [waiting time (minutes)],
            y-label: [eruptions],
            x-tick-step: 10,
            y-tick-step: 10,
            x-min: 40,
            x-max: 100,
            y-min: 0,
            y-max: 42,
            {
              plot.add-bar(
                faithful-bins,
                bar-width: 3,
                style: (fill: julia-purple, stroke: white + 0.5pt),
              )
            },
          )
        },
      )
    ]
  ]
]

#slide(title: [Finite Mixture Model])[
  #small(18pt)[
    Every observation comes from one of $K = 2$ Normal components:

    $
            z_n & tilde "Categorical"(w, 1 - w) \
      y_n | z_n & tilde "Normal"(μ_(z_n), σ_(z_n)) \
            μ_k & tilde "Student"(3, 0, 2.5), quad μ_1 < μ_2 \
            σ_k & tilde "Exponential"(1) \
              w & tilde "Beta"(2, 2)
    $

    With $z_n$ summed out, the likelihood of one observation is a weighted sum of
    the two densities:

    $
      p(y_n | w, bold(μ), bold(σ)) = w "Normal"(y_n | μ_1, σ_1)
      + (1 - w) "Normal"(y_n | μ_2, σ_2)
    $

    The waiting times are standardized, as in the regression lectures.
  ]
]

#slide(title: [Label Switching])[
  #small(17pt)[
    Nothing in the likelihood says which component is number $1$. Exchange
    $(w, μ_1, σ_1)$ with $(1 - w, μ_2, σ_2)$ and it has the same value: the
    posterior has $K! = 2$ mirrored modes.

    - one chain can call the short waits component $1$ while another calls them
      component $2$: $hat(R)$ is far from $1$.

    - a chain that visits both modes averages them: the posterior mean of $μ_1$
      is then a number between the two bumps, and describes neither.

    The fix is to break the symmetry with an *ordering constraint*, here
    $μ_1 < μ_2$:

    - Stan: `ordered[2] mu;`

    - Turing: `μ ~ ordered(filldist(TDist(3) * 2.5, 2))`, with `ordered` from
      Bijectors.jl

    It works when the components are well apart in the ordered parameter.
  ]
]

#slide(title: [Finite Mixture Model -- Stan])[
  #fit-to-height(1fr, prescale-width: 120%)[```cpp
    parameters {
      ordered[2] mu;                  // component means, mu[1] < mu[2]
      vector<lower=0>[2] sigma;       // component standard deviations
      real<lower=0, upper=1> w;       // P(z[n] = 1), a short wait
    }
    model {
      mu ~ student_t(3, 0, 2.5);
      sigma ~ exponential(1);
      w ~ beta(2, 2);
      for (n in 1:N) {                // likelihood, with z[n] summed out
        target += log_sum_exp(log(w) + normal_lpdf(y[n] | mu[1], sigma[1]),
                              log1m(w) + normal_lpdf(y[n] | mu[2], sigma[2]));
      }
    }
    generated quantities {
      vector[N] p_short;              // P(z[n] = 1 | y[n], w, mu, sigma)
      for (n in 1:N) {
        real lp_short = log(w) + normal_lpdf(y[n] | mu[1], sigma[1]);
        real lp_long = log1m(w) + normal_lpdf(y[n] | mu[2], sigma[2]);
        p_short[n] = exp(lp_short - log_sum_exp(lp_short, lp_long));
      }
    }
    ```
  ]
]

#slide(title: [Finite Mixture Model -- Turing])[
  #fit-to-height(1fr)[```julia
    @model function mixture(y)
        μ ~ ordered(filldist(TDist(3) * 2.5, 2))
        σ ~ filldist(Exponential(1), 2)
        w ~ Beta(2, 2) # P(z[n] = 1), a short wait

        # likelihood, with z[n] summed out
        lp_short = log(w) .+ logpdf.(Normal(μ[1], σ[1]), y)
        lp_long = log1p(-w) .+ logpdf.(Normal(μ[2], σ[2]), y)
        Turing.@addlogprob! sum(logaddexp.(lp_short, lp_long))

        # P(z[n] = 1 | y[n], w, μ, σ)
        return exp.(lp_short .- logaddexp.(lp_short, lp_long))
    end

    model = mixture(y)
    chn = sample(model, NUTS(1_000, 0.8), MCMCThreads(), 1_000, 4)

    # the mean over the draws: P(z[n] = 1 | y)
    p_short = mean(returned(model, chn))
    ```
  ]
]

#slide(title: [Finite Mixture Model -- Results])[
  #side-by-side(columns: (3fr, 2fr))[
    #align(center)[
      #set text(size: figure-text)
      #canvas(
        length: 0.62cm,
        {
          plot.plot(
            size: (13, 5),
            x-label: none,
            y-label: [density],
            x-tick-step: 10,
            y-tick-step: none,
            x-min: 40,
            x-max: 100,
            y-min: 0,
            y-max: 0.052,
            {
              plot.add-bar(
                faithful-bins.map(((x, count)) => (x, count / (272 * 3))),
                bar-width: 3,
                style: (fill: julia-purple.lighten(60%), stroke: white + 0.5pt),
              )
              plot.add(
                domain: (40, 100),
                samples: 200,
                style: (stroke: 2pt + julia-red),
                faithful-short,
              )
              plot.add(
                domain: (40, 100),
                samples: 200,
                style: (stroke: 2pt + julia-blue),
                faithful-long,
              )
            },
          )
        },
      )
      #canvas(
        length: 0.62cm,
        {
          plot.plot(
            size: (13, 3.2),
            x-label: [waiting time (minutes)],
            y-label: [$P("short")$],
            x-tick-step: 10,
            y-tick-step: 0.5,
            x-min: 40,
            x-max: 100,
            y-min: 0,
            y-max: 1.05,
            {
              plot.add(
                domain: (40, 100),
                samples: 200,
                style: (stroke: 2pt + black),
                x => faithful-short(x) / (faithful-short(x) + faithful-long(x)),
              )
            },
          )
        },
      )
    ]
  ][
    #small(15pt)[
      - #text(fill: julia-red)[short waits]: $36%$ of them, around $55$ minutes

      - #text(fill: julia-blue)[long waits]: $64%$, around $80$ minutes

      - both with a standard deviation of $6$ minutes

      - only $13$ of the $272$ waits have a $P("short")$ between $0.1$ and
        $0.9$

      #v(0.5em)

      A check with a variable that the model did not see: the wait is called
      short for $95$ of the $97$ eruptions that lasted less than $3$ minutes,
      and long for $171$ of the other $175$.

      #v(0.5em)

      The curves use the posterior means of the parameters.
    ]
  ]
]

// EXAMPLE 2: DISCRETE MISSING DATA

#slide(title: [Example 2 -- The Missing Oxen])[
  #small(17pt)[
    A story by #cite(<mcelreathAlgebraMissingOxen2018>, form: "prose"). In a
    village, children may only drink tea in the evening after they have stabled
    the family ox. Most children who did so drink tea, and some who did not
    drink tea anyway. For some houses we cannot see the stable.

    #v(0.5em)

    #side-by-side(columns: (3fr, 2fr))[
      #table(
        columns: (auto, auto, auto),
        inset: 8pt,
        align: (left + horizon, center + horizon, center + horizon),
        table.header([], [*no tea*], [*tea*]),
        [ox stabled ($s_n = 1$)], [$0$], [$23$],
        [ox not stabled ($s_n = 0$)], [$5$], [$2$],
        [#text(fill: julia-red)[stable not seen]], [$4$], [$17$],
      )
    ][
      $51$ simulated children, with the stable of $21$ of them hidden.

      #v(0.5em)

      A missing $s_n$ is a latent discrete variable.
    ]

    #v(0.5em)

    Which of the $21$ children have stabled their ox? And is it worth looking
    into the stable of one who is not drinking tea?
  ]
]

#slide(title: [Discrete Missing Data])[
  #small(17pt)[
    $
                          s_n & tilde "Bernoulli"(σ) \
                "tea"_n | s_n & tilde "Bernoulli"(p_"drink") "if" s_n = 1, quad
                                "Bernoulli"(p_"cheat") "if" s_n = 0 \
      σ, p_"drink", p_"cheat" & tilde "Beta"(2, 2)
    $

    - *stable seen*: $s_n$ and $"tea"_n$ are both data, and the model is used as
      it is written.

    - *stable not seen*: $s_n$ is summed out,
      $
        P("tea"_n) = σ P("tea"_n | s_n = 1) + (1 - σ) P("tea"_n | s_n = 0)
      $

    This takes for granted that a hidden stable tells nothing about the ox or
    the tea: the values are *missing completely at random*. If lazy children
    were the ones who hide their stables, the model would need a part for what
    makes a value go missing.

    Mind that $σ$ is a probability here, as in the blog post, and not a standard
    deviation.
  ]
]

#slide(title: [Discrete Missing Data -- Stan])[
  #fit-to-height(1fr, prescale-width: 120%)[```cpp
    data {
      int<lower=1> N;
      array[N] int<lower=0, upper=1> tea;
      array[N] int<lower=-1, upper=1> s;    // -1 if the stable was not seen
    }
    parameters {
      real<lower=0, upper=1> p_drink;       // P(tea | ox)
      real<lower=0, upper=1> p_cheat;       // P(tea | no ox)
      real<lower=0, upper=1> sigma;         // P(ox)
    }
    model {
      p_drink ~ beta(2, 2);
      p_cheat ~ beta(2, 2);
      sigma ~ beta(2, 2);
      for (n in 1:N) {
        if (s[n] == -1) {                   // not seen: s[n] summed out
          target += log_mix(sigma,
                            bernoulli_lpmf(tea[n] | p_drink),
                            bernoulli_lpmf(tea[n] | p_cheat));
        } else {                            // seen: s[n] and tea[n] are data
          s[n] ~ bernoulli(sigma);
          tea[n] ~ bernoulli(s[n] == 1 ? p_drink : p_cheat);
        }
      }
    }
    ```
  ]
]

#slide(title: [Discrete Missing Data -- Turing])[
  #fit-to-height(1fr, prescale-width: 125%)[```julia
    # without the argument check: see the note below
    unchecked_bernoulli(p) = Bernoulli(p; check_args=false)

    @model function missing_oxen(tea, s; N=length(tea))
        p_drink ~ Beta(2, 2) # P(tea | ox)
        p_cheat ~ Beta(2, 2) # P(tea | no ox)
        σ ~ Beta(2, 2)       # P(ox)

        for n in 1:N
            if s[n] == -1 # not seen: s[n] summed out
                Turing.@addlogprob! logaddexp(
                    log(σ) + logpdf(unchecked_bernoulli(p_drink), tea[n]),
                    log1p(-σ) + logpdf(unchecked_bernoulli(p_cheat), tea[n]),
                )
            else # seen: s[n] and tea[n] are data
                s[n] ~ unchecked_bernoulli(σ)
                tea[n] ~ unchecked_bernoulli(s[n] == 1 ? p_drink : p_cheat)
            end
        end
    end
    ```
  ]
  #small(13pt)[
    - Turing can impute a `missing` value by itself: `s[n] ~ Bernoulli(σ)` with
      a missing `s[n]` turns it into a parameter. That works with NUTS for
      continuous values. Here the new parameter is discrete, so we code the
      hidden stables as $-1$ and sum them out.

    - `Bernoulli(p)` throws an error when the automatic differentiation hands
      it a `p_drink` rounded to exactly $1$. Without the check, such a point
      gets a log probability of $-oo$ and NUTS rejects it.
  ]
]

#slide(title: [Discrete Missing Data -- Results])[
  #small(17pt)[
    #table(
      columns: (auto, auto, auto, auto),
      inset: 8pt,
      align: (
        left + horizon,
        center + horizon,
        center + horizon,
        center + horizon,
      ),
      table.header([*Parameter*], [*Mean*], [*5%*], [*95%*]),
      [$p_"drink" = P("tea" | "ox")$], [$0.93$], [$0.85$], [$0.99$],
      [$p_"cheat" = P("tea" | "no ox")$], [$0.37$], [$0.17$], [$0.60$],
      [$σ = P("ox")$], [$0.74$], [$0.63$], [$0.85$],
    )

    For the children whose stable we did not see, Bayes' rule in every draw and
    then the mean over the draws:

    - *drinking tea*: $P("ox" | "tea") = 0.88$. In the simulation, $15$ of
      these $17$ children had stabled their ox ($0.88$).

    - *not drinking tea*: $P("ox" | "no tea") = 0.24$. None of these $4$
      children had.

    A child who is not drinking tea has probably not stabled the ox: that
    stable is the one worth a look.
  ]
]

// EXAMPLE 3: A CHANGE POINT

#slide(title: [Example 3 -- Coal-Mining Disasters])[
  #small(17pt)[
    The number of coal-mining disasters (explosions with $10$ or more deaths) in
    the United Kingdom, in each of the $T = 112$ years from $1851$ to $1962$
    @jarrettNoteIntervalsCoalmining1979. The disasters become rarer at some
    point. *When?*
  ]
  #align(center)[
    #set text(size: figure-text)
    #canvas(
      length: 0.7cm,
      {
        plot.plot(
          size: (26, 6.6),
          x-label: none,
          y-label: [disasters],
          x-tick-step: 10,
          y-tick-step: 1,
          x-min: 1850,
          x-max: 1963,
          y-min: 0,
          y-max: 6.5,
          x-format: x => str(x),
          {
            plot.add-bar(
              coal.enumerate().map(((t, count)) => (1851 + t, count)),
              bar-width: 0.7,
              style: (fill: julia-purple, stroke: none),
            )
          },
        )
      },
    )
  ]
]

#slide(title: [Change-Point Model])[
  #small(16pt)[
    The disasters happen at an early rate $e$ until some year, and at a late
    rate $l$ from year $s$ on @stanUsersGuide:

    $
            s & tilde "Uniform"{1, dots, T} \
      D_t | s & tilde "Poisson"(e) "if" t < s, quad "Poisson"(l) "if" t >= s \
         e, l & tilde "Exponential"(1)
    $

    The change point $s$ is *one* latent variable, shared by all the years.
    Summing it out gives one sum of $T$ terms, and not a product of small sums:

    $
      p(D | e, l) = sum_(s=1)^T 1 / T product_(t=1)^T p(D_t | s, e, l)
    $

    Term by term this takes $T^2$ evaluations of the Poisson; two cumulative
    sums of log likelihoods, one at each rate, bring it down to $2 T$. With $c$
    change points the sum has about $T^c$ terms.
  ]
]

#slide(title: [Change-Point Model -- Stan])[
  #fit-to-height(1fr, prescale-width: 130%)[```cpp
    functions {
      // lp[s] = log p(s, D | e, l), for every s in 1:T
      vector change_point_log_joint(array[] int D, real e, real l) {
        int T = size(D);
        vector[T + 1] lp_e;   // lp_e[t + 1]: years 1 to t at rate e
        vector[T + 1] lp_l;   // lp_l[t + 1]: years 1 to t at rate l
        lp_e[1] = 0;
        lp_l[1] = 0;
        for (t in 1:T) {
          lp_e[t + 1] = lp_e[t] + poisson_lpmf(D[t] | e);
          lp_l[t + 1] = lp_l[t] + poisson_lpmf(D[t] | l);
        }
        return rep_vector(-log(T) + lp_l[T + 1], T) + head(lp_e, T) - head(lp_l, T);
      }
    }
    model {
      e ~ exponential(1);
      l ~ exponential(1);
      target += log_sum_exp(change_point_log_joint(D, e, l));  // s summed out
    }
    generated quantities {
      vector[T] p_s = softmax(change_point_log_joint(D, e, l)); // P(s | D, e, l)
    }
    ```
  ]
]

#slide(title: [Change-Point Model -- Turing])[
  #fit-to-height(1fr, prescale-width: 130%)[```julia
    function change_point_log_joint(D, e, l)
        T = length(D)
        # lp_e[t] and lp_l[t]: log likelihood of years 1 to t at rate e and at rate l
        lp_e = cumsum(logpdf.(Poisson(e), D))
        lp_l = cumsum(logpdf.(Poisson(l), D))
        return map(1:T) do s
            before = s == 1 ? zero(e) : lp_e[s - 1]
            from_s_on = s == 1 ? lp_l[T] : lp_l[T] - lp_l[s - 1]
            -log(T) + before + from_s_on
        end
    end

    @model function change_point(D)
        e ~ Exponential(1) # early rate
        l ~ Exponential(1) # late rate

        lp = change_point_log_joint(D, e, l)
        Turing.@addlogprob! logsumexp(lp) # s summed out

        return softmax(lp) # P(s | D, e, l)
    end
    ```
  ]
]

#slide(title: [Change-Point Model -- Results])[
  #side-by-side(columns: (3fr, 2fr))[
    #align(center)[
      #set text(size: figure-text)
      #canvas(
        length: 0.62cm,
        {
          plot.plot(
            size: (13, 8.5),
            x-label: [first year at the late rate],
            y-label: [$P(s | D)$],
            x-tick-step: 4,
            y-tick-step: 0.05,
            x-min: 1879,
            x-max: 1901,
            y-min: 0,
            y-max: 0.27,
            x-format: x => str(x),
            {
              plot.add-bar(
                coal-posterior
                  .enumerate()
                  .map(((t, p)) => (1851 + t, p))
                  .filter(((year, p)) => 1880 <= year and year <= 1900),
                bar-width: 0.7,
                style: (fill: julia-purple, stroke: none),
              )
            },
          )
        },
      )
    ]
  ][
    #small(15pt)[
      - early rate $e$: $3.1$ disasters a year ($90%$ interval $2.6$ to $3.6$)

      - late rate $l$: $0.92$ a year ($0.73$ to $1.12$)

      - the most probable change: $1892$ is the first year at the late rate,
        with probability $0.25$. Then $1891$ ($0.18$) and $1890$ ($0.14$).

      - $1886$ to $1897$ hold $99%$ of the probability.

      #v(0.5em)

      The bars are the *exact* posterior of $s$: in this model the rates can be
      integrated out by hand. The estimates from NUTS, in Stan and in Turing,
      are within $0.002$ of every bar.
    ]
  ]
]

// EXAMPLE 4: OCCUPANCY

#slide(title: [Example 4 -- Is the Species There?])[
  #small(17pt)[
    An *occupancy model* @mackenzieEstimatingSiteOccupancy2002. We visit each of
    $N$ sites $K$ times and count the visits $y_i$ in which we saw the species.
    Not seeing it does not mean that it is not there.

    $
            z_i & tilde "Bernoulli"(ψ)       && "site" i "is occupied" \
      y_i | z_i & tilde "Binomial"(K, z_i p) && "detections in" K "visits"
    $

    The occupancy $z_i$ is latent. Summing it out, site by site
    @josephStepbystepGuideMarginalizing2020:

    $
      P(y_i | ψ, p) = cases(
        ψ "Binomial"(y_i | K, p) & "if" y_i > 0,
        ψ (1 - p)^K + (1 - ψ) & "if" y_i = 0,
      )
    $

    A site with a detection is occupied for sure, so only one term is left. A
    site without one is either occupied and missed $K$ times, or empty.
  ]
]

#slide(title: [Example 4 -- Is the Species There?])[
  #small(16pt)[
    The step that is easy to skip: the model is a sum over the $2^N$ ways of
    occupying the sites, and it becomes a product of $N$ sums of two terms only
    because the sites are independent given $ψ$ and $p$:

    $
      P(y | ψ, p) = sum_(z_1 = 0)^1 dots sum_(z_N = 0)^1 product_(i=1)^N P(z_i | ψ) P(y_i | z_i, p)
      = product_(i=1)^N sum_(z_i = 0)^1 P(z_i | ψ) P(y_i | z_i, p)
    $

    The terms of the sum give the occupancy back. For a site where the species
    was never seen:

    $
      P(z_i = 1 | y_i = 0, ψ, p) = (ψ (1 - p)^K) / (ψ (1 - p)^K + 1 - ψ)
    $

    With $ψ = 0.5$ and $p = 0.3$, a site with $K = 3$ empty visits is still
    occupied with probability $0.26$, and one with $K = 10$ with probability
    $0.03$.

    In Stan this is `log_sum_exp(log(psi) + binomial_lpmf(0 | K, p), log1m(psi))`.
  ]
]

// LIMITS

#slide(title: [When the Latent Variables Depend on Each Other])[
  #small(17pt)[
    In a *hidden Markov model* the state $z_t$ depends on the state before it,
    $z_(t - 1)$. The sum over the $K^T$ paths no longer splits into a product of
    small sums.

    The *forward algorithm* does the sum in $T K^2$ steps. One pass over the
    series carries the joint probability of the data so far and the current
    state:

    $
      α_t (k) = p(y_t | z_t = k) sum_(j=1)^K α_(t - 1)(j) P(z_t = k | z_(t - 1) = j),
      quad p(y | θ) = sum_(k=1)^K α_T (k)
    $

    The cumulative sums of the change-point model use the same idea: keep the
    partial results and reuse them.

    - Stan: `hmm_marginal` for the likelihood; `hmm_hidden_state_prob` and
      `hmm_latent_rng` to get the states back.

    - Turing: `logdensityof` from HiddenMarkovModels.jl, inside `@addlogprob!`.
  ]
]

#slide(title: [When You Cannot Marginalize])[
  - *too many combinations*: a spike-and-slab prior on $p$ coefficients has
    $2^p$ of them, and they do not split apart, since all the coefficients
    enter the same likelihood. Use a continuous prior such as the horseshoe.

    #v(1em)

  - *no upper bound*: a latent count, such as the size of a population, has
    infinitely many values. Sum up to a bound beyond which the terms do not
    matter, and check that raising the bound does not change the results.

    #v(1em)

  - *you want the draws*: draw $z$ after the fact, from its distribution in each
    posterior draw, with `categorical_logit_rng(lp)` in Stan's
    `generated quantities`.
]

#slide(title: [Sampling $z$ Anyway -- Gibbs in Turing])[
  #small(17pt)[
    Turing can leave $z$ in the model and give each block of variables its own
    sampler: particle Gibbs, which needs no gradient, for the discrete $z$, and
    NUTS for the rest. The model reads like the math, but it has $272$ more
    variables to sample: expect it to be slower, and to mix worse.
  ]

  #show raw: set text(size: 13pt)
  ```julia
  @model function mixture_z(y; N=length(y))
      μ ~ ordered(filldist(TDist(3) * 2.5, 2))
      σ ~ filldist(Exponential(1), 2)
      w ~ Beta(2, 2)
      z = Vector{Int}(undef, N)
      for n in 1:N
          z[n] ~ Categorical([w, 1 - w])
          y[n] ~ Normal(μ[z[n]], σ[z[n]])
      end
  end

  sampler = Gibbs(:z => PG(20), (:μ, :σ, :w) => NUTS())
  ```
]

// WRAP-UP

#slide(title: [A Recipe for Latent Discrete Variables])[
  #small(18pt)[
    + Write the model *with* the latent variable $z$, as the story of how the data
      came to be.

    + Find what is independent given the parameters, so that the sum over $z$
      splits into small sums.

    + For every value $k$ of $z$, compute
      $"lp"_k = log p(z = k | θ) + log p(y | z = k, θ)$.

    + Add `log_sum_exp(lp)` to the log density: `target +=` in Stan,
      `@addlogprob!` in Turing.

    + Get $z$ back with `softmax(lp)` in every draw, and average over the draws.

    + Check the chains as usual, and order the parameters of a mixture.

    #v(0.5em)

    The marginal $log p(y_n | θ)$ is also the pointwise log likelihood that
    model comparison needs: the next lecture.
  ]
]
