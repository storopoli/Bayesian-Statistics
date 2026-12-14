// The slides as HTML pages, made from the same parts as the PDF (deck.typ):
// an index with the slides before the first lecture, one page per lecture
// and the bibliography. Every slide is drawn by Typst as an SVG of its PDF
// page (see "HTML DECK" in theme.typ); html/deck.js adds a presenting mode.
// Build it with
//
//     typst compile --root slides --features bundle,html --format bundle \
//       slides/html-deck.typ slides-html
//
// which writes the pages and their assets to the directory slides-html.
//
// Typst's HTML and bundle exports are experimental: they print warnings, and
// the Typst that the scheduled flake.lock update brings in may change their
// behaviour. The Nix build makes this deck next to the PDF, so the `Build
// Slides` check catches an update that breaks it.
//
// Links between the pages are relative, so the deck works from any path. The
// PDF is linked as ../slides.pdf: next to the deck's directory, where both
// `nix build` (result/) and the site (.github/workflows/pages.yml) put it.

#import "deck.typ": *
#import "mcmc/animation.typ": clip-defs

#show: deck-setup

#let course = "Bayesian Statistics"
#let repository = "https://github.com/storopoli/Bayesian-Statistics"
#let license = "https://creativecommons.org/licenses/by-sa/4.0/"
#let pdf = "../slides.pdf"

// The pages, in order.
#let pages = (
  (page: "index.html", title: course, nav: "Introduction"),
  ..lectures.map(lecture => (
    page: lecture.page,
    title: lecture.title,
    nav: lecture.title,
  )),
  (page: "bibliography.html", title: "Bibliography", nav: "Bibliography"),
)

// The parts that a page has if its slides mark them (`html-page-part` in
// theme.typ): `head` before the slides, `foot` after them.
#let page-parts = (
  // The MCMC animations of lecture 12 (mcmc/animation.typ): their styles,
  // their clip paths where they are always rendered (see `clip-defs`) and
  // their player.
  mcmc-animation: (
    head: {
      html.elem("link", attrs: (rel: "stylesheet", href: "assets/player.css"))
      html.elem(
        "div",
        attrs: (class: "clip-defs", aria-hidden: "true"),
        clip-defs(),
      )
    },
    foot: html.elem("script", attrs: (src: "assets/player.js")),
  ),
)

// The parts that the slides of `page` mark, each once (in context).
#let parts-of(page) = (
  query(<html-page-part>)
    .filter(it => {
      let starts = query(selector(<deck-page>).before(it.location()))
      starts.len() > 0 and starts.last().value == page
    })
    .map(it => it.value)
    .dedup()
    .map(name => page-parts.at(name))
)

// The first and the last slide of page `i` (in context): each page marks its
// start with `<deck-page>` metadata.
#let slide-range(i) = {
  let starts = query(<deck-page>)
  let first = logical-slide.at(starts.at(i).location()).first() + 1
  let last = if i + 1 < starts.len() {
    logical-slide.at(starts.at(i + 1).location()).first()
  } else {
    logical-slide.final().first()
  }
  (first, last)
}

#let slides-text(range) = {
  let (first, last) = range
  if first == last {
    "Slide " + str(first)
  } else {
    "Slides " + str(first) + "–" + str(last)
  }
}

#let page-link(target, rel, body) = html.elem(
  "a",
  attrs: (href: target.page, rel: rel, class: rel),
  body,
)

// Links to the pages before and after page `i`. In presenting mode, going
// back from the first slide opens the previous page at its last slide
// (`data-present`).
#let page-nav(i, label) = html.elem(
  "nav",
  attrs: (class: "pages", aria-label: label),
  {
    if i > 0 {
      let previous = pages.at(i - 1)
      context html.elem(
        "a",
        attrs: (
          href: previous.page,
          rel: "prev",
          class: "prev",
          data-present: previous.page
            + "#slide-"
            + str(slide-range(i - 1).last()),
        ),
        {
          html.elem("span", attrs: (class: "dir"), "Previous")
          previous.nav
        },
      )
    }
    if i + 1 < pages.len() {
      page-link(pages.at(i + 1), "next", {
        html.elem("span", attrs: (class: "dir"), "Next")
        pages.at(i + 1).nav
      })
    }
  },
)

