// The parts of the deck that the PDF (slides.typ) and the HTML deck
// (html-deck.typ) share: the theme and styles, the slides before the first
// lecture, the lectures and the bibliography.

#import "@preview/polylux:0.4.0": *
#import "theme.typ": *
#import "utils.typ": *

#let deck-setup(body) = {
  show: clean-theme.with(
    footer: [Bayesian Statistics, Jose Storopoli],
    short-title: [Bayesian Statistics],
    logo: image("images/logos/juliadatascience_white.png"),
    // Written by html-deck.typ.
    html-logo: "assets/juliadatascience_white.png",
    color: julia-purple,
  )

  // customizations
  set bibliography(style: "harvard-cite-them-right")
  set footnote(numbering: "i")
  show link: set text(rgb("4063d8"))
  set text(font: "Fira Sans", size: 20pt)
  // show heading: set text(font: "Vollkorn")
  show raw: set text(font: "Fira Mono", size: 20pt)
  show cite: set text(fill: julia-blue)

  body
}

#let front-matter = {
  title-slide(
    title: [Bayesian Statistics],
    // subtitle: [TODO],
    authors: [Jose Storopoli],
  )

  focus-slide(background: julia-purple)[
    #align(center)[#image("images/memes/main.jpg")]
  ]

  slide(title: "License")[
    #v(2em)

    #align(center)[
      The text and images from these slides have a

      #link("https://creativecommons.org/licenses/by-sa/4.0/deed.en")[
        Attribution-ShareAlike 4.0 International (CC BY-SA 4.0)
      ]

      #v(1.5em)

      #image("images/badges/cc-by-sa.svg", width: 20%)

      #v(1.5em)

      All links are in #text(julia-blue)[blue]. Feel free to click on them.
    ]
  ]

  slide(title: [Outline])[
    #text(size: 14pt)[
      #polylux-outline()
    ]
  ]
}

// The lectures, in order: each file begins with a `new-section-slide` whose
// name is the lecture's title. `page` is the name of its page in the HTML
// deck.
#let lectures = (
  (file: "00-tools.typ", title: "Tools"),
  (file: "01-bayesian_statistics.typ", title: "Bayesian Statistics"),
  (
    file: "02-statistical_distributions.typ",
    title: "Statistical Distributions",
  ),
  (file: "03-priors.typ", title: "Priors"),
  (file: "04-bayesian_workflow.typ", title: "Bayesian Workflow"),
  (file: "05-linear_regression.typ", title: "Linear Regression"),
  (file: "06-logistic_regression.typ", title: "Logistic Regression"),
  (file: "07-ordinal_regression.typ", title: "Ordinal Regression"),
  (file: "08-poisson_regression.typ", title: "Poisson Regression"),
  (file: "09-robust_regression.typ", title: "Robust Regression"),
  (file: "10-sparse_regression.typ", title: "Sparse Regression"),
  (file: "11-hierarchical_models.typ", title: "Hierarchical Models"),
  (
    file: "12-mcmc.typ",
    title: "Markov Chain Monte Carlo (MCMC) and Model Metrics",
  ),
  (
    file: "13-latent_variables.typ",
    title: "Latent Variables and Marginalization",
  ),
  (file: "14-model_comparison.typ", title: "Model Comparison"),
  (file: "backup_slides.typ", title: "Backup Slides"),
).map(lecture => (
  ..lecture,
  page: lecture.file.replace(".typ", ".html"),
))

// One slide whose page grows to hold all references in the PDF; the HTML deck
// shows them as HTML.
#let references = bibliography(title: none, "references.yml")
#let bibliography-slide = slide(
  title: "Bibliography",
  level: 1,
  html-body: references,
  html-flow: true,
  references,
)
