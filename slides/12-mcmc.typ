#import "@preview/polylux:0.4.0": *
#import "theme.typ": *
#import "utils.typ": *
#import "@preview/cetz:0.5.2": *; #import "@preview/cetz-plot:0.1.4": plot
#import "@preview/algo:0.3.6": algo, code, comment, d, i
#import "mcmc/mcmc.typ": mcmc-after, mcmc-legend, mcmc-panels, traces
#import "mcmc/animation.typ": animation, legend

// The page that animates the chains of the figures below (mcmc/animations.typ),
// as .github/workflows/pages.yml publishes it. Its sections have the ids of
// the chains: "mh", "gibbs", "hmc" and "nuts".
#let animations = "https://storopoli.github.io/Bayesian-Statistics/mcmc/"

// A sampler on the banana target of chi-feng/mcmc-demo: three panels of its
// chain (see mcmc/mcmc.typ), a legend, a note on the settings, a link to the
// animation of the same chain and a link to the demo, whose target and
// settings the figures reproduce.
#let sampler-figure(
  name,
  panels,
  legend,
  note,
  algorithm,
  demo: [Interactive version, with the same target and settings],
) = {
  mcmc-panels(name, panels)
  v(0.3em)
  align(center, text(size: 14pt, mcmc-legend(..legend)))
  v(0.1em)
  align(center, text(size: 14pt)[
    #note \
    The same chain, animated step by step:
    #box(link(
      animations + "#" + name,
    )[storopoli.github.io/Bayesian-Statistics/mcmc]) \
    #demo:
    #box(link(
      "https://chi-feng.github.io/mcmc-demo/app.html?algorithm="
        + algorithm
        + "&target=banana",
    )[chi-feng/mcmc-demo])
    by Chi Feng (MIT License).
  ])
}

// The same sampler in the HTML deck, in place of the figure: its animation
// (mcmc/animation.typ, the same as on the animations page) and its legend,
// the note on the settings, a link to the animations page and the credit to
// the demo. `context` makes it only where the deck shows it, not in the PDF.
#let sampler-animation(
  name,
  note,
  algorithm,
  demo: [Interactive version, with the same target and settings],
) = context {
  html-page-part("mcmc-animation")
  animation(name, aside: {
    legend(name)
    html.elem("p", attrs: (class: "note"), note)
    html.elem("p", attrs: (class: "links"), {
      [Also on the ]
      link(animations + "#" + name)[MCMC animations page]
      [. #demo: ]
      link(
        "https://chi-feng.github.io/mcmc-demo/app.html?algorithm="
          + algorithm
          + "&target=banana",
      )[chi-feng/mcmc-demo]
      [ by Chi Feng (MIT License).]
    })
  })
}

#new-section-slide("Markov Chain Monte Carlo (MCMC) and Model Metrics")

#slide(title: "Recommended References")[
  #text(size: 18pt)[
    - #cite(<gelman2013bayesian>, form: "prose"):
      - Chapter 10: Introduction to Bayesian computation
      - Chapter 11: Basics of Markov chain simulation
      - Chapter 12: Computationally efficient Markov chain simulation

    - #cite(<mcelreath2020statistical>, form: "prose") - Chapter 9: Markov Chain Monte
      Carlo

    - #cite(<neal2011mcmc>, form: "prose")

    - #cite(<betancourtConceptualIntroductionHamiltonian2017>, form: "prose")

    - #cite(<gelman2020regression>, form: "prose") - Chapter 22, Section 22.8:
      Computational efficiency

    - #cite(<chibUnderstandingMetropolisHastingsAlgorithm1995>, form: "prose")

    - #cite(<casellaExplainingGibbsSampler1992>, form: "prose")
  ]
]

#focus-slide(background: julia-purple)[
  #align(center)[#image("images/memes/computation.png")]
]

#slide(title: [Monte Carlo Methods])[
  #side-by-side(columns: (4fr, 1fr))[

    - #link("http://mc-stan.org/")[Stan] is named after the mathematician Stanislaw
      Ulam, who was involved in the Manhattan project, and while trying to calculate
      the neutron diffusion process for the hydrogen bomb ended up creating a whole
      class of methods called *Monte Carlo* @eckhardtStanUlamJohn1987.

    - Monte Carlo methods employ randomness to solve problems that in principle
      are deterministic in nature. They are frequently used in physics and mathematical
      problems, and very useful when it is difficult or impossible to use other
      approaches.
  ][
    #image("images/persons/stanislaw.jpg")
  ]
]

#slide(title: [
  History Behind the Monte Carlo Methods
  #footnote[those who are interested should read #cite(<eckhardtStanUlamJohn1987>, form: "prose").]
])[
  #side-by-side(columns: (4fr, 1fr))[
    #text(size: 17pt)[
      - The idea came when Ulam was playing Solitaire while recovering from surgery.
        Ulam was trying to calculate the deterministic, i.e. analytical solution, of the
        probability of being dealt an already-won game. The calculations were almost
        impossible. So, he thought that he could play hundreds of games to statistically
        estimate, i.e. numerical solution, the probability of this result.

      - Ulam described the idea to John von Neumann in 1946.

      - Due to the secrecy, von Neumann and Ulam's work demanded a code name. Nicholas
        Metropolis suggested using "Monte Carlo", a homage to the "Casino Monte Carlo"
        in Monaco, where Ulam's uncle would ask relatives for money to play.
    ]
  ][
    #image("images/persons/stanislaw.jpg")
  ]
]

#slide(title: [Why Do We Need MCMC?])[
  #text(size: 18pt)[
    The main computation barrier for Bayesian statistics is the denominator in
    Bayes' theorem,
    $P("data")$:

    $
      P(θ | "data") = (P(θ) dot P("data" | θ)) / P("data")
    $

    In discrete cases, we can turn the denominator into a sum over all possible
    parameter values using the *product rule* of probability:

    $
      P("data", θ) = P("data" | θ) dot P(θ)
    $

    This is also known as *marginalization*:

    $
      P("data") = sum_θ P("data" | θ) dot P(θ)
    $
  ]
]

#slide(title: [Why Do We Need MCMC?])[
  However, in the case of continuous values, the denominator $P("data")$
  turns into a very big and nasty integral:

  $
    P("data") = ∫_θ P("data" | θ) dot P(θ) dif θ
  $

  In many cases the integral is intractable (cannot be evaluated
  analytically) and, thus, we must find other ways to compute the posterior
  $P(θ | "data")$ without using the denominator
  $P("data")$.

  #v(2em)

  *This is where Monte Carlo methods come into play!*
]

#slide(title: [Why Do We Need the Denominator $P("data")$?])[
  To normalize the posterior with the intent of making it a *valid probability*.
  This means that the probability for all possible parameters' values must be $1$:

  - in the *discrete* case:
    $
      sum_θ P(θ | "data") = 1
    $

  - in the *continuous* case:
    $
      ∫_θ P(θ | "data") dif θ = 1
    $
]

