#import "@preview/polylux:0.4.0": *
#import "theme.typ": *
#import "utils.typ": *
#import "@preview/cetz:0.5.2": canvas; #import "@preview/cetz-plot:0.1.4": plot

#new-section-slide("Robust Regression")

#slide(title: "Recommended References")[
  - #cite(<gelman2013bayesian>, form: "prose") - Chapter 17: Models for robust
    inference

  - #cite(<mcelreath2020statistical>, form: "prose") - Chapter 12: Monsters and
    Mixtures

  - #cite(<gelman2020regression>, form: "prose"):
    - Chapter 15, Section 15.6: Robust regression using the t model
    - Chapter 15, Section 15.8: Going beyond generalized linear models
]

#focus-slide(background: julia-purple)[
  #align(center)[#image("images/memes/not_normal_transparent.png")]
]

#slide(title: [Robust Models])[
  Almost always data from real world are really strange.

  #v(1em)

  For the sake of convenience, we use simple models. But always ask yourself. How
  many ways might the posterior inference depend on the following:

  #v(1em)

  - extreme observations (outliers)?
  - unrealistic model assumptions?
]

#slide(title: [Outliers])[
  #v(2em)

  Models based on the *normal distribution are notoriously "non-robust" against
  outliers*, in the sense that a *single observation can greatly affect the
  inference of all model's parameters*, even those that have a shallow relationship
  with it.
]

#slide(title: [Overdispersion])[
  Overdispersion and underdispersion #footnote[
    rarer to find in the real world.
  ]
  refer to data that have more or less variation than expected under a
  probability model @gelman2020regression.

  #v(2em)

  For each of the GLMs we covered (binomial, Poisson), there is a *natural extension* in which
  *a single parameter* is added to allow for overdispersion @gelman2013bayesian.
]

#slide(title: [Overdispersion Example])[
  Suppose you are analyzing data from car accidents. The model we generally use in
  this type of phenomena is *Poisson regression*.

  #v(1em)

  Poisson distribution has the same parameter for both the mean and variance: the
  rate parameter $λ$.

  #v(1em)

  Hence, if you find a higher variability than expected under the Poisson
  likelihood function allows, then probably you won't be able to model properly
  the desired phenomena.
]

#slide(title: [Student's $t$ instead of Normal])[
  Student's $t$ distribution has *wider #footnote[or "fatter".] tails* than the
  Normal distribution.

  #v(1em)

  This makes it a good candidate to *fit outliers without instabilities in the
  parameters' inference*.

  #v(1em)

  From the Bayesian viewpoint, there is nothing special or magical in the
  Gaussian/Normal likelihood.

  It is just another distribution specified in a statistical model. We can make
  our model robust by using the Student's $t$ distribution as a likelihood
  function.
]

#slide(title: [Student's $t$ instead of Normal])[
  #align(center)[
    #canvas(
      length: 0.9cm,
      {
        plot.plot(
          size: (16, 9),
          x-label: none,
          y-label: "PDF",
          x-tick-step: 1,
          y-tick-step: 0.1,
          y-min: -0.01,
          y-max: 0.52,
          legend: "inner-north-east",
          {
            plot.add(
              domain: (-4, 4),
              samples: 200,
              label: [Normal],
              x => gaussian(x, 0, 1),
            )
            plot.add(
              domain: (-4, 4),
              samples: 200,
              label: [Student's $t$ with $ν = 3$],
              x => student(x, 3),
            )
          },
        )
      },
    )
  ]
]

#slide(title: [Student's $t$ instead of Normal])[
  #text(size: 16pt)[
    By using a Student's $t$ distribution instead of the Normal distribution as
    likelihood functions, the model's errors $ε$ do _not_ follow a Normal
    distribution, but a Student's $t$ distribution:

    $
      bold(y) & tilde "Student"(ν, α + bold(X) bold(β), σ) \
            α & tilde "Student"(3, 0, 2.5), quad bold(β) tilde "Student"(3, 0, 2.5) \
            ν & tilde "Log-Normal"(2, 1) \
            σ & tilde "Exponential"(1)
    $

    Note that we are including an extra parameter $ν$, which represents the
    Student's $t$ distribution degrees of freedom, to be estimated by the model
    @gelman2013bayesian.
    This controls how wide or narrow the "tails" of the distribution will be:
    small $ν$ means heavy tails, and as $ν -> oo$ we recover the Normal. A
    heavy-tailed, positive-only prior is advised.

    The errors' variance is $σ^2 ν \/ (ν - 2)$ for $ν > 2$ and infinite for
    $ν <= 2$ (the mean is undefined for $ν <= 1$): $σ$ is a scale, no longer the
    errors' standard deviation.
  ]
]

