#import "@preview/polylux:0.4.0": *
#import "theme.typ": *
#import "utils.typ": *
#import "@preview/cetz:0.5.2": canvas; #import "@preview/cetz-plot:0.1.4": plot

#new-section-slide("Sparse Regression")

#slide(title: "Recommended References")[
  - #cite(<gelman2020regression>, form: "prose") - Chapter 12, Section 12.7: Models
    for regression coefficients

  - Horseshoe Prior: #cite(<carvalho2009handling>, form: "prose")
  - Horseshoe+ Prior: #cite(<bhadra2015horseshoe>, form: "prose")
  - Regularized Horseshoe Prior: #cite(<piironen2017horseshoe>, form: "prose")
  - R2-D2 Prior: #cite(<zhang2022bayesian>, form: "prose")
  - Betancourt's Case study on Sparsity: #cite(<betancourtSparsityBlues2021>, form: "prose")
]

#focus-slide(background: julia-purple)[
  #align(center)[#image("images/memes/horseshoe.jpg")]
]

#slide(title: [What is Sparsity?])[
  #v(2em)

  Sparsity is a concept frequently encountered in statistics, signal processing,
  and machine learning, which refers to situations where the vast majority of
  elements in a dataset or a vector are zero or close to zero.
]

#slide(title: [How to Handle Sparsity?])[
  Almost all techniques deal with some sort of *variable selection*, instead of
  altering data.

  #v(2em)

  This makes sense from a Bayesian perspective, as data is *information*, and we
  don't want to throw information away.
]

#slide(title: [Frequentist Approach])[
  The frequentist approach deals with sparse regression by staying in the
  "optimization" context but adding a *constraint* on the size of the
  coefficients #footnote[
    this is called *LASSO* (least absolute shrinkage and selection operator) from #cite(<tibshirani1996regression>, form: "prose")\; mixing $L_1$ and $L_2$ penalties gives the *elastic net* #cite(<zou2005regularization>, form: "prose").
  ]:

  $
    min_(α, bold(β)) {sum_(i=1)^N (y_i - α - bold(x)_i^T bold(β))^2}
    quad "subject to" quad || bold(β) ||_1 <= t
  $

  Here $|| dot ||_1$ is the $L_1$-norm (replacing it with the squared $L_2$-norm,
  $|| bold(β) ||_2^2 <= t$, gives ridge regression). The equivalent *Lagrangian*
  (penalized) form adds the penalty $λ || bold(β) ||_1$ to the sum of squares
  instead.
]

#slide(title: [Variable Selection Techniques])[
  #v(4em)

  - *discrete mixtures*: _spike-and-slab_ prior

  - *shrinkage priors*: _Laplace_ prior and _horseshoe_ prior @carvalho2009handling
]

#slide(title: [Discrete Mixtures -- Spike-and-Slab Prior])[
  #text(size: 16pt)[
    Mixture of two distributions—one that is concentrated at zero (the "spike") and
    one with a much wider spread (the
    "slab"). This prior indicates that we believe most coefficients in our model are
    likely to be zero (or close to zero), but we allow the possibility that some are
    not.

    Here is the Gaussian case:

    $
      β_i | λ_i, c & tilde "Normal"(0, sqrt(λ_i^2 c^2)) \
               λ_i & tilde "Bernoulli"(p)
    $

    where:

    - $c$: _slab_ width
    - $p$: prior inclusion probability; encodes the prior information about the
      sparsity of the coefficient vector $bold(β)$
    - $λ_i ∈ {0, 1}$: whether the coefficient $β_i$ is exactly zero (spike, $λ_i = 0$)
      or nonzero (slab, $λ_i = 1$)
  ]
]

