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

#let clean-theme(
  aspect-ratio: "16-9",
  footer: [],
  short-title: none,
  logo: none,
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
  polylux-slide(slide-body)
}

// `level` is the level of the title's heading in the PDF's bookmarks: 2 for a
// slide of a section (see `new-section-slide`), 1 for a slide that stands on
// its own after the sections, such as the bibliography.
#let slide(title: none, level: 2, body) = {
  let header = align(top, context {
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
        logo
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

  set page(
    margin: (top: 4em, bottom: 2em, x: 1em),
    header: header,
    footer: footer,
    footer-descent: 1em,
    header-ascent: 1.5em,
  )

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

  polylux-slide(content)
}

#let focus-slide(background: teal, foreground: white, body) = {
  set page(fill: background, margin: 2em)
  set text(fill: foreground, size: 1.5em)
  let content = {
    v(.1fr)
    body
    v(.1fr)
  }
  polylux-slide(content)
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
  polylux-slide(content)
}