#slide(title: [What If We Remove the Denominator $P("data")$?])[
  By removing the denominator $P("data")$, we conclude that the posterior
  $P(θ | "data")$ is *proportional* to the product of the prior and the likelihood
  $P(θ) dot P("data" | θ)$:

  #v(3em)

  $
    P(θ | "data") ∝ P(θ) dot P("data" | θ)
  $
]

#slide(title: [Markov Chain Monte Carlo (MCMC)])[
  Here is where *Markov Chain Monte Carlo* comes in:

  MCMC is an ample class of computational tools to approximate integrals and
  generate samples from a posterior probability @brooksHandbookMarkovChain2011.

  MCMC is used when it is not possible to sample $bold(θ)$
  directly from the posterior probability
  $P(bold(θ) | "data")$.

  Instead, we collect samples in an iterative manner, where every step of the
  process we expect that the distribution which we are sampling from
  $P^((t))(bold(θ) | "data")$
  becomes more similar in every iteration to the posterior
  $P(bold(θ) | "data")$.

  All of this is to *eliminate the evaluation* (often impossible) of the
  *denominator*
  $P("data")$.
]

#slide(title: [
  Markov Chains
])[
  #side-by-side(columns: (4fr, 1fr))[
    #v(2em)

    - We proceed by defining an *ergodic Markov chain* #footnote[
        meaning that it has a *unique stationary distribution* and converges to it
        from any initial state.
      ]
      in which the set of possible states is the parameter space and the stationary
      distribution is the distribution to be _approximated_ (or _sampled_).

    - Let $X_0, X_1, dots, X_n$ be a simulation of the chain. The Markov chain
      *converges to the stationary distribution from any initial state*
      $X_0$ after a *sufficiently large number of iterations* $r$. The distribution of
      the state $X_r$ will be similar to the stationary distribution, hence we can use
      it as a sample.
  ][
    #image("images/persons/andrei_markov.jpg")
  ]
]

#slide(title: [
  Markov Chains
])[
  #side-by-side(columns: (4fr, 1fr))[

    - Markov chains have a property that the probability distribution of the next
      state *depends only on the current state and not on the sequence of events that
      preceded*:

      $
        P(X_(n + 1) = x | X_0, X_1, X_2, dots, X_n) = P(X_(n + 1)=x | X_n)
      $

      This is called the *Markov property*.

    - Similarly, using this argument with $X_r$ as the initial state, we can use $X_(2r)$ as
      a sample, and so on. We can use the sequence of states $X_r, X_(2r), X_(3r), dots$
      as almost independent samples from the Markov chain's stationary distribution.
  ][
    #image("images/persons/andrei_markov.jpg")
  ]
]

#slide(title: [
  Example of a Markov Chain
])[
  #align(center)[
    #canvas(
      length: 0.9cm,
      {
        import draw: *
        set-style(
          mark: (end: ">", fill: black, length: 0.14, angle: 45deg),
          stroke: (thickness: 2pt),
          radius: 2,
        )
        circle((0, 0))
        content((0, 0), [#align(center)[Sun]])
        bezier-through((0, 2), (4, 4), (8, 2))
        content((4, 5), [#align(center)[$0.6$]])
        bezier-through((-2, 0), (-3, -1), (-4, 0), mark: (end: none))
        bezier-through((-4, 0), (-3, 1), (-2, 0))
        content((-5, 0), [#align(center)[$0.4$]])

        circle((8, 0))
        content((8, 0), [#align(center)[Rain]])
        content((4, -5), [#align(center)[$0.7$]])
        bezier-through((8, -2), (4, -4), (0, -2))
        bezier-through((10, 0), (11, -1), (12, 0), mark: (end: none))
        bezier-through((12, 0), (11, 1), (10, 0))
        content((13, 0), [#align(center)[$0.3$]])
      },
    )
  ]
]

#slide(title: [Markov Chains])[
  #text(size: 18pt)[
    The efficacy of this approach depends on:

    - *how big $r$ must be* to guarantee an *adequate sample*.

    - *computational power* required for every Markov chain iteration.

    Besides, it is customary to discard the first iterations of the algorithm because
    they are usually non-representative of the underlying stationary distribution to
    be approximated. In the initial iterations of MCMC algorithms, often the Markov
    chain is in a "warm-up"
    #footnote[some references call this "burn-in". In Stan and Turing, the warm-up
      also adapts the step-size $ε$ and the mass matrix $bold(M)$ of HMC/NUTS, so it is
      more than a discarded burn-in.] process, and its state is very
    far away from an ideal one to begin a trustworthy sampling.

    Generally, it is recommended to *discard the first half iterations*
    @gelmanBasicsMarkovChain2013.
  ]
]

#slide(title: [MCMC Algorithms])[
  We have *TONS* of MCMC algorithms
  #footnote[
    see the #link("https://en.wikipedia.org/wiki/Markov_chain_Monte_Carlo")[Wikipedia page for a full list].
  ]. Here we are going to cover two classes of MCMC algorithms:

  #v(2em)

  - Metropolis-Hastings @metropolisEquationStateCalculations1953
    @hastingsMonteCarloSampling1970.

  #v(2em)

  - Hamiltonian Monte Carlo
    #footnote[sometimes called Hybrid Monte Carlo, especially in the physics literature.]
    @neal2011mcmc @betancourtConceptualIntroductionHamiltonian2017.
]

#slide(title: [MCMC Algorithms -- Metropolis-Hastings])[
  These are the first MCMC algorithms. They use an *acceptance/rejection rule for
  the proposals*. In their simplest form, the proposals originate from a random
  walk in the parameter space. The *Gibbs algorithm* is a *special case* of MH in
  which the proposal is the full conditional distribution, so every proposal is
  accepted @gelmanIterativeNonIterativeSimulation1992.

  #v(2em)

  For random-walk Metropolis, the asymptotically optimal acceptance rate is 23.4%,
  and the number of iterations needed to explore the target scales as
  $cal(O)(d)$, where $d$ is the number of dimensions of the parameter space
  @robertsWeakConvergenceOptimal1997.
]

#slide(title: [MCMC Algorithms -- Hamiltonian Monte Carlo])[
  The current most efficient MCMC algorithms. They try to *avoid the random walk
  behavior by introducing an auxiliary vector of momenta
  using Hamiltonian dynamics*. The proposals land far away from the current
  state and are still accepted with high probability. This makes *HMC orders of
  magnitude more efficient when compared to MH and Gibbs*.

  #v(2em)

  Asymptotically, the optimal acceptance rate is 65.1%, and the number of
  leapfrog steps needed to explore the target scales as $cal(O)(d^(1 / 4))$,
  where $d$ is the number of dimensions of the parameter space
  @beskosOptimalTuningHybrid2013.
]

#slide(title: [
  Metropolis Algorithm
])[
  #side-by-side(columns: (4fr, 1fr))[
    #text(size: 18pt)[
      The first broadly used MCMC algorithm to generate samples from a Markov chain
      was originated in the physics literature in the 1950s and is called Metropolis
      @metropolisEquationStateCalculations1953, in honor of the first author
      #link("https://en.wikipedia.org/wiki/Nicholas_Metropolis")[Nicholas Metropolis].

      In sum, the Metropolis algorithm is an adaptation of a random walk coupled with
      an acceptance/rejection rule to converge to the target distribution.

      Metropolis algorithm uses a "proposal distribution"
      $J_t (bold(θ)^* | bold(θ)^(t-1))$
      to propose the next value $bold(θ)^*$ given the current one
      $bold(θ)^(t-1)$. This distribution must be symmetric:

      $
        J_t (bold(θ)^* | bold(θ)^(t-1)) = J_t (bold(θ)^(t-1) | bold(θ)^(*))
      $
    ]
  ][
    #image("images/persons/nicholas_metropolis.png")
  ]
]

