// Local port of the "clean" theme that shipped with polylux 0.3.1
// (themes/clean.typ, contributed by https://github.com/MarkBlyth), rebuilt on
// top of the polylux 0.4.0 primitives, which no longer ship any themes.
// Layout, sizes and colours are kept identical to the 0.3.1 version.

#import "@preview/polylux:0.4.0": *

// polylux' bare `slide` is shadowed by the themed `slide` below.
#let polylux-slide = slide

#let clean-footer = state("clean-footer", [])
#let clean-short-title = state("clean-short-title", none)
#let clean-color = state("clean-color", teal)
#let clean-logo = state("clean-logo", none)
#let clean-html-logo = state("clean-html-logo", none)

// Re-exported helpers that used to live in polylux' `utils` module.
#let side-by-side = toolbox.side-by-side

// Outline of all sections registered by `new-section-slide`.
#let polylux-outline(enum-args: (:), padding: 0pt) = toolbox.all-sections(
  (sections, current) => pad(padding, enum(..enum-args, ..sections)),
)

// Scale `body` (keeping its aspect ratio) so that it fits into `height`
// (which may be a fraction such as `1fr`) and the available width.
// Port of polylux 0.3.1 `utils.fit-to-height`.
#let fit-to-height(height, width: none, prescale-width: none, body) = {
  v(1em)
  block(height: height, width: 100%, layout(container-size => {
    let to-abs(size, dim) = if type(size) == ratio {
      dim * size
    } else if type(size) == relative {
      dim * size.ratio + size.length.to-absolute()
    } else {
      size.to-absolute()
    }
    let initial-width = if prescale-width == none {
      calc.min(container-size.width, measure(body).width)
    } else {
      to-abs(prescale-width, container-size.width)
    }
    let boxed-content = box(width: initial-width, body)
    let max-width = if width == none {
      container-size.width
    } else {
      to-abs(width, container-size.width)
    }
    let size = measure(boxed-content)
    let ratio = (
      calc.min(
        container-size.height / size.height,
        max-width / size.width,
      )
        * 100%
    )
    scale(x: ratio, y: ratio, origin: top + left, reflow: true, boxed-content)
  }))
}

// HTML DECK
//
// In HTML export (`target()` is "html", see html-deck.typ), every slide is a
// `section` with an `h2` title and, in place of a page, an `html.frame` that
// draws the page as the PDF has it: an SVG of the same size, with the same
// margins, header, footer and footnotes. Inside a frame `target()` is "paged",
// so the content of the slides lays out as in the PDF.
//
// A slide can give `html-body`, content that the HTML deck shows as real HTML
// in place of the slide's body: the frame is then two bands, one with the
// header and the title and one with the footer, drawn as in the PDF, with
// the HTML between them (the MCMC animations of lecture 12 do), or, with
// `html-flow`, no frame at all but the title and the body as HTML (the
// bibliography does).

// The size of a page ("presentation-16-9" paper).
#let slide-width = 841.89pt
#let slide-height = 473.56pt

// polylux' slide counter, which `toolbox.slide-number` shows.
#let logical-slide = counter("logical-slide")

// The text of `body` without its footnotes, for the HTML title of a slide.
#let plain-text(body) = {
  if body == none {
    ""
  } else if type(body) == str {
    body
  } else if type(body) == symbol {
    str(body)
  } else if type(body) != content {
    ""
  } else if body.func() == footnote {
    ""
  } else if body.func() in (linebreak, [ ].func()) {
    " "
  } else if body.func() == smartquote {
    if body.double { "\"" } else { "'" }
  } else if body.has("text") {
    plain-text(body.text)
  } else if body.has("children") {
    body.children.map(plain-text).join()
  } else if body.has("body") {
    plain-text(body.body)
  } else {
    ""
  }
}

// A footnote's number, without the link to its entry that the PDF has: the
// HTML deck has no endnotes for it to lead to (`frame-footnotes` draws the
// entries in the frame instead).
#let frame-footnote-marker(it) = context {
  let at = if type(it.body) == label {
    query(it.body).first().location()
  } else {
    here()
  }
  h(0pt, weak: true)
  super(numbering(it.numbering, ..counter(footnote).at(at)))
}

