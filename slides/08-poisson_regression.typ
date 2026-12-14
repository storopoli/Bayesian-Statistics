#import "@preview/polylux:0.4.0": *
#import "theme.typ": *
#import "utils.typ": *
#import "@preview/cetz:0.5.2": canvas; #import "@preview/cetz-plot:0.1.4": plot

#new-section-slide("Poisson Regression")

#slide(title: "Recommended References")[
  - #cite(<gelman2013bayesian>, form: "prose") - Chapter 16: Generalized linear
    models

  - #cite(<mcelreath2020statistical>, form: "prose"):
    - Chapter 10: Big Entropy and the Generalized Linear Model
    - Chapter 11, Section 11.2: Poisson regression

  - #cite(<gelman2020regression>, form: "prose") - Chapter 15, Section 15.2: Poisson
    and negative binomial regression
]

#focus-slide(background: julia-purple)[
  #align(center)[#image("images/memes/poisson-distribution.jpg")]
]

#slide(title: [Count Data])[
  #v(3em)

  Poisson regression is used when our dependent variable can only take *non-negative integer
  values*, usually in the context of *count data*.

  #v(2em)

  The Poisson distribution has a single parameter $λ$, which is both its *mean
  and its variance*. Poisson regression thus assumes that the variance of
  $bold(y)$ grows with its expected value.
]

#slide(title: [What is Poisson Regression?])[
  Poisson regression behaves exactly like a linear model: it makes a prediction by
  simply computing a weighted sum of the independent variables $bold(X)$ with the
  estimated coefficients $bold(β)$.

  But, different from linear regression, it outputs the *natural log* of the
  expected value of $bold(y)$, $λ$:

  $
    log(λ) = α + β_1 x_1 + β_2 x_2 + dots + β_k x_k
  $

  which is the same as:

  $
    λ = e^((α + β_1 x_1 + β_2 x_2 + dots + β_k x_k))
  $
]

#slide(title: [Exponential Function])[
  #align(center)[
    #canvas(
      length: 0.9cm,
      {
        plot.plot(
          size: (16, 9),
          x-label: $x$,
          y-label: $e^x$,
          x-tick-step: 1,
          y-tick-step: 20,
          y-min: -0.01,
          {
            plot.add(
              domain: (-1, 5),
              samples: 200,
              x => calc.exp(x),
            )
          },
        )
      },
    )
  ]
]

#slide(title: [Comparison with Linear Regression])[
  Linear regression has the following mathematical expression:

  $
    "linear" = α + β_1 x_1 + β_2 x_2 + dots + β_k x_k
  $
  where:

  - $α$ -- intercept.
  - $bold(β) = β_1, β_2, dots, β_k$ -- independent variables' $x_1, x_2, dots, x_k$ coefficients.
  - $k$ -- number of independent variables.

  If you implement a small mathematical transformation, you'll have *Poisson
  regression*:

  - $λ = e^("linear") = e^(α + β_1 x_1 + β_2 x_2 + dots + β_k x_k)$, i.e. $log(λ) = "linear"$
]

#slide(title: [Poisson Regression Specification])[
  We can use Poisson regression if the dependent variable
  $bold(y)$ has count data, i.e.,
  $bold(y)$ only takes non-negative integer values.

  *Poisson likelihood function* uses an intercept $α$ and coefficients $bold(β)$,
  however these are "exponentiated" ($e^x$):

  $
    bold(y) & tilde "Poisson"(e^((α + bold(X) bold(β)))) \
          α & tilde "Normal"(μ_α, σ_α) \
    bold(β) & tilde "Normal"(μ_(bold(β)), σ_(bold(β)))
  $

  The code of this course uses $"Student"(ν = 3, 0, 2.5)$ for $α$ and $bold(β)$.
]

#slide(title: [Interpreting the Coefficients])[
  When we see the Poisson regression specification, we realize that the
  coefficient interpretation requires a transformation. What we need to do is undo
  the logarithm transformation:

  $
    log^(-1)(x) = e^x
  $

  So, we need to "exponentiate" the values of $α$ and $bold(β)$:

  $
    E(bold(y) | bold(X)) & = e^((α + bold(X) bold(β))) \
    & = e^(α) dot e^(x_1 β_1) dot e^(x_2 β_2) dot dots dot e^(x_k β_k)
  $
]

#slide(title: [Interpreting the Coefficients])[
  Finally, notice that, when transformed, the expected value of our dependent variable is no longer a "weighted
  sum of an intercept and independent variables":

  #v(1em)

  $
    E(bold(y) | bold(X)) & = e^((α + bold(X) bold(β))) \
    & = e^(α) dot e^(x_1 β_1) dot e^(x_2 β_2) dot dots dot e^(x_k β_k)
  $

  #v(1em)

  It becomes a *"weighted product"*. $e^(β_j)$ is a rate ratio: the
  multiplicative change in the expected count for a one-unit increase in $x_j$
  (one standard deviation, if $x_j$ was standardized), holding the other
  variables fixed.
]

#slide(title: [Exposure])[
  Counts often come from units observed for different lengths of time, areas or
  population sizes: their *exposure* $u_i$.

  #v(1em)

  The usual model then describes the *rate* $λ_i \/ u_i$, by adding $log(u_i)$
  as an *offset*, a predictor whose coefficient is fixed at $1$:

  $
    log(λ_i) = log(u_i) + α + bold(X)_i bold(β)
  $

  To keep the code simple, the example of this course does not use an offset: the
  exposure enters as one more standardized predictor.
]