#slide(title: [Metropolis Algorithm])[
  #text(size: 16pt)[
    Metropolis is a random walk through the parameter sample space, where the
    probability of the Markov chain changing its state is defined as:

    $
      P_"change" = min(P(bold(θ)_"proposed" | bold(y)) / (P(bold(θ)_"current" | bold(y))), 1).
    $

    This means that the Markov chain will only change to a new state based on one of
    two conditions:

    - when the probability of the random walk proposed parameters
      $P(bold(θ)_"proposed" | bold(y))$ is #text(fill: julia-blue)[*higher (or equal)*]
      than the probability of the current state parameters
      $P(bold(θ)_"current" | bold(y))$, we change with 100% probability.

    - when the probability of the random walk proposed parameters
      $P(bold(θ)_"proposed" | bold(y))$ is #text(fill: julia-red)[lower]
      than the probability of the current state parameters
      $P(bold(θ)_"current" | bold(y))$, we change with probability equal to the ratio
      of the two probabilities,
      $P(bold(θ)_"proposed" | bold(y)) \/ P(bold(θ)_"current" | bold(y))$.
  ]
]

#slide(title: [Metropolis Algorithm -- No Need for $P("data")$])[
  The denominator of Bayes' theorem, $P(bold(y))$, is the same for the proposed
  and for the current parameters. Hence, it cancels in the ratio:

  $
    P(bold(θ)_"proposed" | bold(y)) / (P(bold(θ)_"current" | bold(y)))
    = (P(bold(y) | bold(θ)_"proposed") dot P(bold(θ)_"proposed")) / (P(bold(y) | bold(θ)_"current") dot P(bold(θ)_"current"))
  $

  #v(1em)

  This is why MCMC only needs the *likelihood and the prior*, and never the
  intractable integral $P("data")$. The same happens in all the algorithms that
  follow.
]

#slide(title: [Metropolis Algorithm])[
  #algo(line-numbers: false)[
    Define an initial set $bold(θ)^0 ∈ RR^p$ such that $P(bold(θ)^0 | bold(y)) > 0$ \
    for $t = 1, 2, dots$ #i \
    Sample a proposal of $bold(θ)^*$ from a proposal distribution in time
    $t$, $J_t (bold(θ)^* | bold(θ)^(t - 1))$ \
    As an acceptance/rejection rule, compute the ratio of the probabilities: \

    $
      r = (P(bold(θ)^* | bold(y))) / (P(bold(θ)^(t - 1) | bold(y)))
    $

    Assign:

    $
      bold(θ)^t =
      cases(bold(θ)^* "with probability" min(r, 1), bold(θ)^(t - 1) "otherwise")
    $
  ]
]

#slide(title: [Visual Intuition -- Metropolis])[
  #align(center)[
    #import draw: *
    #canvas(
      length: 0.9cm,
      {
        set-style(stroke: (thickness: 2pt))
        plot.plot(
          size: (16, 9),
          x-label: none,
          y-label: "PDF",
          x-tick-step: 1,
          y-tick-step: 0.1,
          y-max: 0.55,
          {
            plot.add(
              domain: (-4, 4),
              samples: 200,
              style: (stroke: (paint: julia-purple, thickness: 2pt)),
              x => gaussian(x, 0, 1),
            )
          },
        )
        // mark: (end: ">", fill: black),
        content((4, 1.5), text(size: 24pt, fill: julia-blue)[🚶])
        content((8, 7), text(size: 24pt, fill: julia-blue)[🚶])
        content((12, 1.5), text(size: 24pt, fill: julia-blue)[🚶])
        {
          set-style(mark: (end: ">", fill: black, length: 0.14, angle: 45deg))
          bezier-through((4, 2), (6, 8), (7.5, 7))
          bezier-through((8.5, 7), (10, 8), (12, 2))
        }
        content((3, 7), [$P = 1$])
        content((13, 7), [$P ≈ 0.14$])
      },
    )
  ]
]

#slide(title: [
  Metropolis-Hastings Algorithm
])[
  #side-by-side(columns: (4fr, 1fr))[
    In the 1970s emerged a generalization of the Metropolis algorithm, which *does
    not require the proposal distribution to be symmetric*:

    #v(2em)

    $
      J_t (bold(θ)^* | bold(θ)^(t - 1)) ≠ J_t (bold(θ)^(t - 1) | bold(θ)^*) "in general"
    $

    #v(2em)

    The generalization was proposed by #link("https://en.wikipedia.org/wiki/W._K._Hastings")[Wilfred Keith Hastings]
    @hastingsMonteCarloSampling1970 and is called *Metropolis-Hastings algorithm*.
  ][
    #image("images/persons/hastings.jpg")
  ]
]

#slide(title: [Metropolis-Hastings Algorithm])[
  #algo(line-numbers: false)[
    Define an initial set $bold(θ)^0 ∈ RR^p$ such that $P(bold(θ)^0 | bold(y)) > 0$ \
    for $t = 1, 2, dots$ #i \
    Sample a proposal of $bold(θ)^*$ from a proposal distribution in time
    $t$, $J_t (bold(θ)^* | bold(θ)^(t - 1))$ \
    As an acceptance/rejection rule, compute the ratio of the probabilities: \

    $
      r = ((P(bold(θ)^* | bold(y))) / (J_t (
        bold(θ)^* | bold(θ)^(t - 1)
      ))) / ((P(bold(θ)^(t - 1) | bold(y))) / (J_t (
        bold(θ)^(t - 1) | bold(θ)^*
      )))
    $

    Assign:

    $
      bold(θ)^t =
      cases(bold(θ)^* "with probability" min(r, 1), bold(θ)^(t - 1) "otherwise")
    $
  ]
]

#slide(
  title: [Metropolis-Hastings in Action],
  html-body: sampler-animation(
    "mh",
    [Proposals #strong[θ]\* \~ Normal(#strong[θ]#super[t−1], #strong[I]).],
    "RandomWalkMH",
  ),
)[
  #sampler-figure(
    "mh",
    (
      (at: mcmc-after("mh", 8), trail: 7, caption: [Transitions 1 to 8]),
      (at: mcmc-after("mh", 100), path: true, caption: [First 100 samples]),
      (at: mcmc-after("mh", 1000), caption: [All 1000 samples]),
    ),
    ("current", "accepted", "rejected", "density"),
    [Proposals $bold(θ)^* tilde "Normal"(bold(θ)^(t - 1), bold(I))$.],
    "RandomWalkMH",
  )
]