// Page `i` of the deck, with the slides `body` and, before them, `intro`.
#let deck-page(i, description, intro: none, body) = {
  let this = pages.at(i)
  document(
    this.page,
    title: if i == 0 { course } else { this.title + " · " + course },
    description: description,
    {
      html.elem("link", attrs: (rel: "stylesheet", href: "assets/deck.css"))
      context parts-of(this.page).map(part => part.head).join()
      html.elem("header", attrs: (class: "bar"), {
        html.elem("div", attrs: (class: "inner"), {
          html.elem("p", attrs: (class: "course"), {
            if i == 0 {
              link(repository)[A graduate course by Jose Storopoli]
            } else {
              html.elem("a", attrs: (href: "index.html"), course)
            }
          })
          html.elem("h1", this.title)
          context {
            let range = slide-range(i)
            html.elem("p", attrs: (class: "meta"), {
              slides-text(range)
              [ · ]
              html.elem(
                "a",
                attrs: (href: pdf + "#page=" + str(range.first())),
                "PDF",
              )
            })
          }
          html.elem(
            "button",
            attrs: (
              class: "present",
              type: "button",
              hidden: "",
              aria-keyshortcuts: "P",
              title: "Present the slides (P)",
            ),
            "Present",
          )
        })
      })
      intro
      // The slides are children of the body: a page set rule (the theme's)
      // is an error inside an HTML element, while the body ignores it.
      [#metadata(this.page) <deck-page>]
      body
      html.elem("footer", attrs: (class: "site"), html.elem(
        "div",
        attrs: (class: "inner"),
        {
          page-nav(i, "Pages")
          html.elem("p")[
            The text and images of these slides are licensed under
            #link(license)[CC BY-SA 4.0]. They are drawn by Typst from
            #link(repository)[their source], which also makes the
            #html.elem("a", attrs: (href: pdf))[PDF].
          ]
        },
      ))
      context parts-of(this.page).map(part => part.foot).join()
      html.elem("script", attrs: (src: "assets/deck.js"))
    },
  )
}

#deck-page(
  0,
  [Slides of a Bayesian statistics graduate course, with Stan and Turing code
    for every model.],
  intro: html.elem("nav", attrs: (class: "toc", aria-labelledby: "toc"), {
    html.elem("h2", attrs: (id: "toc"), "Lectures")
    html.elem("ol", context {
      for (j, lecture) in lectures.enumerate() {
        html.elem("li", {
          html.elem("a", attrs: (href: lecture.page), lecture.title)
          html.elem("span", attrs: (class: "meta"), slides-text(slide-range(
            j + 1,
          )))
        })
      }
    })
    html.elem("p", {
      html.elem("a", attrs: (href: "bibliography.html"), "Bibliography")
      [ · ]
      html.elem("a", attrs: (href: pdf), "All slides as a PDF")
    })
  }),
  front-matter,
)

#for (j, lecture) in lectures.enumerate() {
  deck-page(
    j + 1,
    [#lecture.title: slides of a Bayesian statistics graduate course.],
    {
      include lecture.file
      // The page's title is the name of the lecture's section slide.
      context {
        let section = query(heading.where(level: 1)).filter(it => {
          let starts = query(selector(<deck-page>).before(it.location()))
          starts.len() > 0 and starts.last().value == lecture.page
        })
        assert(
          section.len() > 0
            and plain-text(section.first().body) == lecture.title,
          message: lecture.file
            + " must begin with a section slide named \""
            + lecture.title
            + "\" (see `lectures` in deck.typ)",
        )
      }
    },
  )
}

#deck-page(
  pages.len() - 1,
  [The references of the slides of a Bayesian statistics graduate course.],
  bibliography-slide,
)

#asset("assets/deck.css", read("html/deck.css"))
#asset("assets/deck.js", read("html/deck.js"))
#asset("assets/player.css", read("mcmc/player.css"))
#asset("assets/player.js", read("mcmc/player.js"))
#asset(
  "assets/juliadatascience_white.png",
  read("images/logos/juliadatascience_white.png", encoding: none),
)