#slide(title: [Beta-Binomial instead of the Binomial])[
  The binomial distribution has a practical limitation that we only have one free
  parameter to estimate #footnote[since $n$ already comes from data.] ($p$). This
  implies that the *variance is determined by the mean*. Hence, the binomial
  distribution *cannot* tolerate overdispersion.

  #v(1em)

  A robust alternative is the *beta-binomial distribution*, which, as the name
  suggests, is a *beta mixture of binomial distributions*. Most importantly, it
  *decouples the variance from being fixed by the mean*, making it *robust
  against overdispersion*.
]

#slide(title: [Beta-Binomial instead of Binomial])[
  The *beta-binomial distribution* is a binomial distribution whose probability
  of success $θ$ is not fixed: each observation draws its own
  $θ tilde "Beta"(a, b)$.

  #v(1em)

  Generally, we reparameterize the beta with its mean $p$ and a precision $φ$,
  #box($"Beta"(p φ, (1 - p) φ)$), so that $p$ is the *expected* probability of
  success and $φ$ controls how much $θ$ varies around it:
  $"Var"(y) = n p (1 - p) (1 + (n - 1) / (φ + 1))$.

  #v(1em)

  As $φ -> oo$ the beta-binomial converges to the binomial; small values of $φ$
  mean strong overdispersion: $φ$ is the reciprocal of the overdispersion.
]

#slide(title: [Beta-Binomial instead of Binomial])[
  #text(size: 16pt)[
    $
      bold(y) & tilde "Beta-Binomial"(n, p, φ) \
      p & = "logistic"(α + bold(X) bold(β)) quad "or" quad Φ(α + bold(X) bold(β)) \
      α & tilde "Student"(3, 0, 2.5) \
      bold(β) & tilde "Student"(3, 0, 2.5) \
      φ & tilde "Exponential"(1)
    $

    #v(1em)

    It is also proper to include the precision $φ$ as an additional parameter to
    be estimated by the model @gelman2013bayesian @mcelreath2020statistical. A
    positive-only prior is advised.

    This needs *grouped* data, $y$ successes out of $n > 1$ trials: with binary
    data ($n = 1$) the variance is #box($p (1 - p)$) for every $φ$, the
    beta-binomial is exactly a Bernoulli, and $φ$ cannot be learned. Our example
    counts the cancer cases among the $n$ people of each age, alcohol and tobacco
    group of the _esoph_ data, with alcohol and tobacco as predictors: age is
    left out, and shows up as overdispersion.
  ]
]

#slide(title: [Student's $t$ instead of Logistic (Robit)])[
  #text(size: 14pt)[
    Also known as Robit #footnote[there is a great discussion between Gelman, Vehtari and Kurz at
      #link("https://discourse.mc-stan.org/t/robit-regression-not-robust/21245/")[
        Stan's Discourse
      ].] @gelman2013bayesian @gelman2020regression. A binary regression can be
    written with a *latent variable* $z$, the linear predictor plus an error $ε$:
    logistic errors give the logit, Normal the probit, Student's $t$ the robit:

    $
      y_i &= cases(0 & "if" z_i < 0, 1 & "if" z_i >= 0) \
      z_i &= α + bold(X)_i bold(β) + ε_i, quad ε_i tilde "Student"(ν, 0, sqrt((ν - 2) \/ ν)) \
      α &tilde "Student"(3, 0, 2.5), quad bold(β) tilde "Student"(3, 0, 2.5)
    $
    Equivalently $P(y_i = 1) = F_ν (α + bold(X)_i bold(β))$, the CDF of that
    unit-variance Student's $t$. We fix $ν = 4$ instead of estimating it: binary
    data say little about $ν$, so its prior (e.g. a gamma with shape $2$ and rate
    $0.1$, truncated at $ν > 2$) mostly comes back as the posterior, with slow
    sampling and divergences.

    The errors have variance $1$, as in the probit ($ν -> oo$); logistic errors
    have variance $π^2 \/ 3$. So the coefficients are about half those of the
    logistic regression: this is the scale, *not* robustness. A Student's $t$
    with $ν = 7$ and scale $1.5484$ is close to the logistic.
  ]
]

