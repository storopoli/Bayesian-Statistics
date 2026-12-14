#import "@preview/polylux:0.4.0": *
#import "theme.typ": *
#import "utils.typ": *
#import "@preview/cetz:0.5.2": canvas; #import "@preview/cetz-plot:0.1.4": plot

#new-section-slide("Linear Regression")

#slide(title: "Recommended References")[
  - #cite(<gelman2013bayesian>, form: "prose"):
    - Chapter 14: Introduction to regression models
    - Chapter 16: Generalized linear models

  - #cite(<mcelreath2020statistical>, form: "prose") - Chapter 4: Geocentric Models

  - #cite(<gelman2020regression>, form: "prose"):
    - Chapter 7: Linear regression with a single predictor
    - Chapter 8: Fitting regression models
    - Chapter 10: Linear regression with multiple predictors
]

#focus-slide(background: julia-purple)[
  #align(center)[#image("images/memes/linear_regression.jpg")]
]

#slide(title: "What is Linear Regression?")[
  #let data_scatter = (
    (0.5, 0.7),
    (1, 0.7),
    (2, 2.4),
    (3, 2.6),
    (4, 4.6),
    (5, 4.2),
  )
  #let data_graph = ((0, 0), (1, 1), (2, 2), (3, 3), (4, 4), (5, 5))
  #align(center)[
    #canvas(
      length: 0.9cm,
      {
        plot.plot(
          size: (12, 9),
          x-label: none,
          y-label: none,
          x-tick-step: 1,
          y-tick-step: 1,
          x-min: 0,
          x-max: 5,
          y-min: 0,
          y-max: 5,
          {
            plot.add(data_graph, style: (stroke: 2pt + julia-blue))
            plot.add(
              data_scatter,
              mark: "square",
              mark-size: 0.15,
              style: (stroke: none),
              mark-style: (fill: black, stroke: black),
            )
          },
        )
      },
    )
  ]
]

#slide(title: "What is Linear Regression?")[
  The idea here is to model a dependent variable as a linear combination of
  independent variables.

  $ bold(y) = α + bold(X) bold(β) + ε $

  where:

  - $bold(y)$ -- dependent variable
  - $α$ -- intercept (also called as constant)
  - $bold(β)$ -- coefficient vector
  - $bold(X)$ -- data matrix
  - $ε$ -- model error
]

#focus-slide(background: julia-purple)[
  #align(center)[#image("images/memes/assumptions.jpg")]
]

#slide(title: "Linear Regression Assumptions")[
  #v(1em)

  - model error $ε$ is independent of $bold(X)$.

  - Dependent variable $bold(y)$ is continuous, unbounded, and, more importantly,
    "metric"-scaled, i.e. *equidistant*.

    - e.g. the increase from $1$ to $2$ is the same from $3$ to $4$. Generally
      violated when $bold(y)$ is ordinal-scaled.

  - Model errors $ε$ are I.I.D #footnote[independent and identically distributed.]:
    given $bold(X)$, the observations are independent and share the same $σ$.
]

#slide(title: "Linear Regression Specification")[
  To estimate the intercept $α$ and coefficients $bold(β)$
  we use a Gaussian/normal likelihood function. Mathematically speaking, Bayesian
  linear regression is:

  #v(2em)

  $
    bold(y) & tilde "Normal"(α + bold(X) bold(β), σ) \
          α & tilde "Normal"(μ_α, σ_α) \
    bold(β) & tilde "Normal"(μ_bold(β), σ_bold(β)) \
          σ & tilde "Exponential"(λ_σ)
  $

  #v(1em)

  The code of this course uses $"Student"(ν = 3, 0, 2.5)$ for $α$ and $bold(β)$,
  and $"Exponential"(1)$ for $σ$.
]

#slide(title: "Linear Regression Specification")[
  What we are missing is the prior probabilities for the model's parameters:

  #v(2em)

  - Prior Distribution for $α$ --
    Knowledge that we have about the model's intercept.

  - Prior Distribution for $bold(β)$ --
    Knowledge that we have about the model's independent variable coefficients.

  - Prior Distribution for $σ$ --
    Knowledge that we have about the model's error.
]

#slide(title: "Good Candidates for Prior Distributions")[
  First, center ($μ = 0$) and standardize ($σ = 1$) the independent variables.

  #v(2em)

  - $α$ -- either a normal or student-$t$ ($ν = 3$), with mean as $μ_bold(y)$
    and standard deviation as $2.5 dot σ_bold(y)$
    (also you can use the median and median absolute deviation).

  - $bold(β)$ -- either a normal or student-$t$ ($ν = 3$), with mean $0$ and
    scale $2.5 dot σ_bold(y)$ ($2.5$ if $bold(y)$ is also standardized).

  - $σ$ -- anything that is long-tailed (mass towards lower values) and restrained
    to positive values only. Exponential is a good candidate.
]

#slide(title: "Posterior Computation")[
  Our aim is to *find the posterior distribution of the model's parameters of
  interest* ($α$ and $bold(β)$) by computing the full posterior distribution of:

  #v(3em)

  $ P(bold(θ) | bold(y)) = P(α, bold(β), σ | bold(y)) $
]