// The entries of the footnotes `notes`, laid out as Typst lays them out at
// the bottom of a page.
#let frame-footnotes(notes) = {
  set par(spacing: 0pt)
  footnote.entry.separator
  for note in notes {
    v(footnote.entry.gap)
    footnote.entry(note)
  }
}

// `size` (a length, a ratio or both) relative to `whole`.
#let relative-to(size, whole) = if type(size) == ratio {
  size * whole
} else if type(size) == relative {
  size.ratio * whole + size.length
} else {
  size
}

// A page of the PDF as the frame of slide `n`: `body` in the page's content
// area, the header and the footer in its margins and the footnotes of the
// slide at the bottom of the content area, all placed as Typst places them
// on a page.
//
// On a page, footnotes take their space from what fractions of the remaining
// space (`1fr`) get, but not from the height that percentages are relative
// to. Here a spacer as high as the footnotes ends the body: `body` can be a
// function that puts the spacer it is given where its fractions are.
#let page-frame(
  n,
  margin: 0pt,
  header: none,
  footer: none,
  header-ascent: 30%,
  footer-descent: 30%,
  fill: white,
  body,
) = {
  let margin = if type(margin) == dictionary {
    (top: margin.top, bottom: margin.bottom, x: margin.x)
  } else {
    (top: margin, bottom: margin, x: margin)
  }
  let width = slide-width - 2 * margin.x
  let height = slide-height - margin.top - margin.bottom
  block(width: slide-width, height: slide-height, fill: fill, clip: true, {
    if header != none {
      let ascent = relative-to(header-ascent, margin.top)
      place(top + left, dx: margin.x, block(
        width: width,
        height: margin.top - ascent,
        align(bottom, header),
      ))
    }
    if footer != none {
      let descent = relative-to(footer-descent, margin.bottom)
      place(
        top + left,
        dx: margin.x,
        dy: slide-height - margin.bottom + descent,
        block(
          width: width,
          height: margin.bottom - descent,
          align(top, footer),
        ),
      )
    }
    context {
      // The slide's own footnotes; one that repeats another (its body is a
      // label) has no entry.
      let notes = query(footnote).filter(note => (
        type(note.body) != label
          and logical-slide.at(note.location()).first() == n
      ))
      let notes-height = if notes.len() > 0 {
        let entries = block(width: width, frame-footnotes(notes))
        measure(entries).height + footnote.entry.clearance.to-absolute()
      } else {
        0pt
      }
      // A block, which unlike `v` is not dropped at the end of a flow.
      let spacer = if notes.len() > 0 {
        block(height: notes-height, above: 0pt)
      }
      place(top + left, dx: margin.x, dy: margin.top, block(
        width: width,
        height: height,
        {
          show footnote: frame-footnote-marker
          if type(body) == function {
            body(spacer)
          } else {
            body
            spacer
          }
        },
      ))
      if notes.len() > 0 {
        let entries = block(width: width, frame-footnotes(notes))
        place(
          top + left,
          dx: margin.x,
          dy: slide-height - margin.bottom - measure(entries).height,
          entries,
        )
      }
    }
  })
}

// Marks a part that the page of the HTML deck with this slide must have once,
// whatever number of its slides need it, such as the styles and the script of
// the MCMC animations: html-deck.typ adds the parts that a page's slides mark
// (see `page-parts` there). Nothing in the PDF.
#let html-page-part(name) = [#metadata(name) <html-page-part>]

// The two bands of the frame of a slide whose body is HTML (see
// `html-slide`): `top`, as wide as the page, with the header in the top
// margin and then `body` (the title), and `bottom` with the footer, after the
// space `gap` that ends the body. The other arguments are those of
// `page-frame`. The bands draw no footnotes: an HTML body has its own.
#let page-bands(
  margin: 0pt,
  header: none,
  footer: none,
  header-ascent: 30%,
  footer-descent: 30%,
  fill: white,
  gap: 0pt,
  body,
) = {
  let width = slide-width - 2 * margin.x
  let upper = block(width: slide-width, fill: fill, {
    if header != none {
      let ascent = relative-to(header-ascent, margin.top)
      place(top + left, dx: margin.x, block(
        width: width,
        height: margin.top - ascent,
        align(bottom, header),
      ))
    }
    pad(top: margin.top, x: margin.x, block(width: width, body))
  })
  let descent = relative-to(footer-descent, margin.bottom)
  let lower = block(
    width: slide-width,
    height: gap + margin.bottom,
    fill: fill,
    if footer != none {
      place(top + left, dx: margin.x, dy: gap + descent, block(
        width: width,
        height: margin.bottom - descent,
        align(top, footer),
      ))
    },
  )
  (top: upper, bottom: lower)
}