#slide(title: [Negative Binomial instead of Poisson])[
  This is the overdispersion example. The Poisson distribution uses a *single
  parameter for both its mean and variance*.

  #v(1em)

  Hence, if you find overdispersion, probably you'll need a robust alternative to
  Poisson. This is where the *negative binomial* comes in: its extra parameter
  $φ$ makes it *robust to overdispersion*.

  #v(1em)

  With mean $μ$ and precision $φ$ (the $(k, p)$ of the distributions lecture
  with $k = φ$ and #box($p = φ \/ (φ + μ)$)), $"Var"(y) = μ + μ^2 / φ$; as
  $φ -> oo$ it converges to the Poisson. $φ$ is also known as a "reciprocal
  dispersion" parameter, and we generally use a gamma distribution as its prior.
]

#slide(title: [Negative Binomial instead of Poisson])[
  $
    bold(y) & tilde "Negative Binomial"(e^((α + bold(X) bold(β))), φ) \
          φ & tilde "Gamma"(0.01, 0.01) \
          α & tilde "Student"(3, 0, 2.5) \
    bold(β) & tilde "Student"(3, 0, 2.5)
  $

  #v(2em)

  Here $e^((α + bold(X) bold(β)))$ is the mean of the negative binomial and $φ$
  its precision, to which we also give a diffuse, positive-only prior. Something
  like the
  $"Gamma"(0.01, 0.01)$ #footnote[
    shape and rate parameterization, as in Stan; the distributions lecture and
    Julia's Distributions.jl use shape and scale, so this is $"Gamma"(0.01, 100)$
    there.
  ] works.
]

#slide(title: [Zero-Inflated Negative Binomial instead of Poisson])[
  Even using a negative binomial likelihood, if you encounter acute
  overdispersion, especially when there are a lot of zeros in your data
  (zero-inflated), your model can still perform a bad fit to the data.

  #v(1em)

  Another suggestion is to use a zero-inflated negative binomial, i.e. a mixture
  of a point mass at zero and a negative binomial @mcelreath2020statistical.
]

#slide(title: [Zero-Inflated Negative Binomial instead of Poisson])[
  #text(size: 16pt)[
    Here, $S_i$ is a latent indicator taking value $1$ if the $i$th observation is a
    "structural zero" and $0$ if it comes from the negative binomial (which can
    also generate zeros):
    $
      y_i & cases(
              = 0 & "if" S_i = 1,
              tilde "Negative Binomial"(e^((α + bold(X)_i bold(β))), φ) & "if" S_i = 0,
            ) \
      S_i & tilde "Bernoulli"(γ) \
        α & tilde "Student"(3, 0, 2.5), quad bold(β) tilde "Student"(3, 0, 2.5) \
        φ & tilde "Gamma"(0.01, 0.01), quad γ tilde "Beta"(1, 1)
    $
    $γ$ is the zero-inflation probability, a single scalar, to which we give a uniform
    $"Beta"(1, 1)$ prior. It could also depend on covariates through a logistic
    regression, $γ_i = "logistic"(bold(X)_i bold(δ))$ with $bold(δ) tilde "Normal"(μ_bold(δ), σ_bold(δ))$.

    As before, the negative binomial is in mean and precision, and the gamma
    prior in shape and rate.
  ]
]

#slide(title: [Why Use Non-Robust Models?])[
  The *central limit theorem* tells us that the *normal distribution* is an
  appropriate model for data that arises as a *sum of independent components*.

  Even when they don't fully match the data-generating process, *simpler
  non-robust models are computationally efficient*.

  Finally, there's *Occam's razor*, also known as the *principle of parsimony*,
  which states the preference for simplicity in the scientific method.

  Of course, you must always guide the model choice in a *principled manner*,
  taking into account the underlying phenomena data generating process. And make
  sure to make *posterior predictive checks*.
]