#slide(title: [Discrete Mixtures -- Spike-and-Slab Prior])[
  #side-by-side[
    #align(center)[
      #figure(
        {
          canvas(
            length: 0.75cm,
            {
              plot.plot(
                size: (16, 9),
                x-label: none,
                y-label: "PDF",
                x-tick-step: 1,
                y-tick-step: 0.1,
                x-min: -4,
                x-max: 4,
                y-max: 0.5,
                y-min: 0,
                {
                  plot.add(
                    domain: (-4, 4),
                    samples: 200,
                    style: (stroke: (paint: julia-purple, thickness: 2pt)),
                    x => hs(x, 1, 0.05),
                  )
                },
              )
            },
          )
        },
        caption: [$c = 1, λ ≈ 0$ (spike drawn as $"Normal"(0, 0.05)$, truncated)],
        numbering: none,
      )
    ]
  ][
    #align(center)[
      #figure(
        {
          canvas(
            length: 0.75cm,
            {
              plot.plot(
                size: (16, 9),
                x-label: none,
                y-label: "PDF",
                x-tick-step: 1,
                y-tick-step: 0.1,
                x-min: -4,
                x-max: 4,
                y-max: 0.5,
                y-min: 0,
                {
                  plot.add(
                    domain: (-4, 4),
                    samples: 200,
                    style: (stroke: (paint: julia-purple, thickness: 2pt)),
                    x => hs(x, 1, 1),
                  )
                },
              )
            },
          )
        },
        caption: [$c = 1, λ = 1$],
        numbering: none,
      )
    ]
  ]
]

#slide(title: [Shrinkage Priors -- Laplace Prior])[
  The Laplace distribution is a continuous probability distribution named after
  Pierre-Simon Laplace. It is also known as the double exponential distribution.

  It has parameters:

  - $μ$: location parameter
  - $b$: scale parameter

  The PDF is:

  $
    "Laplace"(μ, b) = 1 / (2b) e^(-((| x - μ |) / b))
  $

  It is a symmetrical exponential decay around $μ$ with scale governed by $b$.
]

#slide(title: [Shrinkage Priors -- Laplace Prior])[
  #align(center)[
    #figure(
      {
        canvas(
          length: 0.9cm,
          {
            plot.plot(
              size: (16, 9),
              x-label: none,
              y-label: "PDF",
              x-tick-step: 1,
              y-tick-step: 0.1,
              x-min: -4,
              x-max: 4,
              y-max: 0.55,
              y-min: 0,
              {
                plot.add(
                  domain: (-4, 4),
                  samples: 200,
                  style: (stroke: (paint: julia-purple, thickness: 2pt)),
                  x => laplace(x, 1),
                )
              },
            )
          },
        )
      },
      caption: [$μ = 0, b = 1$],
      numbering: none,
    )
  ]
]

#slide(title: [Shrinkage Priors -- Horseshoe Prior])[
  #text(size: 17pt)[
    The horseshoe prior @carvalho2009handling assumes that each coefficient
    $β_i$ is conditionally independent with density
    $P_("HS")(β_i | τ )$, where $P_("HS")$
    can be represented as a scale mixture of Gaussians:

    $
      β_i | λ_i, τ & tilde "Normal"(0, sqrt(λ_i^2 τ^2)) \
               λ_i & tilde "Cauchy"^+ (0, 1) \
                 τ & tilde "Cauchy"^+(0, 1)
    $

    where:
    - $τ$: _global_ shrinkage parameter
    - $λ_i$: _local_ shrinkage parameter
    - $"Cauchy"^+$ is the half-Cauchy distribution for the standard deviation $λ_i$

    Note that it is similar to the spike-and-slab, but the discrete mixture becomes
    a "continuous" mixture with the $"Cauchy"^+$.
  ]
]