#slide(title: [Limitations of the Metropolis Algorithms])[
  #text(size: 18pt)[
    The limitations of the Metropolis-Hastings algorithms are mainly
    *computational*:

    - with the proposals randomly generated, it can take a large number of iterations
      for the Markov chain to enter regions of high posterior density.

    - to have proposals accepted, the random-walk steps must be small (even a
      well-tuned MH algorithm accepts only about 25% of them), so consecutive
      samples are highly correlated and the chain explores the posterior slowly
      @robertsWeakConvergenceOptimal1997 @beskosOptimalTuningHybrid2013.

    - in lower-dimensional contexts, higher computational power can compensate the low
      efficiency up to a point. But in higher-dimensional (and higher-complexity)
      modeling situations, higher computational power alone is rarely sufficient to
      overcome the low efficiency.
  ]
]

#slide(title: [Gibbs Algorithm])[
  #side-by-side(columns: (4fr, 1fr))[
    When we can sample each parameter from its distribution conditioned on all
    the others, we can use the Gibbs algorithm. Gibbs *does not have an
    acceptance/rejection rule* for the Markov chain state change: *all proposals
    are accepted!*

    The Gibbs algorithm is named after the physicist Josiah Willard Gibbs, in
    reference to an analogy between the sampling algorithm and statistical physics
    (Gibbs distributions).

    The algorithm was described by the Geman brothers in 1984
    @gemanStochasticRelaxationGibbs1984, about 8 decades after Gibbs' death.
  ][
    #image("images/persons/josiah_gibbs.jpg")
  ]
]

#slide(title: [Gibbs Algorithm])[
  The Gibbs algorithm is very useful in multidimensional sample spaces. It is also
  known as *alternating conditional sampling*, because we always sample a
  parameter *conditioned* on the current values of the model's other parameters.

  The *Gibbs algorithm* is a *special case* of MH in which the proposal is the
  full conditional distribution, so every proposal is accepted
  @gelmanIterativeNonIterativeSimulation1992.

  The essence of the Gibbs algorithm is the sampling of parameters conditioned on
  the other parameters:

  $
    P(θ_j | θ_(-j), bold(y))
  $
]

#slide(title: [Gibbs Algorithm])[
  #algo(line-numbers: false)[
    Define an initial set $bold(θ)^0 ∈ RR^p$ such that $P(bold(θ)^0 | bold(y)) > 0$ \
    for $t = 1, 2, dots$ #i \
    Assign:

    $
      bold(θ)^t =
      cases(
        θ^t_1 tilde P(θ_1 | θ^(t - 1)_2, dots, θ^(t - 1)_p, bold(y)), θ^t_2 tilde P(θ_2 | θ^t_1, θ^(t - 1)_3, dots, θ^(t - 1)_p, bold(y)), dots.v, θ^t_p tilde P(θ_p | θ^t_1, dots, θ^t_(p - 1), bold(y)),
      )
    $
  ]
]

#slide(
  title: [Gibbs in Action],
  html-body: sampler-animation(
    "gibbs",
    [Each transition draws θ#sub[1] \~ P(θ#sub[1] | θ#sub[2]), then
      θ#sub[2] \~ P(θ#sub[2] | θ#sub[1]).],
    "GibbsSampling",
  ),
)[
  #sampler-figure(
    "gibbs",
    (
      (at: mcmc-after("gibbs", 6), trail: 5, caption: [Transitions 1 to 6]),
      (at: mcmc-after("gibbs", 100), path: true, caption: [First 100 samples]),
      (at: mcmc-after("gibbs", 1000), caption: [All 1000 samples]),
    ),
    ("current", "update", "sample", "density"),
    [Each transition draws $θ_1 tilde P(θ_1 | θ_2)$, then $θ_2 tilde P(θ_2 | θ_1)$.],
    "GibbsSampling",
  )
]

#slide(title: [Limitations of the Gibbs Algorithm])[
  The main limitation of Gibbs algorithm is with relation to *alternating
  conditional sampling*:

  - In Metropolis, the parameters' random proposals are sampled *jointly* and
    *simultaneously*. The Markov chain state changes are executed in a
    *multidimensional* manner. This makes *multidimensional diagonal movements*.

  - In the case of the Gibbs algorithm, this movement only happens one parameter at
    a time, because we sample parameters in a *conditional* and *sequential* manner
    with respect to other parameters. This makes *unidimensional horizontal/vertical
    movements*, and never multidimensional diagonal movements (for single-site
    Gibbs).
]

#slide(title: [Hamiltonian Monte Carlo (HMC)])[
  #side-by-side(columns: (4fr, 1fr))[
    Metropolis' random-walk behavior and Gibbs' low performance in multidimensional
    problems (where the posterior geometry is highly complex) made a new class of
    MCMC algorithms to emerge.

    These are called Hamiltonian Monte Carlo (HMC), because they incorporate
    Hamiltonian dynamics (in honor of Irish physicist
    #link("https://en.wikipedia.org/wiki/William_Rowan_Hamilton")[William Rowan Hamilton]).
  ][
    #image("images/persons/hamilton.png")
  ]
]

#slide(title: [HMC Algorithm])[
  #text(size: 18pt)[
    HMC algorithm is an adaptation of the MH algorithm, and replaces the random
    walk by trajectories to generate new proposals. It proposes values far away
    from the current state that are still accepted with high probability, and,
    consequently, has a better efficiency.

    More specifically, HMC uses the gradient of the posterior's log density to
    simulate the trajectory of a particle that moves over the posterior, without
    leaving the regions where most of the posterior probability is:

    $
      ∇_bold(θ) log P(bold(θ) | bold(y))
    $

    As a result, a Markov chain that uses a well-adjusted HMC algorithm needs far
    fewer iterations to explore the posterior than if using the MH algorithm
    @robertsWeakConvergenceOptimal1997 @beskosOptimalTuningHybrid2013.
  ]
]

#slide(title: [History of HMC Algorithm])[
  HMC was originally described in the physics literature
  #footnote[where it is called "Hybrid" Monte Carlo (HMC)]
  @duaneHybridMonteCarlo1987.

  #v(2em)

  Soon after, HMC was applied to statistical problems by
  #cite(<nealBayesianLearningNeural1996>, form: "prose"), in his work on Bayesian
  neural networks, and it later became known in statistics as Hamiltonian Monte
  Carlo.

  #v(2em)

  For a much more detailed and in-depth discussion (not our focus here) of HMC, I
  recommend #cite(<neal2011mcmc>, form: "prose")
  and #cite(<betancourtConceptualIntroductionHamiltonian2017>, form: "prose").
]

#slide(title: [What Changes With HMC?])[
  HMC uses Hamiltonian dynamics applied to particles efficiently exploring a
  posterior probability geometry, while also being robust to complex posterior's
  geometries.

  #v(2em)

  Besides that, HMC is much more efficient than Metropolis and is much less
  affected by Gibbs' parameter-correlation issues.
]

