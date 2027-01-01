// Draws the sampler traces of traces.json (written by samplers.jl) on the
// "banana" target of chi-feng/mcmc-demo (MIT License, Copyright (c) 2016 Chi
// Feng).
//
// A figure has two layers with the same geometry: the background (the axes
// and the density contours) and an overlay with the state of a sampler after
// one of its events. `mcmc-figure` draws either layer alone or both, always
// with the same size and the plot window in the same place, so that frames
// can be stacked.
//
// Events: every transition of a chain is one or more events (see
// `mcmc-events`). The first transitions of each chain are recorded in detail
// and split into the steps of the algorithm; the rest are one event each.
//
// The animations (animations.typ) draw many overlays, so the functions below
// take `compact: true` to draw dots as a few round-capped paths instead of
// one circle each, which is much smaller in SVG. It changes the drawing, not
// what it shows, and the slides leave it off.

#import "@preview/cetz:0.5.2"
#import "../utils.typ": julia-blue, julia-green, julia-purple, julia-red

#let traces = json("traces.json")

#let window = traces.target.window

// Data coordinates map one to one to canvas units. The canvas always spans
// `margin` units beyond the window on every side, so its size does not depend
// on what is drawn; a clipped box then shows only the window.
#let margin = 50

#let clamp(p) = p.map(v => calc.clamp(v, -margin + 1, margin - 1))

// The stages of a detailed transition. NUTS has one stage per doubling.
#let stages(name, transition) = {
  if name == "mh" {
    ("propose", "decide")
  } else if name == "gibbs" {
    ("update-1", "update-2")
  } else if name == "hmc" {
    ("momentum", "trajectory", "decide")
  } else {
    ("momentum",) + transition.doublings.map(_ => "doubling") + ("select",)
  }
}

// The events of a chain, in order. Each is a dictionary with the transition
// (1 for the first), the stage and, for a NUTS doubling, its index (from 0).
// Transitions without details have the single stage "sample".
#let mcmc-events(name) = {
  let chain = traces.at(name)
  let events = ()
  for (i, transition) in chain.transitions.enumerate() {
    let doubling = 0
    for stage in stages(name, transition) {
      if stage == "doubling" {
        events.push((transition: i + 1, stage: stage, doubling: doubling))
        doubling += 1
      } else {
        events.push((transition: i + 1, stage: stage))
      }
    }
  }
  for t in range(chain.transitions.len() + 1, chain.samples.len()) {
    events.push((transition: t, stage: "sample"))
  }
  events
}

// The last event of transition `t`, after which the chain is at sample `t`.
#let mcmc-after(name, t) = {
  let chain = traces.at(name)
  if t <= chain.transitions.len() {
    let stage = stages(name, chain.transitions.at(t - 1)).last()
    (transition: t, stage: stage)
  } else {
    (transition: t, stage: "sample")
  }
}

#let is-final(stage) = stage in ("decide", "update-2", "select", "sample")

// The marks of the figures, in canvas units (the figure's unit long). Each
// takes `faded` to draw an earlier transition in lighter colors.
#let sample-color = julia-blue
#let accept-color = julia-green
#let reject-color = julia-red
#let momentum-color = julia-purple

#let fade(color, faded) = if faded { color.transparentize(65%) } else { color }
#let stroke-of(color, faded, dash: none) = (
  paint: fade(color, faded),
  thickness: if faded { 0.7pt } else { 1.1pt },
  dash: dash,
)
#let arrow-of(color, faded) = (
  end: "stealth",
  fill: fade(color, faded),
  stroke: fade(color, faded),
  scale: 0.8,
)

#let dot(p, color, radius: 0.08) = {
  cetz.draw.circle(clamp(p), radius: radius, fill: color, stroke: none)
}

#let mark-sample(p) = dot(p, sample-color.transparentize(35%))

#let mark-current(p) = cetz.draw.circle(
  clamp(p),
  radius: 0.2,
  fill: black,
  stroke: (paint: white, thickness: 0.8pt),
)

#let mark-cross(p, color, faded: false, size: 0.2) = {
  import cetz.draw: line
  let (x, y) = clamp(p)
  let s = (
    paint: fade(color, faded),
    thickness: if faded { 1pt } else { 1.6pt },
  )
  line((x - size, y - size), (x + size, y + size), stroke: s)
  line((x - size, y + size), (x + size, y - size), stroke: s)
}

// An arrow from `from` to `to`.
#let mark-arrow(from, to, color, faded: false, dash: none) = cetz.draw.line(
  clamp(from),
  clamp(to),
  stroke: stroke-of(color, faded, dash: dash),
  mark: arrow-of(color, faded),
)

