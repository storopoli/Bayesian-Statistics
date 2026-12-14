#import "@preview/polylux:0.4.0": *
#import "theme.typ": *
#import "utils.typ": *
#import "@preview/cetz:0.5.2": canvas; #import "@preview/cetz-plot:0.1.4": plot

#new-section-slide("Ordinal Regression")

#slide(title: "Recommended References")[
  - #cite(<gelman2013bayesian>, form: "prose") - Chapter 16: Generalized linear
    models, Section 16.6: Models for multivariate and multinomial responses

  - #cite(<mcelreath2020statistical>, form: "prose") - Chapter 12, Section 12.3:
    Ordered categorical outcomes

  - #cite(<gelman2020regression>, form: "prose") - Chapter 15, Section 15.5: Ordered
    and unordered categorical regression

  - #cite(<Burkner_Vuorre_2019>, form: "prose")

  - #cite(<Semenova_2019>, form: "prose")
]

#focus-slide(background: julia-purple)[
  #align(center)[#image("images/memes/categorical_data.jpg")]
]

#slide(title: [What is Ordinal Regression?])[
  #v(2em)

  *Ordinal regression* is a regression model for *discrete data* and, more
  specific, when the *values of the dependent variables have a "natural
  ordering"*.

  #v(2em)

  For example, opinion polls with its plausible ordered values from
  agree-disagree, or a patient perception of pain score.
]

#slide(title: [Why not just use Linear Regression?])[
  The main reason to not simply use linear regression with ordinal discrete
  outcomes is that the categories of the dependent variable might not be
  *equidistant*.

  #v(2em)

  This is an assumption in linear regression (and in almost all models that use "metric"
  dependent variables): the distance between, for example, $2$ and $3$ is the
  same as the distance between $1$ and $2$.

  #v(2em)

  This assumption can be *violated in an ordinal regression*.
]

#slide(title: [How to deal with an Ordinal Dependent Variable?])[
  #v(2em)

  Surprise! Plot twist!

  #v(2em)

  Another *non-linear transformation*.
]

#slide(title: [Cumulative Distribution Function -- CDF])[
  In the case of ordinal regression, first we need to transform the *dependent
  variable into a cumulative scale*

  #v(2em)

  For this, we use the cumulative distribution function (CDF):

  $ P(Y <= y) = sum^y_(i=y_"min") P(Y = i) $

  CDF is a *monotonically increasing function* that represents the *probability of
  a random variable* $Y$ *taking values less than or equal to a certain value*
  $y$
]

#slide(title: [Log-cumulative-odds])[
  #text(size: 18pt)[
    Still, this is not enough. We need to apply the *logit function onto the CDF*:

    $ op("logit")(x) = op("logistic")^(-1)(x) = ln(x / (1 -x)) $

    where $ln$ is the natural log function.

    The logit function is the inverse of the logistic function: it takes as input
    any value between $0$ and $1$ (e.g. a probability) and outputs an unconstrained
    real number which we call *logodds* #footnote[we have already seen it in logistic regression.].

    As the transformation is performed onto the CDF, we call the result as the CDF
    logodds or *log-cumulative-odds*.
  ]
]

#slide(title: [$K-1$ Intercepts])[
  What do we do with this *log-cumulative-odds*?

  It allows us to construct *different intercepts for all possible values of the
  ordinal dependent variable*. We create a *unique intercept for* $k ∈ {1, dots, K}$.

  #v(1em)

  Actually it is $k ∈ {1, dots, K-1}$. Notice that the maximum value of the CDF of $Y$ will
  always be $1$. Which translates to a log-cumulative-odds of $oo$, since $p = 1$:

  $ ln(p / (1-p)) = ln(1 / (1-1)) = ln(1 / 0) = +oo $

  Hence, we need only $K-1$ *intercepts for all* $K$ *possible values that*
  $Y$ *can take*.
]

#slide(title: [Violation of the Equidistant Assumption])[
  #v(3em)

  Since each intercept implies a different CDF value for each $k ∈ {1, dots, K-1}$, we can
  safely *violate the equidistant assumption* which is not valid in almost all
  ordinal variables.
]

#slide(title: [Cut Points])[
  The $K - 1$ intercepts are the *cut points*: one log-cumulative-odds for each
  $k ∈ {1, dots, K-1}$. We also need
  to *undo the cumulative nature of the $K - 1$ intercepts*. Firstly, we *convert
  the log-cumulative-odds back to a valid probability with the logistic
  function*:

  $ op("logit")^(-1)(x) = op("logistic")(x) = (1 / (1 + e^(-x))) $

  Then, finally, we remove the cumulative nature of the CDF by *subtracting from
  every cumulative probability $P(Y <= k)$ the one before it, $P(Y <= k - 1)$*:

  $ P(Y = k) = P(Y <= k) - P(Y <= k - 1) $
]

#slide(title: [Example - Probability Mass Function of an Ordinal Variable])[
  #align(center)[
    #let data = (
      (0.10, 1),
      (0.15, 2),
      (0.33, 3),
      (0.25, 4),
      (0.10, 5),
      (0.07, 6),
    )
    #canvas(
      length: 0.9cm,
      {
        plot.plot(
          size: (22, 9),
          x-label: "values",
          y-label: "PMF",
          x-tick-step: none,
          x-ticks: (1, 2, 3, 4, 5, 6),
          y-tick-step: 0.1,
          y-grid: true,
          x-min: 0,
          x-max: 7,
          y-min: 0,
          y-max: 0.46,
          {
            plot.add-bar(
              data.map(((y, x)) => (x, y)),
              bar-width: 0.7,
              style: (fill: julia-purple, stroke: black + 0.5pt),
            )
          },
        )
      },
    )
  ]
]