#slide(title: [Intuition Behind the HMC Algorithm])[
  #text(size: 18pt)[
    For every parameter $θ_j$, HMC adds a momentum variable $φ_j$. The posterior
    density $P(bold(θ) | bold(y))$ is augmented by an independent momenta distribution $P(bold(φ))$,
    hence defining the following joint probability:

    $
      P(bold(θ), bold(φ) | bold(y)) = P(bold(φ)) dot P(bold(θ) | bold(y))
    $

    HMC uses a proposal distribution that changes depending on the Markov chain
    current state. It draws a random momentum $bold(φ)$ and moves $bold(θ)$ along a
    trajectory, which the *gradient* of the posterior's log density bends at
    every step.

    The probability of the Markov chain to change its state in HMC is defined as:

    $
      P_"change" = min(
        (P(bold(θ)_"proposed" | bold(y)) dot P(bold(φ)_"proposed")) / (P(bold(θ)_"current" | bold(y)) dot P(bold(φ)_"current")), 1
      )
    $
  ]
]

#slide(title: [Momenta Distribution -- $P(bold(φ))$])[
  Generally we give $bold(φ)$ a multivariate normal distribution with mean $0$ and
  covariance $bold(M)$, a "mass matrix".

  #v(2em)

  To keep things computationally simple, we usually use a *diagonal* mass matrix
  $bold(M)$ (the default in Stan and Turing).
  This means that the components of $bold(φ)$ are independent, each one having a
  normal distribution:

  $ φ_j tilde "Normal"(0, sqrt(M_(j j))) $
]

#slide(title: [HMC Algorithm])[
  #text(size: 11pt)[
    #algo(line-numbers: false)[
      Define an initial set $bold(θ)^0 ∈ RR^p$ such that $P(bold(θ)^0 | bold(y)) > 0$ \
      for $t = 1, 2, dots$ #i \
      Sample $bold(φ)^(t - 1)$ from a $"Multivariate Normal"(bold(0),bold(M))$ and set
      $bold(φ) <- bold(φ)^(t - 1)$ \
      Initialize the proposal at the current value: $bold(θ)^* <- bold(θ)^(t - 1)$ \
      Simultaneously update $bold(θ)^*$ and $bold(φ)$ with $L$ leapfrog steps of step-size $ε$: \
      for $l = 1, 2, dots, L$ #i \
      Use the gradient of the log posterior at $bold(θ)^*$ to produce a half-step of $bold(φ)$:
      $bold(φ) <- bold(φ) + 1 / 2 ε ∇_bold(θ) log P(bold(θ)^* | bold(y))$ \
      Use $bold(φ)$ to update $bold(θ)^*$:
      $bold(θ)^* <- bold(θ)^* + ε bold(M)^(-1) bold(φ)$ \
      Use again the gradient of the log posterior at $bold(θ)^*$ to produce a half-step of $bold(φ)$:
      $bold(φ) <- bold(φ) + 1 / 2 ε ∇_bold(θ) log P(bold(θ)^* | bold(y))$ #d \
      Set the final momentum $bold(φ)^* <- bold(φ)$ \
      As an acceptance/rejection rule, compute: \
      $
        r = (P (bold(θ)^* | bold(y)) P (bold(φ)^*)) / (P (
          bold(θ)^(t - 1) | bold(y)
        ) P(bold(φ)^(t - 1)))
      $
      Assign:

      $
        bold(θ)^t =
        cases(bold(θ)^* "with probability" min(r, 1), bold(θ)^(t - 1) "otherwise")
      $
      #d
    ]
  ]
]

#slide(
  title: [HMC in Action],
  html-body: sampler-animation(
    "hmc",
    [_L_ = #traces.hmc.settings.leapfrog_steps leapfrog steps of size _ε_ =
      #traces.hmc.settings.step_size, #strong[M] = #strong[I].],
    "HamiltonianMC",
  ),
)[
  #sampler-figure(
    "hmc",
    (
      (at: mcmc-after("hmc", 2), trail: 1, caption: [Transitions 1 and 2]),
      (
        at: mcmc-after("hmc", 30),
        trail: 29,
        fade-trail: true,
        caption: [First 30 transitions],
      ),
      (at: mcmc-after("hmc", 1000), caption: [All 1000 samples]),
    ),
    ("start", "momentum", "trajectory", "current"),
    [$L = 37$ leapfrog steps of size $ε = 0.1$, $bold(M) = bold(I)$.],
    "HamiltonianMC",
  )
]

#slide(title: [An Interlude into Numerical Integration])[
  In the field of ordinary differential equations (ODE), we have the idea of "discretizing"
  a system of ODEs by applying a small step-size $ε$ #footnote[sometimes also called $h$].
  Such approaches are called "numerical integrators" and are composed by an ample
  class of tools.

  #v(2em)

  The most famous and simple of these numerical integrators is the Euler method,
  where we use a step-size $ε$ to compute a numerical solution of system in a
  future time $t$ from specific initial conditions.
]

#slide(title: [An Interlude into Numerical Integration])[
  #side-by-side(columns: (3fr, 2fr))[
    The problem is that Euler method, when applied to Hamiltonian dynamics, *does
    not preserve volume*.

    #v(1em)

    One of the fundamental properties of Hamiltonian dynamics is *volume
    preservation*.

    #v(1em)

    This makes the Euler method a bad choice as a HMC's numerical integrator.
  ][

    #figure(
      image("images/mcmc/euler_0_3.jpg", height: 55%),
      caption: [HMC numerically integrated using Euler with $ε = 0.3$ and $L = 20$],
    )
  ]
]

#slide(title: [
  An Interlude into Numerical Integration
  #footnote[
    An excellent textbook for numerical and symplectic integrators is
    #cite(<irseles2008numericalanalysis>, form: "prose").
  ]
])[
  #side-by-side(columns: (3fr, 2fr))[
    #text(size: 18pt)[
      To preserve volume, we need a numerical *symplectic integrator*.

      #v(0.5em)

      One of the main numerical symplectic integrators used in Hamiltonian dynamics
      is the *Störmer–Verlet integrator*, also known as *leapfrog integrator*.

      #v(0.5em)

      The leapfrog integrator is a second-order symplectic integrator and, to stay
      symplectic and reversible, requires a constant step-size $ε$ along each
      trajectory.
    ]
  ][

    #figure(
      image("images/mcmc/leapfrog_0_3.jpg", height: 55%),
      caption: [HMC numerically integrated using leapfrog with $ε = 0.3$ and $L = 20$],
    )
  ]
]

#slide(title: [Limitations of the HMC Algorithm])[
  #side-by-side(columns: (3fr, 2fr))[
    As you can see, HMC algorithm is highly sensitive to the choice of leapfrog steps $L$ and
    step-size $ε$.

    #v(1em)

    More specifically, the leapfrog integrator uses the same $ε$ for the whole
    trajectory.

    #v(1em)

    There is a delicate balance between $L$ and $ε$, that are hyperparameters and
    need to be carefully adjusted.
  ][

    #figure(
      image("images/mcmc/leapfrog_1_2.jpg", height: 55%),
      caption: [HMC numerically integrated using leapfrog with $ε = 1.2$ and $L = 20$],
    )
  ]
]

