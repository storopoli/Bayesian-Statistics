// An HTML page that animates the four samplers of lecture 12, drawn with the
// same traces (traces.json) and the same helper (mcmc.typ) as the slides'
// figures, so that the two cannot drift apart. Build it with
//
//     typst compile --root slides --features html --format html \
//       slides/mcmc/animations.typ mcmc-animations.html
//
// Typst's HTML export is experimental: it prints a warning, and the Typst that
// the weekly flake.lock update brings in may change its behaviour. The Nix
// build compiles this page next to the slides, so the `Build Slides` check
// catches an update that breaks it.
//
// The animations themselves (their layers, captions, controls and legends)
// are made by animation.typ, which the HTML slides of lecture 12 share.

#import "animation.typ": animation, legend, point
#import "mcmc.typ": traces

#let repository = "https://github.com/storopoli/Bayesian-Statistics"
#let demo = "https://chi-feng.github.io/mcmc-demo/"
#let demo-source = "https://github.com/chi-feng/mcmc-demo"
#let license = "https://creativecommons.org/licenses/by-sa/4.0/"

// The number of transitions that moved the chain.
#let moves(name) = {
  let samples = traces.at(name).samples
  samples.windows(2).filter(((p, q)) => p != q).len()
}

#let interactive(algorithm) = link(
  demo + "app.html?algorithm=" + algorithm + "&target=banana",
)[interactive version]

#let sampler(name, body) = html.elem(
  "section",
  attrs: (id: name, class: "sampler"),
  {
    html.elem("h2", traces.at(name).name)
    html.elem("p", body)
    animation(name)
    legend(name)
  },
)

#let percent(k, n) = str(calc.round(100 * k / n)) + "%"

#set document(
  title: [MCMC samplers, step by step: Bayesian Statistics],
  description: [Animations of Metropolis-Hastings, Gibbs, HMC and NUTS on a banana-shaped density, from lecture 12 of a Bayesian statistics course.],
)

// The figures' labels in the font of the slides.
#set text(font: "Fira Sans")

#html.elem("style", read("animations.css") + read("player.css"))

#html.elem("header", attrs: (class: "site"), html.elem(
  "div",
  attrs: (class: "inner"),
  {
    html.elem("p", attrs: (class: "course"), link(
      repository,
    )[Bayesian Statistics: a graduate course])
    html.elem("h1")[MCMC samplers, step by step]
  },
))

#html.elem("main", {
  [
    These animations go with lecture 12 (Markov Chain Monte Carlo) of the
    #link(repository)[course's slides]. Four samplers each draw 1000 samples
    from the "banana" density of Chi Feng's #link(demo)[MCMC demo], starting
    from θ⁰ = #point(traces.start). The shaded regions hold 39%, 86% and 99%
    of the density. The first transitions play one step of the algorithm per
    frame; then the frames skip ahead until all 1000 samples are drawn.

    Use the buttons or the slider under each animation to play it, step
    through it or jump to any frame.
  ]

  html.elem("nav", attrs: (aria-label: "Samplers"), html.elem("ul", {
    for (name, title) in (
      ("mh", "Metropolis-Hastings"),
      ("gibbs", "Gibbs"),
      ("hmc", "HMC"),
      ("nuts", "NUTS"),
    ) {
      html.elem("li", link("#" + name, title))
    }
  }))

  sampler(
    "mh",
    [
      Each transition proposes a point θ\* from a normal centered on the
      current state, θ\* \~ Normal(θ, I), and accepts it with probability
      min(r, 1). Watch how often a proposal lands where the density is low and
      is rejected, leaving the chain where it was: here
      #percent(moves("mh"), 1000) of the 1000 proposals are accepted, so
      consecutive samples are highly correlated and the chain takes many
      transitions to explore the banana (#interactive("RandomWalkMH")).
    ],
  )

  sampler(
    "gibbs",
    [
      Gibbs sampling has no acceptance/rejection rule: each transition draws
      θ₁ from P(θ₁ | θ₂), then θ₂ from P(θ₂ | θ₁), and both draws are kept.
      Watch the moves: one parameter at a time, horizontal then vertical,
      never diagonal, so the chain follows the curved banana in a staircase
      (#interactive("GibbsSampling")).
    ],
  )

  sampler(
    "hmc",
    [
      Each transition draws a random momentum φ and follows a trajectory of
      #traces.hmc.settings.leapfrog_steps leapfrog steps of size
      #traces.hmc.settings.step_size, which the gradient of the log density
      bends at every step; the end of the trajectory is accepted or rejected
      like a Metropolis proposal. Watch the first trajectories grow step by
      step and curve along the banana: the chain makes long moves that are
      still accepted, #percent(moves("hmc"), 1000) of the 1000 here
      (#interactive("HamiltonianMC")).
    ],
  )

  sampler(
    "nuts",
    [
      NUTS draws a momentum like HMC, with steps of size
      #traces.nuts.settings.step_size, but chooses the number of steps
      itself: it doubles a tree of leapfrog steps, forward or backward at
      random, until the trajectory makes a U-turn (a new subtree that makes
      one is discarded), then draws the next state from the valid tree with
      probability proportional to P(θ\* | y) P(φ\*). Watch the trees grow to
      different sizes in different parts of the banana. This is the
      multinomial NUTS of Stan and Turing; the #interactive("EfficientNUTS")
      of the demo uses the original slice sampling.
    ],
  )
})

#html.elem("footer", html.elem("div", attrs: (class: "inner"), [
  The text and figures of the
  #link(repository)[Bayesian Statistics slides] are licensed under
  #link(license)[CC BY-SA 4.0]. The target density and the samplers' settings
  reproduce #link(demo-source)[chi-feng/mcmc-demo] by Chi Feng (MIT License),
  whose #link(demo)[interactive version] runs these samplers live. This page
  is generated by Typst from the samplers' traces (`slides/mcmc/traces.json`),
  like the figures of the slides.
]))

#html.elem("script", read("player.js"))