#let percent-of(length, whole) = (
  str(calc.round(length / whole * 100, digits: 4)) + "%"
)

// Slide `kind` in the HTML deck: a `section` with the slide's number as its
// id, an `h2` with its title (only for screen readers and the document's
// outline when the frame shows it) and the frame that `frame(n)` draws.
// `overlay` is an image to draw over the frame: (src: its URL, x: and y: the
// position of its top left corner, width: and height: its size).
//
// With `html-body`, the slide's body is that content as real HTML: between
// the `bands` (from `page-bands`), with `margin-x` on its sides and 1em as
// large as `em` on the slide, or, without `bands`, under the title as HTML.
#let html-slide(
  kind,
  title: none,
  html-body: none,
  bands: none,
  margin-x: 0pt,
  em: 1em,
  overlay: none,
  frame,
) = {
  logical-slide.step()
  let framed = html-body != none and bands != none
  let flow = html-body != none and bands == none
  context {
    let n = logical-slide.get().first()
    let id = "slide-" + str(n)
    let name = plain-text(title).trim()
    let heading-text = if name == "" { "Slide " + str(n) } else { name }
    // A `div` with the image as its background: Typst would wrap an `img` in
    // a paragraph. In a frame of bands, whose height varies, its top is a
    // margin, which is relative to the width like the rest.
    let overlay-div = if overlay != none {
      html.elem("div", attrs: (
        class: "overlay",
        style: "left: "
          + percent-of(overlay.x, slide-width)
          + if framed {
            "; top: 0; margin-top: " + percent-of(overlay.y, slide-width)
          } else {
            "; top: " + percent-of(overlay.y, slide-height)
          }
          + "; width: "
          + percent-of(overlay.width, slide-width)
          + "; aspect-ratio: "
          + str(overlay.width.pt())
          + " / "
          + str(overlay.height.pt())
          + "; background-image: url(\""
          + overlay.src
          + "\")",
      ))
    }
    html.elem(
      "section",
      attrs: (
        id: id,
        class: "slide "
          + kind
          + if flow { " html" } else if framed { " html-body" },
        aria-labelledby: id + "-title",
        data-number: str(n),
      ),
      {
        html.elem(
          "h2",
          attrs: (
            id: id + "-title",
            class: if flow { "slide-title" } else { "visually-hidden" },
          ),
          heading-text,
        )
        html.elem(
          "a",
          attrs: (
            class: "permalink",
            href: "#" + id,
            aria-label: "Link to slide " + str(n),
          ),
          "#" + str(n),
        )
        if flow {
          html.elem("div", attrs: (class: "slide-body"), html-body)
        } else if framed {
          // The slide's text size as a length relative to the frame's width
          // (`cqw`: the frame is a container), for the deck's styles.
          let em-cqw = str(calc.round(
            em.to-absolute() / slide-width * 100,
            digits: 4,
          ))
          html.elem("div", attrs: (class: "frame"), {
            let band(body) = html.elem(
              "div",
              attrs: (class: "band", aria-hidden: "true"),
              html.frame(body),
            )
            band(bands.top)
            overlay-div
            html.elem(
              "div",
              attrs: (
                class: "frame-body",
                style: "--slide-em: "
                  + em-cqw
                  + "cqw; padding-inline: "
                  + percent-of(margin-x, slide-width),
              ),
              html-body,
            )
            band(bands.bottom)
          })
        } else {
          html.elem(
            "div",
            attrs: (
              class: "frame",
              role: "img",
              aria-label: "Slide " + str(n) + if name != "" { ": " + name },
            ),
            {
              html.frame(frame(n))
              overlay-div
            },
          )
        }
      },
    )
  }
}