// MH: a proposal not yet decided, an accepted and a rejected one.
#let mark-proposal(from, p, faded: false) = {
  mark-arrow(from, p, black, faded: faded, dash: "dashed")
  cetz.draw.circle(
    clamp(p),
    radius: 0.15,
    stroke: stroke-of(black, faded),
    fill: white,
  )
}
#let mark-accepted(from, p, faded: false) = mark-arrow(
  from,
  p,
  accept-color,
  faded: faded,
)
#let mark-rejected(from, p, faded: false) = {
  cetz.draw.line(clamp(from), clamp(p), stroke: stroke-of(
    reject-color,
    faded,
    dash: "dashed",
  ))
  mark-cross(p, reject-color, faded: faded)
}

// HMC and NUTS: the momentum drawn at `from` (as a displacement in θ), and a
// stretch of leapfrog steps, with a dot at every step unless faded.
#let mark-momentum(from, φ, faded: false) = {
  let (x, y) = from
  let (u, v) = φ
  cetz.draw.line(
    clamp(from),
    clamp((x + u, y + v)),
    stroke: (paint: fade(momentum-color, faded), thickness: 2pt),
    mark: arrow-of(momentum-color, faded),
  )
}
// Opaque dots as one path of round-capped strokes, for `compact`. Each is
// a stroke of (almost) zero length, which SVG draws as a dot; a stroke of
// length zero would be dropped.
#let compact-dots(points, color, radius: 0.06) = cetz.draw.merge-path(
  join: false,
  stroke: (paint: color, thickness: 2 * radius, cap: "round"),
  fill: none,
  for p in points {
    let (x, y) = clamp(p)
    cetz.draw.line((x, y), (x + 1e-12, y))
  },
)
#let mark-leapfrog(
  points,
  color,
  faded: false,
  dash: none,
  head: false,
  compact: false,
) = {
  cetz.draw.line(
    ..points.map(clamp),
    stroke: stroke-of(color, faded, dash: dash),
    mark: if head and not faded { arrow-of(color, faded) },
  )
  if not faded {
    if compact {
      compact-dots(points.slice(1), color)
    } else {
      for p in points.slice(1) { dot(p, color, radius: 0.06) }
    }
  }
}
// HMC and NUTS: where a transition started.
#let mark-start(p) = cetz.draw.circle(
  clamp(p),
  radius: 0.17,
  fill: white,
  stroke: (paint: black, thickness: 1.1pt),
)

// The 1, 2 and 3 standard deviation contours of the normal on y, mapped to
// θ. They enclose the 39%, 86% and 99% highest-density regions of the
// banana, because θ ↦ y has a Jacobian of 1.
#let contour(c, n: 160) = {
  let (a, b) = (traces.target.a, traces.target.b)
  let (m1, m2) = traces.target.mean
  let r = traces.target.cov.at(0).at(1)
  range(n).map(i => {
    let t = 2 * calc.pi * i / n
    let y1 = m1 + c * calc.cos(t)
    let y2 = m2 + c * (r * calc.cos(t) + calc.sqrt(1 - r * r) * calc.sin(t))
    let x1 = a * y1
    clamp((x1, (y2 - a * b * (x1 * x1 + a * a)) / a))
  })
}

// The background layer: the density contours, as plain Typst polygons (a
// cetz canvas per figure costs more), in a box of the window's size with
// `unit` per data unit.
#let mcmc-background(unit) = {
  let (x0, x1) = window.x
  let (y0, y1) = window.y
  for c in (3, 2, 1) {
    place(top + left, polygon(
      fill: julia-purple.transparentize(88%),
      stroke: (paint: julia-purple.transparentize(40%), thickness: 0.6pt),
      ..contour(c).map(((x, y)) => ((x - x0) * unit, (y1 - y) * unit)),
    ))
  }
}

// NUTS: doubling `j` of transition `tr` from `from`, as a stretch of leapfrog
// steps from the end of the tree that it extends.
#let nuts-doubling(tr, from, j, faded: false, compact: false) = {
  // Each doubling extends the tree from its forward or backward end.
  let side(d) = if d.direction > 0 { "forward" } else { "backward" }
  let ends = (forward: from, backward: from)
  for d in tr.doublings.slice(0, j) { ends.insert(side(d), d.points.last()) }
  let d = tr.doublings.at(j)
  let discarded = d.outcome in ("subtree_uturn", "divergence")
  mark-leapfrog(
    (ends.at(side(d)),) + d.points,
    if discarded { reject-color } else { sample-color },
    faded: faded,
    dash: if discarded { "dashed" } else { none },
    // An arrowhead where the doubling ends shows its direction.
    head: true,
    compact: compact,
  )
}