#slide(title: [Shrinkage Priors -- Horseshoe Prior])[
  #align(center)[
    #text(size: 16pt)[
      Marginal density of $β_i$ with $λ_i$ integrated out and $τ = 1$, next to a
      $"Laplace"(0, 1)$ and a $"Cauchy"(0, 1)$.
    ]
  ]

  #side-by-side[
    #align(center)[
      #figure(
        {
          canvas(
            length: 0.75cm,
            {
              plot.plot(
                size: (16, 7.5),
                x-label: $β_i$,
                y-label: "PDF",
                x-tick-step: 1,
                y-tick-step: 0.1,
                x-min: -4,
                x-max: 4,
                y-max: 0.8,
                y-min: 0,
                legend: "inner-north-east",
                {
                  plot.add(
                    domain: (-4, 4),
                    samples: 400,
                    style: (stroke: (paint: julia-purple, thickness: 2pt)),
                    label: [Horseshoe],
                    x => horseshoe(x, 1),
                  )
                  plot.add(
                    domain: (-4, 4),
                    samples: 400,
                    style: (stroke: (paint: julia-blue, thickness: 2pt)),
                    label: [Laplace],
                    x => laplace(x, 1),
                  )
                  plot.add(
                    domain: (-4, 4),
                    samples: 400,
                    style: (stroke: (paint: julia-green, thickness: 2pt)),
                    label: [Cauchy],
                    x => cauchy(x, 0, 1),
                  )
                },
              )
            },
          )
        },
        caption: [Around zero: an infinite spike],
        numbering: none,
      )
    ]
  ][
    #align(center)[
      #figure(
        {
          canvas(
            length: 0.75cm,
            {
              plot.plot(
                size: (16, 7.5),
                x-label: $β_i$,
                y-label: "PDF",
                x-tick-step: 1,
                y-tick-step: 0.01,
                x-min: 3,
                x-max: 8,
                y-max: 0.04,
                y-min: 0,
                legend: "inner-north-east",
                {
                  plot.add(
                    domain: (3, 8),
                    samples: 400,
                    style: (stroke: (paint: julia-purple, thickness: 2pt)),
                    label: [Horseshoe],
                    x => horseshoe(x, 1),
                  )
                  plot.add(
                    domain: (3, 8),
                    samples: 400,
                    style: (stroke: (paint: julia-blue, thickness: 2pt)),
                    label: [Laplace],
                    x => laplace(x, 1),
                  )
                  plot.add(
                    domain: (3, 8),
                    samples: 400,
                    style: (stroke: (paint: julia-green, thickness: 2pt)),
                    label: [Cauchy],
                    x => cauchy(x, 0, 1),
                  )
                },
              )
            },
          )
        },
        caption: [Tails: Cauchy-like],
        numbering: none,
      )
    ]
  ]

]

#slide(title: [Discrete Mixtures versus Shrinkage Priors])[
  *Discrete mixtures* offer the correct representation of sparse problems
  @carvalho2009handling by placing positive prior probability on
  $β_i = 0$ (regression coefficient), but pose several difficulties: mostly
  computational due to the *non-continuous nature*.

  #v(2em)

  *Shrinkage priors*, despite not having the best representation of sparsity, can
  be very attractive computationally: again due to the *continuous property*.
]

#slide(title: [Horseshoe versus Laplace])[
  #text(size: 17pt)[
    The advantages of the Horseshoe prior over the Laplace prior are primarily:

    - *shrinkage*: The Horseshoe prior has heavy, Cauchy-like (polynomial) tails and an infinite
      spike at zero. Parameters estimated under the Horseshoe prior can be shrunken
      towards zero more aggressively than under the Laplace prior, promoting sparsity
      without sacrificing the ability to detect true non-zero signals.
    - *signal* detection: Due to its heavy tails, the Horseshoe prior does not overly
      penalize large values, which allows significant effects to stand out even in the
      presence of many small or zero effects.
    - *uncertainty* quantification: With its heavy-tailed nature, the Horseshoe prior
      better captures uncertainty in parameter estimates, especially when the truth is
      close to zero.
    - *regularization*: In high-dimensional settings where the number of predictors
      can exceed the number of observations, the Horseshoe prior acts as a strong
      regularizer, automatically adapting to the underlying sparsity level with few
      tuning parameters (the global scale $τ$ still needs a prior).
  ]
]