#let clean-theme(
  aspect-ratio: "16-9",
  footer: [],
  short-title: none,
  logo: none,
  // The URL of the logo's file in the HTML deck, which then draws the logo
  // over the frames (see `html-slide`) instead of in each of them: a single
  // file instead of a copy in every slide's SVG.
  html-logo: none,
  color: teal,
  body,
) = {
  set page(
    paper: "presentation-" + aspect-ratio,
    margin: 0em,
    header: none,
    footer: none,
  )
  set text(size: 25pt)
  show footnote.entry: set text(size: .6em)

  clean-footer.update(footer)
  clean-color.update(color)
  clean-short-title.update(short-title)
  clean-logo.update(logo)
  clean-html-logo.update(html-logo)

  body
}

#let title-slide(
  title: none,
  subtitle: none,
  authors: (),
  date: none,
  watermark: none,
  secondlogo: none,
) = {
  let slide-body = context {
    let color = clean-color.get()
    let logo = clean-logo.get()
    let authors = if type(authors) in (str, content) {
      (authors,)
    } else {
      authors
    }

    if watermark != none {
      set image(width: 100%)
      place(watermark)
    }

    v(5%)
    grid(
      columns: (5%, 1fr, 1fr, 5%),
      [],
      if logo != none {
        set align(bottom + left)
        set image(height: 3em)
        logo
      } else {
        []
      },
      if secondlogo != none {
        set align(bottom + right)
        set image(height: 3em)
        secondlogo
      } else {
        []
      },
      [],
    )

    v(-10%)
    align(center + horizon)[
      #block(
        stroke: (y: 1mm + color),
        inset: 1em,
        breakable: false,
        [
          #text(1.3em)[*#title*] \
          #{
            if subtitle != none {
              parbreak()
              text(.9em)[#subtitle]
            }
          }
        ],
      )
      #set text(size: .8em)
      #grid(
        columns: (1fr,) * calc.min(authors.len(), 3),
        column-gutter: 1em,
        row-gutter: 1em,
        ..authors
      )
      #v(1em)
      #date
    ]
  }
  context if target() == "html" {
    html-slide("title", title: title, n => page-frame(n, slide-body))
  } else {
    polylux-slide(slide-body)
  }
}