// What happened in transition `t`, up to and including `stage` (all of it
// for `stage: none`). For HMC, `step` stops the trajectory after that many
// leapfrog steps.
#let mechanics(
  name,
  t,
  stage: none,
  doubling: none,
  step: none,
  faded: false,
  compact: false,
) = {
  let chain = traces.at(name)
  let tr = chain.transitions.at(t - 1)
  let from = chain.samples.at(t - 1)
  let order = stages(name, tr)
  // Index of the last stage to draw; NUTS doubling j is stage j + 1.
  let upto = if stage == none {
    order.len() - 1
  } else if stage == "doubling" {
    doubling + 1
  } else {
    order.position(s => s == stage)
  }

  if name == "mh" {
    if upto == 0 {
      mark-proposal(from, tr.proposal, faded: faded)
    } else if tr.accepted {
      mark-accepted(from, tr.proposal, faded: faded)
    } else {
      mark-rejected(from, tr.proposal, faded: faded)
    }
  } else if name == "gibbs" {
    let points = (from,) + tr.updates.slice(0, upto + 1)
    for i in range(points.len() - 1) {
      mark-arrow(points.at(i), points.at(i + 1), accept-color, faded: faded)
    }
  } else if name == "hmc" {
    if upto >= 1 {
      let rejected = upto == 2 and not tr.accepted
      mark-leapfrog(
        if step == none { tr.path } else { tr.path.slice(0, step + 1) },
        if rejected { reject-color } else { sample-color },
        faded: faded,
        compact: compact,
      )
    }
    if upto == 2 {
      if not tr.accepted {
        mark-cross(tr.path.last(), reject-color, faded: faded)
      }
    }
    if not faded {
      mark-start(from)
      mark-momentum(from, tr.momentum)
    }
  } else if name == "nuts" {
    for j in range(calc.min(upto, tr.doublings.len())) {
      nuts-doubling(tr, from, j, faded: faded, compact: compact)
    }
    if not faded {
      mark-start(from)
      mark-momentum(from, tr.momentum)
    }
  }
}

// The overlay layer: the state of chain `name` after `event` (an element of
// `mcmc-events(name)`, or `mcmc-after(name, t)`), for `mcmc-figure`. It is a
// dictionary: the samples so far, which `mcmc-figure` draws as plain Typst
// circles (a thousand cetz circles take seconds), and a cetz drawing of the
// rest, drawn on top of them.
// - `trail`: also draw the details of up to this many earlier transitions,
//   faded unless `fade-trail` is false;
// - `path`: join the samples so far in order;
// - `samples`: draw the samples so far as dots;
// - `compact`: see the top of this file.
#let mcmc-overlay(
  name,
  event,
  trail: 0,
  fade-trail: true,
  path: false,
  samples: true,
  compact: false,
) = {
  let chain = traces.at(name)
  let t = event.transition
  let done = if is-final(event.stage) { t } else { t - 1 }
  let visited = chain.samples.slice(0, done + 1)
  let drawing = {
    if path {
      // Gibbs moves one coordinate at a time: a staircase.
      let points = (visited.first(),)
      for (p, q) in visited.windows(2) {
        if name == "gibbs" { points.push((q.at(0), p.at(1))) }
        points.push(q)
      }
      cetz.draw.line(
        ..points.map(clamp),
        stroke: (paint: sample-color.transparentize(40%), thickness: 0.6pt),
      )
    }
    let detailed = chain.transitions.len()
    for s in range(calc.max(1, t - trail), calc.min(t, detailed + 1)) {
      mechanics(name, s, faded: fade-trail, compact: compact)
    }
    if t <= detailed and event.stage != "sample" {
      mechanics(
        name,
        t,
        stage: event.stage,
        doubling: event.at("doubling", default: none),
        step: event.at("step", default: none),
        compact: compact,
      )
    }
    mark-current(chain.samples.at(done))
  }
  (samples: if samples { visited } else { () }, drawing: drawing)
}