#slide(title: [No-U-Turn-Sampler (NUTS)])[
  In HMC, we can adapt $ε$ automatically during warmup. But, for $L$, we need to
  "dry run" the HMC sampler to find a good candidate value for $L$.

  #v(2em)

  Here is where the idea for No-U-Turn-Sampler (NUTS) @hoffman2014no enters: you
  don't need to *adjust anything*, just "press the button".

  #v(2em)

  It will automatically find $ε$ and $L$.
]

#slide(title: [No-U-Turn-Sampler (NUTS)])[
  More specifically, we need a criterion that informs that we performed enough
  Hamiltonian dynamics simulation.

  In other words, simulating further would not increase the distance between
  the proposal $bold(θ)^*$ and the current value $bold(θ)$.

  NUTS uses a criterion based on the dot product between the momentum vector at
  the proposal $bold(φ)^*$ and the displacement from the starting state
  $bold(θ)^* - bold(θ)$, which (assuming $bold(M) = bold(I)$) equals the time
  derivative of half the squared distance between $bold(θ)$ and $bold(θ)^*$:

  $
    (bold(θ)^* - bold(θ)) dot bold(φ)^*
    = (bold(θ)^* - bold(θ)) dot (dif) / (dif t) (bold(θ)^* - bold(θ))
    = (dif) / (dif t) ((bold(θ)^* - bold(θ)) dot (bold(θ)^* - bold(θ))) / 2
  $
]

#slide(title: [No-U-Turn-Sampler (NUTS)])[
  #v(2em)

  This suggests an algorithm that keeps extending the trajectory until the
  derivative of the (squared) distance between the proposal $bold(θ)^*$ and the
  current $bold(θ)$ becomes negative, i.e. until the distance starts to decrease.

  #v(2em)

  This means that such algorithm will *not allow u-turns*.
]

#slide(title: [No-U-Turn-Sampler (NUTS)])[
  #text(size: 18pt)[
    NUTS uses the leapfrog integrator to build a binary tree where each leaf node
    is a state $(bold(θ), bold(φ))$, tracing both a forward ($t + 1$) and a
    backward ($t - 1$) path in a fictitious time $t$.

    The growth of the tree is *interrupted* when a U-turn is detected, either
    forward or backward.

    #figure(
      image("images/mcmc/nuts.jpg", height: 40%),
      caption: [
        NUTS doubling the trajectory forward and backward, from
        #cite(<hoffman2014no>, form: "prose")
      ],
    )
  ]
]

#slide(title: [No-U-Turn-Sampler (NUTS)])[
  #v(1em)

  NUTS also uses a procedure called Dual Averaging @nesterov2009primal to adapt
  the step-size $ε$ during warmup.

  #v(1em)

  $ε$ (and the mass matrix $bold(M)$) is then kept fixed during sampling, while
  the number of steps $L$ is chosen dynamically at every iteration by the
  no-U-turn criterion.

  #v(1em)

  Stan and Turing implement a later variant, which picks the next state from
  the trajectory by multinomial sampling
  @betancourtConceptualIntroductionHamiltonian2017 instead of the slice sampling
  of the original algorithm.
]

#slide(title: [NUTS Algorithm])[
  #text(size: 9pt)[
    #algo(line-numbers: false, row-gutter: 7pt, inset: 8pt)[
      Define an initial set $bold(θ)^0 ∈ RR^p$ such that $P(bold(θ)^0 | bold(y)) > 0$ \
      for $t = 1, 2, dots$ #i \
      Sample $bold(φ)^(t - 1)$ from a $"Multivariate Normal"(bold(0), bold(M))$ \
      Initialize backward and forward endpoints:
      $(bold(θ)^-, bold(φ)^-) <- (bold(θ)^(t - 1), bold(φ)^(t - 1))$,
      $(bold(θ)^+, bold(φ)^+) <- (bold(θ)^(t - 1), bold(φ)^(t - 1))$,
      tree $cal(T) <- {(bold(θ)^(t - 1), bold(φ)^(t - 1))}$ \
      #text(
        fill: julia-blue,
      )[Grow a binary tree by repeated doubling, up to a maximum tree depth $j_"max"$ ($2^(j_"max") - 1$ leapfrog steps)] \
      for $j = 0, 1, dots, j_"max" - 1$ #i \
      #text(
        fill: julia-blue,
      )[Choose a direction $v tilde "Uniform"({-1, 1})$ and start from $(bold(θ)^*, bold(φ)^*) <- (bold(θ)^+, bold(φ)^+)$ if $v = 1$, else $(bold(θ)^-, bold(φ)^-)$] \
      Initialize subtree $cal(T)' <- emptyset$ \
      for $l = 1, 2, dots, 2^(j)$ #i \
      $bold(φ)^* <- bold(φ)^* + 1 / 2 v ε ∇_bold(θ) log P(bold(θ)^* | bold(y))$ \
      $bold(θ)^* <- bold(θ)^* + v ε bold(M)^(-1) bold(φ)^*$ \
      $bold(φ)^* <- bold(φ)^* + 1 / 2 v ε ∇_bold(θ) log P(bold(θ)^* | bold(y))$ \
      #text(
        fill: julia-blue,
      )[Add $(bold(θ)^*, bold(φ)^*)$ to $cal(T)'$] #d \
      Update the $v$-side endpoint: $(bold(θ)^+, bold(φ)^+) <- (bold(θ)^*, bold(φ)^*)$ if $v = 1$, else $(bold(θ)^-, bold(φ)^-) <- (bold(θ)^*, bold(φ)^*)$ \
      #text(fill: julia-blue)[
        if $cal(T)'$ contains an internal U-turn (or a divergence)
      ] #i \
      #text(fill: julia-red)[Discard $cal(T)'$ and stop growing the tree] #d \
      Merge $cal(T) <- cal(T) union cal(T)'$ \
      #text(fill: julia-blue)[
        if $(bold(θ)^+ - bold(θ)^-) dot bold(φ)^- < 0$ or $(bold(θ)^+ - bold(θ)^-) dot bold(φ)^+ < 0$
      ] #i \
      #text(fill: julia-red)[Stop growing the tree] #d #d \
      #text(fill: julia-blue)[
        Sample the new state $bold(θ)^t$ from the valid tree $cal(T)$
        with probability proportional to $P(bold(θ)^* | bold(y)) P(bold(φ)^*)$
        (no separate Metropolis acceptance step)
      ]
      #d
    ]
  ]
]