// `level` is the level of the title's heading in the PDF's bookmarks: 2 for a
// slide of a section (see `new-section-slide`), 1 for a slide that stands on
// its own after the sections, such as the bibliography.
//
// `html-body`, if given, is content that the HTML deck shows as real HTML in
// place of the slide's body, between its header and title and its footer
// (drawn as in the PDF), in the slide's box; with `html-flow: true`, the deck
// shows the title and `html-body` as HTML instead, which grows with its
// content. The PDF ignores both.
#let slide(title: none, level: 2, html-body: none, html-flow: false, body) = {
  // In the HTML deck with `html-logo`, the logo's place is left empty for
  // the image that `html-slide` draws there.
  let header-with(logo-slot: false) = align(top, context {
    let color = clean-color.get()
    let logo = clean-logo.get()
    let short-title = clean-short-title.get()
    // polylux 0.4 registers sections as `link`s (so that the outline can
    // jump to them); the header shows the plain section name, like 0.3.1 did.
    let sections = state("polylux-sections", ()).get()
    let current-section = if sections.len() > 0 {
      let last = sections.last()
      if type(last) == content and last.func() == link {
        last.body
      } else {
        last
      }
    } else {
      []
    }

    show: block.with(
      stroke: (bottom: 1mm + color),
      width: 100%,
      inset: (y: .3em),
    )
    set text(size: .5em)

    grid(
      columns: (1fr, 1fr),
      if logo != none {
        set align(left)
        set image(height: 4em)
        if logo-slot {
          let size = measure(logo)
          box(width: size.width, height: size.height)
        } else {
          logo
        }
      } else {
        []
      },
      if short-title != none {
        align(horizon + right, grid(
          columns: 1,
          rows: 1em,
          gutter: .5em,
          short-title,
          current-section,
        ))
      } else {
        align(horizon + right, current-section)
      },
    )
  })
  let header = header-with()

  let footer = context {
    let color = clean-color.get()

    block(
      stroke: (top: 1mm + color),
      width: 100%,
      inset: (y: .3em),
      text(.5em, {
        clean-footer.get()
        h(1fr)
        toolbox.slide-number
      }),
    )
  }

  // Ignored in HTML export, where `page-frame` draws the page.
  set page(
    margin: (top: 4em, bottom: 2em, x: 1em),
    header: header,
    footer: footer,
    footer-descent: 1em,
    header-ascent: 1.5em,
  )

  // The slide's content in the HTML deck, where `spacer` (see `page-frame`)
  // follows the body.
  let html-content(spacer) = {
    if title != none {
      heading(level: 2, title)
    }
    pad(x: .0em, y: .5em, {
      body
      spacer
    })
  }

  let body = pad(x: .0em, y: .5em, body)

  let content = {
    if title != none {
      if level == 2 {
        heading(level: 2, title)
      } else {
        // Every title is drawn as a level-2 heading. For another level, an
        // invisible heading that takes no space makes the bookmark.
        place(hide(heading(level: level, title)))
        heading(level: 2, bookmarked: false, title)
      }
    }
    body
  }

  context if target() == "html" {
    let em = text.size
    let logo = clean-logo.get()
    let src = clean-html-logo.get()
    let overlay = if logo != none and src != none {
      // Where the header draws the logo: at the left margin, below the
      // header's inset, 4em high in the header's text of .5em.
      let size = measure({
        set text(size: .5em)
        set image(height: 4em)
        logo
      })
      (src: src, x: 1 * em, y: .3 * em, width: size.width, height: size.height)
    }
    let margin = (top: 4 * em, bottom: 2 * em, x: 1 * em)
    let page-header = if overlay == none {
      header
    } else {
      header-with(logo-slot: true)
    }
    html-slide(
      "content",
      title: title,
      html-body: html-body,
      // The title and the body's padding (see `html-content`) around the
      // HTML.
      bands: if html-body != none and not html-flow {
        page-bands(
          margin: margin,
          header: page-header,
          footer: footer,
          header-ascent: 1.5 * em,
          footer-descent: 1 * em,
          gap: .5em,
          {
            if title != none {
              heading(level: 2, title)
            }
            pad(top: .5em, block(width: 100%, height: 0pt))
          },
        )
      },
      margin-x: margin.x,
      em: em,
      overlay: overlay,
      n => page-frame(
        n,
        margin: margin,
        header: page-header,
        footer: footer,
        header-ascent: 1.5 * em,
        footer-descent: 1 * em,
        html-content,
      ),
    )
  } else {
    polylux-slide(content)
  }
}

#let focus-slide(background: teal, foreground: white, body) = {
  set page(fill: background, margin: 2em)
  let content = {
    set text(fill: foreground, size: 1.5em)
    v(.1fr)
    body
    v(.1fr)
  }
  context if target() == "html" {
    // The PDF resolves the page's margin of 2em in the text of the slide,
    // 1.5 times larger.
    let margin = 2 * 1.5 * text.size
    html-slide("focus", n => page-frame(
      n,
      margin: margin,
      fill: background,
      content,
    ))
  } else {
    polylux-slide(content)
  }
}

#let new-section-slide(name) = {
  set page(margin: 2em)
  let content = context {
    let color = clean-color.get()
    set align(center + horizon)
    show: block.with(stroke: (bottom: 1mm + color), inset: 1em)
    let size = 1.5 * text.size
    set text(size: size)
    // A level-1 heading, so that the PDF's bookmarks list the sections with
    // their slides (the level-2 headings of `slide`) nested under them. It is
    // drawn as plain bold text: the absolute size and the regular weight undo
    // the larger, bolder text that headings get by default.
    show heading: set text(size: size, weight: "regular")
    show heading: it => strong(it.body)
    heading(level: 1, name)
    toolbox.register-section(name)
  }
  context if target() == "html" {
    let margin = 2 * text.size
    html-slide("section", title: name, n => page-frame(
      n,
      margin: margin,
      content,
    ))
  } else {
    polylux-slide(content)
  }
}