#slide(title: [Example - CDF versus log-cumulative-odds])[
  #side-by-side[
    #align(center)[
      #let data = (
        (0.10, 1),
        (0.25, 2),
        (0.58, 3),
        (0.83, 4),
        (0.93, 5),
        (1.00, 6),
      )
      #canvas(
        length: 0.9cm,
        {
          plot.plot(
            size: (10, 8.5),
            x-label: "values",
            y-label: "CDF",
            x-tick-step: none,
            x-ticks: (1, 2, 3, 4, 5, 6),
            y-tick-step: 0.1,
            y-grid: true,
            x-min: 0,
            x-max: 7,
            y-min: 0,
            y-max: 1.2,
            {
              plot.add-bar(
                data.map(((y, x)) => (x, y)),
                bar-width: 0.7,
                style: (fill: julia-purple, stroke: black + 0.5pt),
              )
            },
          )
        },
      )
    ]
  ][
    #align(center)[
      #let data = (
        (1, -2.19722),
        (2, -1.09861),
        (3, 0.322773),
        (4, 1.58563),
        (5, 2.58669),
        (6, 10.0),
      )
      #canvas(
        length: 0.9cm,
        {
          plot.plot(
            size: (10, 8.5),
            x-label: "values",
            y-label: "log-cumulative-odds",
            x-tick-step: none,
            x-ticks: (1, 2, 3, 4, 5, 6),
            y-tick-step: 1,
            y-grid: true,
            x-min: 0,
            x-max: 7,
            y-min: -3,
            y-max: 3,
            {
              // the last value (+oo) lies outside the y-axis range
              plot.add(
                data.filter(((x, y)) => y <= 3),
                mark: "square",
                mark-size: 0.15,
                style: (stroke: none),
                mark-style: (fill: black, stroke: black),
              )
            },
          )
        },
      )
      #text(size: 14pt)[(the last value is $+oo$)]
    ]
  ]
]

#slide(title: [Adding Coefficients $bold(β)$])[
  #v(3em)

  With the equidistant assumption solved with $K - 1$ intercepts, we can add
  coefficients to represent the independent variable's effects into our ordinal
  regression model.
]

#slide(title: [More Log-cumulative-odds])[
  We've transformed all intercepts into log-cumulative-odds so that we can add
  effects as weighted sums of the independent variables to our basal rates
  (intercepts).

  For every observation $i$ and every $k ∈ {1, dots, K-1}$, we calculate:

  $ φ_(i k) = c_k - η_i, quad η_i = sum_j β_j x_(i j) $

  where $c_k$ is the log-cumulative-odds for the $k ∈ {1, dots, K-1}$ cut points,
  $β_j$ is the coefficient for the $j$th independent variable $x_(i j)$ (the minus
  sign makes a positive $β_j$ shift probability towards higher categories) and
  $η_i$ is the linear predictor of observation $i$.

  Lastly, $φ_(i k)$ represents the log-cumulative-odds of $y_i <= k$.
]

#slide(title: [Matrix Notation])[
  This can become more elegant and computationally efficient if we use
  matrix/vector notation:

  $ bold(φ)_k = c_k - bold(η), quad bold(η) = bold(X) dot bold(β) $

  #v(2em)

  where $bold(φ)_k$ and $bold(η)$ are $N$-vectors (broadcasting the scalar cutpoint $c_k$),
  $bold(c)$ and $bold(β)$ #footnote[
    $e^(c_k)$ is the baseline cumulative odds of $y <= k$ (when $bold(X) = 0$);
    because of the minus sign, $e^(β_j)$ is the cumulative odds ratio for $y > k$
    (equivalently, $e^(-β_j)$ for $y <= k$), assumed equal for all $k$ (proportional odds).
  ]
  are vectors and $bold(X)$ is the data matrix, in which every row is an
  observation and every column an independent variable.
]

#slide(title: [Ordinal Regression Specification])[
  #text(size: 13pt)[
    $
      y_i &tilde "Categorical"(bold(p)_i) \
      p_(i 1) &= 1 - "logistic"(η_i - c_1) \
      p_(i k) &= "logistic"(η_i - c_(k-1)) - "logistic"(η_i - c_k) quad "for" 2 <= k <= K-1 \
      p_(i K) &= "logistic"(η_i - c_(K-1)) \
      η_i &= bold(X)_i dot bold(β) \
      c_k &tilde "Student"(ν = 3, 0, 5), quad c_1 < c_2 < dots < c_(K-1) \
      β_j &tilde "Student"(ν = 3, 0, 2.5)
    $
  ]
  #text(size: 12pt)[
    - $y_i$ -- ordinal discrete dependent variable.
    - $bold(p)_i$ -- probability vector of size $K$.
    - $K$: number of possible values that $y_i$ can take, i.e. number of ordered
      discrete values.
    - $c_k$: cutpoints (the $K-1$ intercepts) in log-cumulative-odds,
      $"logit" P(y_i <= k) = c_k - η_i$.
    - $η_i$: linear predictor (no separate intercept; it is absorbed by the cutpoints).
    - $bold(X)$: data matrix of the independent variables.
    - $bold(β)$: coefficient vector with size the same as the number of columns of $bold(X)$.
    - $"Student"(ν, μ, σ)$: Student's $t$ priors with $ν$ degrees of freedom, location $μ$ and scale $σ$.
  ]
]