#slide(
  title: [NUTS in Action],
  html-body: sampler-animation(
    "nuts",
    [The algorithm of the previous slide, with _ε_ =
      #traces.nuts.settings.step_size and #strong[M] = #strong[I].],
    "EfficientNUTS",
    demo: [Interactive version (with the original slice sampling)],
  ),
)[
  #sampler-figure(
    "nuts",
    (
      (at: mcmc-after("nuts", 9), caption: [Transition 9: one tree]),
      (
        at: mcmc-after("nuts", 30),
        trail: 29,
        fade-trail: true,
        caption: [First 30 transitions],
      ),
      (at: mcmc-after("nuts", 1000), caption: [All 1000 samples]),
    ),
    ("start", "momentum", "doubling", "discarded", "current"),
    [The algorithm of the previous slide, with $ε = 0.1$ and $bold(M) = bold(I)$.],
    "EfficientNUTS",
    demo: [Interactive version (with the original slice sampling)],
  )
]

#slide(
  title: [Limitations of HMC and NUTS Algorithms -- #cite(<nealSliceSampling2003>, form: "prose")'s
    Funnel],
)[
  The famous "Devil's Funnel"
  #footnote[very common in hierarchical models.].

  Here we see that HMC and NUTS cannot find a single step-size $ε$ that works in
  both the narrow neck and the wide mouth of the funnel
  #footnote[
    remember that $ε$ is adapted in the warmup phase and kept fixed during
    sampling.
  ].

  #align(center)[#image("images/funnel/funnel.png", height: 40%)]
]

#slide(
  title: [#cite(<nealSliceSampling2003>, form: "prose")'s Funnel and Non-Centered
    Parameterization (NCP)],
)[
  #text(size: 18pt)[
    The funnel occurs when we have a variable whose scale depends exponentially on
    another variable. A canonical example of a centered
    parameterization (CP) is:

    $
      P(y,x) = "Normal"(y | 0 ,3) dot
      "Normal"(x | 0, e^(y / 2))
    $

    This occurs often in hierarchical models, in the relationship between
    group-level priors and population-level hyperpriors. Hence, we reparameterize in
    a non-centered way, changing the posterior geometry to make life easier for our
    MCMC sampler:

    $
      P(tilde(y),tilde(x)) & = "Normal"(tilde(y) | 0, 1) dot
                             "Normal"(tilde(x) | 0, 1) \
                         y & = tilde(y) dot 3 + 0 \
                         x & = tilde(x) dot e^(y / 2) + 0
    $
  ]
]

#slide(title: [Non-Centered Parameterization -- Varying-Intercept Model])[
  This example is for linear regression:

  $
        y_i & tilde "Normal"(α_(j[i]) + bold(X)_i dot bold(β), σ) \
        α_j & = z_j dot τ + α \
        z_j & tilde "Normal"(0, 1) \
          α & tilde "Normal"(μ_α, σ_α) \
    bold(β) & tilde "Normal"(μ_bold(β), σ_bold(β)) \
          τ & tilde "Cauchy"^+(0, ψ_α) \
          σ & tilde "Exponential"(λ_σ)
  $
]

#slide(
  title: [Non-Centered Parameterization -- Varying-(Intercept-)Slope Model],
)[
  #text(size: 16pt)[
    This example is for linear regression:

    $
      y_i &tilde "Normal"(bold(X)_i bold(β)_(j[i]), σ) \
      bold(β)_j &= bold(μ) + "diag"(bold(τ)) dot bold(L)_bold(Ω) dot bold(z)_j \
      bold(z)_j &tilde "Multivariate Normal"(bold(0), bold(I))
      "for" j ∈ {1, dots, J} \
      bold(Ω) = bold(L)_bold(Ω) bold(L)_bold(Ω)^T &tilde "LKJ"(η) \
      τ_k &tilde "Cauchy"^+(0, ψ) \
      bold(μ) &tilde "Normal"(0, σ_(bold(μ))) \
      σ &tilde "Exponential"(λ_σ)
    $

    Each coefficient vector $bold(β)_j$ represents the model columns $bold(X)$ coefficients
    for every group $j ∈ {1, dots, J}$. Also the first column of $bold(X)$ could be a column
    filled with $1$s (intercept). $bold(L)_bold(Ω)$ is the Cholesky factor of the
    correlation matrix $bold(Ω)$ and $bold(z)_j$ are standardized coefficients.
  ]
]

#slide(title: [Stan and NUTS])[
  NUTS was developed for, and first widely available in, Stan.

  Besides that, it automatically adapts the step-size $ε$ and the mass matrix $bold(M)$ during
  warmup, while the number of steps $L$ is chosen dynamically at every iteration.

  It has the following default NUTS hyperparameters' values
  #footnote[
    for more information about how to change those values, see #link("https://mc-stan.org/docs/reference-manual/mcmc.html#hmc-algorithm-parameters")[
      the "HMC algorithm parameters" section of the Stan Reference Manual
    ].
  ]:

  #v(2em)

  - *target average acceptance statistic* ($δ$, a.k.a. `adapt_delta`): 0.8

  - *max tree depth* (in powers of $2$): 10 (at most $2^(10) - 1 = 1023$ leapfrog steps)
]

#slide(title: [Turing and NUTS])[
  Turing also implements NUTS which lives, along with other MCMC samplers, inside
  the package AdvancedHMC.jl.

  It also automatically adapts the step-size $ε$ and the mass matrix $bold(M)$ during
  warmup, while the number of steps $L$ is chosen dynamically at every iteration.

  It has the following default NUTS hyperparameters' values
  #footnote[
    for more information about how to change those values, see #link("https://turinglang.org/docs/")[Turing Documentation].
  ]:
  #v(2em)

  - *target average acceptance statistic* ($δ$): 0.65 (this course uses 0.8 or
    more)

  - *max tree depth* (in powers of $2$): 10 (at most $2^(10) - 1 = 1023$ leapfrog steps)
]

#slide(title: [Markov Chain Convergence])[
  MCMC has an interesting property that it will *asymptotically converge to the
  target distribution*
  #footnote[
    this property is not present in neural networks trained by gradient descent.
  ].

  That means, if we have all the time in the world, it is guaranteed, regardless
  of the target distribution posterior geometry (provided the chain is ergodic),
  *MCMC will give you the right answer*.

  However, we don't have all the time in the world. Different MCMC algorithms, like
  HMC and NUTS, can reduce the sampling (and warmup) time necessary for
  convergence to the target distribution.
]

#slide(title: [Convergence Metrics])[
  We have some options on how to measure if the Markov chains converged to the
  target distribution, i.e. if they are "reliable":

  #v(1em)

  - *Effective Sample Size* (ESS): an approximation of the "number of independent
    samples" generated by a Markov chain. Stan and Turing report it for the
    center of the posterior (*bulk-ESS*, the reliability of means and medians)
    and for its tails (*tail-ESS*, the reliability of quantiles and intervals).

  #v(1em)

  - $hat(R)$ (*Rhat*): potential scale reduction factor, a metric to measure if the
    Markov chain have mixed, and, potentially, converged.
]

#slide(
  title: [Convergence Metrics -- Effective Sample Size @gelman2013bayesian],
)[
  $ hat(n)_"eff" = (m n) / (1 + 2 sum_(t = 1)^T hat(ρ)_t) $

  where:

  - $m$: number of Markov chains.

  - $n$: total samples per Markov chain (discarding warmup).

  - $hat(ρ)_t$: an autocorrelation estimate at lag $t$.

  - $T$: the first odd positive integer for which $hat(ρ)_(T+1) + hat(ρ)_(T+2)$ is
    negative.
]