#slide(title: [Effective Shrinkage Comparison])[
  To compare the shrinkage effects of these priors directly, consider the
  normal-means model $y_i | β_i tilde "Normal"(β_i, σ^2)$ with $σ^2 = τ^2 = 1$,
  and define $κ_i = 1 / (1 + λ_i^2)$.

  #v(1em)

  Then $κ_i$ is a random shrinkage coefficient, and can be interpreted as the
  amount of weight that the posterior mean for
  $β_i$ places on $0$ once the data $bold(y)$ have been observed:

  #v(1em)

  $
    op(E)(β_i | y_i, λ_i^2) =
    (λ_i^2) / (1 + λ_i^2) y_i +
    1 / (1 + λ_i^2) 0 =
    (1 - κ_i) y_i
  $
]

#slide(
  title: [Effective Shrinkage Comparison #footnote[spike-and-slab with $p = 1 / 2$
      would be very similar to Horseshoe but with discontinuities.]],
)[
  #side-by-side[
    #align(center)[
      #figure(
        {
          canvas(
            length: 0.75cm,
            {
              plot.plot(
                size: (16, 8),
                x-label: $κ_i$,
                y-label: "PDF",
                x-tick-step: 1,
                y-tick-step: 0.5,
                x-min: 0,
                x-max: 1,
                y-max: 2,
                y-min: 0,
                {
                  plot.add(
                    domain: (0.01, 0.99),
                    samples: 200,
                    style: (stroke: (paint: julia-purple, thickness: 2pt)),
                    x => beta(x, 0.5, 0.5),
                  )
                },
              )
            },
          )
        },
        caption: [Horseshoe],
        numbering: none,
      )
    ]
  ][
    #align(center)[
      #figure(
        {
          canvas(
            length: 0.75cm,
            {
              plot.plot(
                size: (16, 8),
                x-label: $κ_i$,
                y-label: "PDF",
                x-tick-step: 1,
                y-tick-step: 0.5,
                x-min: 0,
                x-max: 1,
                y-max: 2,
                y-min: 0,
                {
                  plot.add(
                    domain: (0.01, 0.99),
                    samples: 200,
                    style: (stroke: (paint: julia-purple, thickness: 2pt)),
                    x => shrinkagelaplace(x, 1 / 2),
                  )
                },
              )
            },
          )
        },
        caption: [Laplace],
        numbering: none,
      )
    ]
  ]
]

#slide(title: [Shrinkage Priors -- Horseshoe+])[
  #text(size: 15pt)[
    Natural extension from the Horseshoe that has improved performance with highly
    sparse data @bhadra2015horseshoe.

    Just introduce a new half-Cauchy mixing variable $η_i$ in the Horseshoe:

    $
      β_i | λ_i, η_i, τ & tilde "Normal"(0, λ_i) \
           λ_i | η_i, τ & tilde "Cauchy"^+(0, τ η_i) \
                    η_i & tilde "Cauchy"^+ (0, 1) \
                      τ & tilde "Cauchy"^+(0, 1 / K)
    $

    where:

    - $τ$: _global_ shrinkage parameter
    - $λ_i$: _local_ shrinkage parameter
    - $η_i$: additional _local_ shrinkage parameter
    - $"Cauchy"^+$ is the half-Cauchy distribution; $λ_i$ is the standard deviation of $β_i$ and $τ η_i$ is the scale of $λ_i$
    - $K$: number of coefficients
  ]
]

#slide(title: [Shrinkage Priors -- Regularized Horseshoe])[
  The Horseshoe and Horseshoe+ guarantee that the strong signals will not be
  overshrunk. However, this property can also be harmful, especially when the
  parameters are weakly identified.

  #v(2em)

  The solution, Regularized Horseshoe @piironen2017horseshoe (also known as the "Finnish
  Horseshoe"), is able to control the amount of shrinkage for the largest
  coefficients.
]