// For the animations: what a non-final event of a detailed HMC or NUTS
// transition adds to the figure, on top of what the transition's earlier
// events added, as an overlay. Together they draw what `mcmc-overlay` draws
// for the event, in the same order (all leapfrog steps first). The momentum
// draw adds the start, the momentum and the current state; a stretch of
// leapfrog steps adds them (with `step`, only that step) and a doubling its
// own steps.
#let mcmc-piece(name, event) = {
  let chain = traces.at(name)
  let t = event.transition
  let tr = chain.transitions.at(t - 1)
  let from = chain.samples.at(t - 1)
  let drawing = if event.stage == "momentum" {
    mark-start(from)
    mark-momentum(from, tr.momentum)
    mark-current(from)
  } else if event.stage == "trajectory" {
    let k = event.at("step", default: none)
    mark-leapfrog(
      if k == none { tr.path } else { tr.path.slice(k - 1, k + 1) },
      sample-color,
      compact: true,
    )
  } else if event.stage == "doubling" {
    nuts-doubling(tr, from, event.doubling, compact: true)
  } else {
    panic("not a non-final HMC or NUTS event: " + repr(event))
  }
  // `above`: stack it above the leapfrog steps, as `mechanics` draws it.
  (samples: (), drawing: drawing, above: event.stage == "momentum")
}

// An overlay with only what an animation frame adds for good: samples
// `first` to `last` and, if `trail` is a transition, its details faded.
// Unlike `mcmc-overlay`, it has no current state.
#let mcmc-increment(name, first, last, trail: none) = (
  samples: traces.at(name).samples.slice(first, last + 1),
  drawing: if trail != none {
    mechanics(name, trail, faded: true, compact: true)
  },
)

// A figure of width `width`: the axes, the background (`background: true`)
// and `overlay` (the result of `mcmc-overlay` or `mcmc-increment`, or none).
// `axes: false` keeps the axes' space but leaves them blank, for an overlay
// drawn on its own. `compact` draws the samples as in `compact-dots`.
#let mcmc-figure(
  width: 8cm,
  background: true,
  overlay: none,
  axes: true,
  label-size: 13pt,
  compact: false,
) = {
  let (x0, x1) = window.x
  let (y0, y1) = window.y
  set text(size: label-size)
  let show-axes(body) = if axes { body } else { hide(body) }
  // The width of the y tick labels and axis label, so that the plot window
  // gets the rest.
  let gutter = 0.3em
  layout(_ => {
    let label-width = (
      measure(text(size: label-size)[$θ_2$ #h(0.2em) −4]).width + gutter
    )
    let unit = (width - label-width) / (x1 - x0)
    let (w, h) = ((x1 - x0) * unit, (y1 - y0) * unit)
    // A cetz layer, on a canvas of fixed size.
    let layer(body) = place(
      top + left,
      dx: -margin * unit,
      dy: -margin * unit,
      cetz.canvas(
        length: unit,
        {
          cetz.draw.rect(
            (x0 - margin, y0 - margin),
            (x1 + margin, y1 + margin),
            stroke: none,
          )
          body
        },
      ),
    )
    // The samples, as in `mark-sample`.
    let r = 0.08 * unit
    let color = sample-color.transparentize(35%)
    let to-box((x, y)) = ((x - x0) * unit, (y1 - y) * unit)
    let dots = if overlay != none and compact {
      // One path per group of samples. In a group no two dots overlap, so
      // that overlapping (translucent) dots still darken as separate shapes.
      let groups = ()
      for (x, y) in overlay.samples {
        let i = groups.position(g => g.all(((u, v)) => (
          calc.pow(u - x, 2) + calc.pow(v - y, 2) >= calc.pow(2 * 0.08, 2)
        )))
        if i == none {
          groups.push(((x, y),))
        } else {
          groups.at(i).push((x, y))
        }
      }
      for g in groups {
        place(top + left, curve(
          stroke: (paint: color, thickness: 2 * r, cap: "round"),
          ..g
            .map(p => {
              let (u, v) = to-box(p)
              (curve.move((u, v)), curve.line((u + 0.01pt, v)))
            })
            .flatten(),
        ))
      }
    } else if overlay != none {
      for (x, y) in overlay.samples {
        place(
          top + left,
          dx: (x - x0) * unit - r,
          dy: (y1 - y) * unit - r,
          circle(
            radius: r,
            fill: sample-color.transparentize(35%),
            stroke: none,
          ),
        )
      }
    }
    // Tick marks inside the frame, every 2 units.
    let ticks = {
      let (t, s) = (0.2 * unit, 0.6pt)
      for x in range(int(x0), int(x1) + 1, step: 2) {
        let dx = (x - x0) * unit
        place(top + left, dx: dx, line(length: t, angle: 90deg, stroke: s))
        place(top + left, dx: dx, dy: h - t, line(
          length: t,
          angle: 90deg,
          stroke: s,
        ))
      }
      for y in range(int(y0) + 1, int(y1) + 1, step: 2) {
        let dy = (y1 - y) * unit
        place(top + left, dy: dy, line(length: t, stroke: s))
        place(top + left, dx: w - t, dy: dy, line(length: t, stroke: s))
      }
    }
    let area = box(
      width: w,
      height: h,
      clip: true,
      stroke: if axes { 0.8pt } else { none },
      {
        if background { mcmc-background(unit) }
        if overlay != none {
          dots
          if overlay.drawing != none { layer(overlay.drawing) }
        }
        if axes { ticks }
      },
    )
    let y-ticks = box(width: label-width - gutter, height: h, {
      for y in range(int(y0) + 1, int(y1) + 1, step: 2) {
        place(
          right + horizon,
          dy: (y1 - y) * unit - h / 2,
          str(y).replace("-", "−"),
        )
      }
      place(left + horizon, $θ_2$)
    })
    let x-ticks = box(width: w, height: 1.2em, {
      for x in range(int(x0), int(x1) + 1, step: 2) {
        place(
          center + top,
          dx: (x - x0) * unit - w / 2,
          str(x).replace("-", "−"),
        )
      }
    })
    grid(
      columns: (label-width - gutter, w),
      column-gutter: gutter,
      row-gutter: 0.25em,
      show-axes(y-ticks), area,
      [], show-axes(stack(spacing: 0.25em, x-ticks, align(center, $θ_1$))),
    )
  })
}

// Three panels of chain `name` side by side, each a dictionary with the
// event to draw (`at`), the overlay's options (`trail`, `path`) and a
// `caption`.
#let mcmc-panels(name, panels, width: 100%, caption-size: 14pt) = layout(
  size => {
    let gap = 0.8em.to-absolute()
    let w = (size.width * width - gap * (panels.len() - 1)) / panels.len()
    grid(
      columns: (w,) * panels.len(),
      column-gutter: gap,
      row-gutter: 0.3em,
      ..panels.map(p => mcmc-figure(width: w, overlay: mcmc-overlay(
        name,
        p.at,
        trail: p.at("trail", default: 0),
        fade-trail: p.at("fade-trail", default: false),
        path: p.at("path", default: false),
      ))),
      ..panels.map(p => align(center, text(size: caption-size, p.caption))),
    )
  },
)

// Legend keys, drawn with the figures' own marks.
#let key-labels = (
  current: [current state],
  sample: [samples],
  proposal: [proposal],
  accepted: [accepted],
  rejected: [rejected],
  update: [draw from a full conditional],
  momentum: [momentum draw],
  trajectory: [leapfrog steps],
  doubling: [tree doubling],
  discarded: [discarded subtree],
  start: [start of the transition],
  density: [39%, 86% and 99% highest-density regions],
)