#slide(title: [Convergence Metrics -- Rhat @gelman2013bayesian])[
  #text(size: 17pt)[
    $ hat(R) = sqrt((hat("var")^+ (ψ | y)) / W) $

    where $hat("var")^+ (ψ | y)$ is the estimated marginal posterior variance of a
    certain parameter $ψ$.

    We calculate it by using a weighted sum of the within-chain $W$
    and between-chain $B$ variances, with $n$ samples per chain:
    $ hat("var")^+ (ψ | y) = (n - 1) / n W + 1 / n B $

    Intuitively, the value is $1.0$ if all chains are totally convergent.

    As a heuristic, if $hat(R) > 1.01$
    @vehtariRankNormalizationFoldingLocalization2021, you need to worry because
    probably the chains have not converged adequately.
  ]
]

#slide(title: [Traceplot -- Convergent Markov Chains])[
  #align(center)[
    #figure(
      image("images/funnel/good_chains_traceplot.svg", height: 80%),
      caption: [A convergent Markov chains traceplot],
    )
  ]
]

#slide(title: [Traceplot -- Non-Convergent Markov Chains])[
  #align(center)[
    #figure(
      image("images/funnel/bad_chains_traceplot.svg", height: 80%),
      caption: [Traceplot of non-convergent Markov chains],
    )
  ]
]

#slide(title: [Divergent Transitions])[
  HMC and NUTS have one more diagnostic, which Metropolis and Gibbs do not have.

  #v(1em)

  A *divergent transition* happens when the leapfrog integrator, with its
  step-size $ε$, cannot follow the Hamiltonian trajectory, and the simulated
  energy drifts far away from its initial value. This happens in regions where
  the posterior has *high curvature*, such as the neck of a funnel.

  #v(1em)

  Divergences matter because the sampler *does not explore these regions
  properly*, and this *biases the posterior estimates*. Even a few of them deserve
  attention.
]

#slide(title: [
  Stan's Warning Messages
  #footnote[
    also see #link("https://mc-stan.org/learn-stan/diagnostics-warnings.html")[Stan's #text(fill: julia-red)[warnings] guide].
  ]
])[
  #fit-to-height(1fr, prescale-width: 120%)[
    ```shell
    Warning messages:
    1: There were 275 divergent transitions after warmup. See
    http://mc-stan.org/misc/warnings.html#divergent-transitions-after-warmup
    to find out why this is a problem and how to eliminate them.
    2: Examine the pairs() plot to diagnose sampling problems

    3: The largest R-hat is 1.12, indicating chains have not mixed.
    Running the chains for more iterations may help. See
    http://mc-stan.org/misc/warnings.html#r-hat
    4: Bulk Effective Samples Size (ESS) is too low, indicating posterior
    means and medians may be unreliable.
    Running the chains for more iterations may help. See
    http://mc-stan.org/misc/warnings.html#bulk-ess
    5: Tail Effective Samples Size (ESS) is too low, indicating posterior
    variances and tail quantiles may be unreliable.
    Running the chains for more iterations may help. See
    http://mc-stan.org/misc/warnings.html#tail-ess
    ```
  ]
]

#slide(title: [
  Turing's Warning Messages
])[
  #fit-to-height(1fr, prescale-width: 140%)[
    *Turing does not give a full post-sampling diagnostic summary like Stan!*
    Since Turing 0.44 it does warn about divergent transitions (once per chain):

    ```shell
    ┌ Warning: There were 13 divergent transitions. Consider reparameterising
    │ your model or using a smaller step size. For adaptive samplers such as
    │ NUTS and HMCDA, consider increasing `target_accept`.
    └ @ Turing.Inference ~/.julia/packages/Turing/JKeNC/src/mcmc/hmc.jl:496
    ```

    The sampler statistics of every transition (number of leapfrog steps,
    acceptance rate, tree depth, whether it diverged) are stored in the returned
    chain next to the parameters, so you can also inspect them yourself, e.g.
    the fraction of divergent transitions and the number of transitions that hit
    the maximum tree depth.
  ]
]

#slide(title: [What To Do If the Markov Chains Do Not Converge?])[
  *First*: before making any fine adjustments in the number of Markov chains or
  the number of iterations per chain, etc.

  #v(2em)

  Acknowledge that both Stan's and Turing's NUTS sampler is *very efficient and
  effective in exploring the most crazy and diverse target
  posterior densities*.

  #v(2em)

  And the standard settings (*2,000 iterations, half of them warmup, and 4
  chains* #footnote[
    the defaults of RStan, CmdStanR and CmdStanPy. CmdStan, which the examples of
    this course use, runs a single chain unless we ask for more.
  ]) are usually enough.
]

#slide(title: [What To Do If the Markov Chains Do Not Converge?])[
  #v(4em)

  #quote(
    block: true,
    attribution: [#cite(<gelmanFolkTheoremStatistical2008>, form: "prose")],
  )[
    When you have computational problems, often there’s a problem with your model.
  ]
]

#slide(title: [What To Do If the Markov Chains Do Not Converge?])[
  If you are experiencing convergence issues, *and you've ruled out that something
  is wrong with your model*, here are a few steps to try
  #footnote[
    besides that, it may be worth doing a QR decomposition in the data matrix $bold(X)$,
    thus having an orthogonal basis (non-correlated) for the sampler to explore.
    This makes the target distribution's geometry much friendlier, in the
    topological/geometrical sense, for the MCMC sampler to explore. Check the backup
    slides.
  ].

  Here listed in increasing complexity:

  1. *Increase the number of iterations*: a low ESS, or an $hat(R)$ slightly above
    the threshold, can be fixed by running the chains for longer (remember that
    the usual default is 2,000 iterations, half of them warmup, and 4 chains).
    This does not fix divergent transitions.
]

#slide(title: [What To Do If the Markov Chains Do Not Converge?])[
  2. *Change the HMC's warmup adaptation routine*: make the HMC sampler to be more
    conservative in the proposals. This can be changed by increasing the
    hyperparameter *target average acceptance statistic* ($δ$, a.k.a.
    `adapt_delta`)
    #footnote[
      Stan's default is 0.8 and Turing's default is 0.65.
    ]. It must be strictly less than $1.0$. Any value above the default (e.g.
    $0.9$, $0.95$, $0.99$) is more conservative, at the cost of smaller step sizes
    and longer run times.

  3. *Model reparameterization*: switch between the centered parameterization
    (CP) and the non-centered parameterization (NCP). NCP works better when the
    data say little about each group, CP when there is plenty of data per group.
]

#slide(title: [What To Do If the Markov Chains Do Not Converge?])[
  4. *Collect more data*: sometimes the model is too complex and we need a higher
    sample size for stable estimates.

  5. *Rethink the model*: convergence issues with an adequate sample size might be
    due to incompatibility between priors and likelihood function(s). In this case
    you need to rethink the whole data generating process underlying the model, in
    which the model assumptions stem from.
]