#slide(title: [Shrinkage Priors -- Regularized Horseshoe])[
  #text(size: 13pt)[
    $
      β_i | λ_i, τ, c & tilde "Normal" (0, sqrt(τ^2 tilde(λ_i)^2)) \
         tilde(λ_i)^2 & = (c^2 λ_i^2) / (c^2 + τ^2 λ_i^2) \
                  λ_i & tilde "Cauchy"^+(0, 1) \
                  c^2 & tilde "Inverse-Gamma"(ν slash 2, ν s^2 slash 2) \
                    τ & tilde "Cauchy"^+(0, τ_0 σ)
    $

    where:

    - $τ$: _global_ shrinkage parameter
    - $λ_i$: _local_ shrinkage parameter; $"Cauchy"^+$ is the half-Cauchy distribution for the standard deviation $λ_i$
    - $c > 0$: regularization constant; $s$: slab scale, $ν$: slab degrees of freedom (the example models use $s = 2$ and $ν = 4$)
    - $τ_0$: (dimensionless) global scale; #cite(<piironen2017horseshoe>, form: "prose") suggest $τ_0 = p_0/((K - p_0) sqrt(N))$ with $p_0$ the prior guess of the number of non-zero coefficients (the example models use $p_0 = 5$: with $K = 20$ and $N = 100$, $τ_0 ≈ 0.033$)

    Note that when $τ^2 λ_i^2 << c^2$ (coefficient $β_i ≈ 0$), then $tilde(λ_i)^2 → λ_i^2$;
    and when $τ^2 λ_i^2 >> c^2$ (coefficient $β_i$ far from $0$), then $tilde(λ_i)^2 → (c^2) / (τ^2)$ and $β_i$ prior
    approaches $"Normal"(0,c)$.
  ]
]

#slide(
  title: [Shrinkage Priors -- R2-D2],
)[
  Still, we can do better. The *R2-D2* #footnote[
    $R^2$-induced Dirichlet Decomposition
  ] prior @zhang2022bayesian can achieve both heavy tails and high
  concentration around zero:

  - tails at least as heavy as the Cauchy's, with
    $b = (1 - μ_(R^2)) φ_(R^2) <= 1 / 2$
  - an infinite spike at zero, with a small Dirichlet concentration
    $a_π < 1 / 2$

  #v(1em)

  The idea is, instead of specifying a prior on $bold(β)$, to construct a prior
  on the coefficient of determination#footnote[square of the correlation
    coefficient between the dependent variable and its modeled expectation.]
  $R^2$. Then
  using that prior to "distribute" throughout the $bold(β)$. ]

#slide(title: [Shrinkage Priors -- R2-D2])[
  #text(size: 14pt)[
    $
      R^2 &tilde "Beta"(μ_(R^2) φ_(R^2), (1 - μ_(R^2)) φ_(R^2)) \
      bold(φ) &tilde "Dirichlet"(a_π, dots, a_π) \
      τ^2 &= σ^2 (R^2) / (1 - R^2) \
      bold(β) &= bold(z) ⊙ sqrt(bold(φ) τ^2), quad bold(z) tilde "Normal"(bold(0), bold(I))
    $

    where (assuming standardized predictors $bold(X)$ and using the Gaussian-kernel
    form of R2-D2):

    - $τ$: _global_ shrinkage parameter
    - $bold(φ)$: proportion of total explained variance allocated to each covariate,
      acting as the _local_ shrinkage parameter
    - $a_π$: Dirichlet concentration (smaller values induce stronger sparsity; $1$ is uniform on the simplex), e.g. $0.2$
    - $μ_(R^2)$ is the prior mean of $R^2$, e.g. $1 / 2$
    - $φ_(R^2)$ is the prior precision of $R^2$, e.g. $1$ (so that $b = 1 / 2$)
    - $bold(z)$ is a vector of independent standard Gaussians
  ]
]