#let mcmc-key(kind) = box(baseline: 20%, cetz.canvas(length: 0.5cm, {
  import cetz.draw: *
  let (a, b) = ((0, 0), (1.6, 0))
  if kind == "current" {
    mark-current((0.8, 0))
  } else if kind == "sample" {
    for x in (0.3, 0.8, 1.3) { mark-sample((x, 0)) }
  } else if kind == "proposal" {
    mark-proposal(a, b)
  } else if (
    kind == "accepted"
  ) {
    mark-accepted(a, b)
  } else if kind == "rejected" {
    mark-rejected(a, b)
  } else if (
    kind == "update"
  ) {
    mark-arrow(a, b, accept-color)
  } else if kind == "momentum" {
    mark-momentum(a, b)
  } else if (
    kind == "trajectory"
  ) {
    mark-leapfrog(range(5).map(i => (0.4 * i, 0)), sample-color)
  } else if kind == "doubling" {
    mark-leapfrog(range(5).map(i => (0.4 * i, 0)), sample-color, head: true)
  } else if kind == "discarded" {
    mark-leapfrog(
      range(5).map(i => (0.4 * i, 0)),
      reject-color,
      dash: "dashed",
      head: true,
    )
  } else if kind == "start" {
    mark-start((0.8, 0))
  } else if kind == "density" {
    rect(
      (0, -0.35),
      (1.6, 0.35),
      fill: julia-purple.transparentize(70%),
      stroke: (
        paint: julia-purple.transparentize(40%),
        thickness: 0.6pt,
      ),
    )
  }
  // Keys share one size, whatever they draw.
  rect((-0.25, -0.35), (1.85, 0.35), stroke: none)
}))

// A legend row with a key and a label for each kind.
#let mcmc-legend(..kinds) = {
  kinds.pos().map(k => box[#mcmc-key(k) #key-labels.at(k)]).join(h(1.2em))
}
