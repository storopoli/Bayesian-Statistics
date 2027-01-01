// The animations of the four samplers of lecture 12, drawn with the same
// traces (traces.json) and the same helper (mcmc.typ) as the slides' figures,
// so that the two cannot drift apart. The MCMC animations page
// (animations.typ) and the slides of the HTML deck that show them
// (12-mcmc.typ) both make them here, and both play them with player.js and
// style them with player.css.
//
// Each animation is a stack of layers on the background (axes and density
// contours), each an inline SVG with the geometry of the figure. A layer is
// shown on frames `data-from` to `data-until` - 1 (to the end without
// `data-until`):
// - one transient layer per frame (class `frame`), with the frame's caption:
//   the mechanics of the current transition and the current state;
// - layers with what a frame adds for longer: the new samples and, while the
//   detailed transitions play, the faded details of each finished one;
// - in the HMC and NUTS transitions, layers with what each event adds (the
//   momentum, a leapfrog step, a doubling) until the transition's last
//   event, whose transient layer draws all of it: redrawing the trajectory
//   and the markers on every frame would make the page several times larger.
// player.js shows the layers of one frame at a time. Without JavaScript, the
// page shows the layers of the last frame (class `final`).

#import "mcmc.typ": (
  is-final, key-labels, mcmc-events, mcmc-figure, mcmc-increment, mcmc-key,
  mcmc-overlay, mcmc-piece, traces,
)

// A page scales the figures to its width: this sets the size of the labels
// and strokes relative to the plot.
#let width = 12cm

// HMC transitions whose trajectory grows one leapfrog step per frame (the
// later ones show a whole trajectory at once).
#let hmc-step-transitions = 3

// How long a frame stays on screen at normal speed, in milliseconds.
#let durations = (
  start: 1200,
  propose: 700,
  decide: 900,
  update: 700,
  momentum: 900,
  step: 90,
  trajectory: 900,
  doubling: 800,
  select: 1000,
  sample: 400,
)

// The transitions after which the frames that follow the detailed
// transitions end: every 10 up to 100, every 25 up to 300, then every 50.
#let tail-ends(detailed, n) = {
  let ends = (
    range(10, 101, step: 10)
      + range(125, 301, step: 25)
      + range(350, n + 1, step: 50)
  )
  ends = ends.filter(t => t > detailed)
  assert.eq(
    ends.last(),
    n,
    message: "the last frame must end at the last sample",
  )
  ends
}

#let num(v) = str(calc.round(v, digits: 2)).replace("-", "−")
#let point((x, y)) = "(" + num(x) + ", " + num(y) + ")"

// What an event of a detailed transition `tr` of chain `name` does.
#let describe(name, tr, event) = {
  let stage = event.stage
  if name == "mh" {
    if stage == "propose" {
      "propose a point θ* around the current state"
    } else if tr.accepted {
      "proposal accepted"
    } else {
      "proposal rejected, the chain stays where it is"
    }
  } else if name == "gibbs" {
    if stage == "update-1" {
      "draw θ₁ from P(θ₁ | θ₂)"
    } else {
      "draw θ₂ from P(θ₂ | θ₁)"
    }
  } else if stage == "momentum" {
    "draw a momentum φ from Normal(0, I)"
  } else if name == "hmc" {
    let steps = tr.path.len() - 1
    if stage == "trajectory" {
      str(steps) + " leapfrog steps"
    } else if tr.accepted {
      "end of the trajectory accepted"
    } else {
      "end of the trajectory rejected, the chain stays where it is"
    }
  } else if stage == "doubling" {
    let d = tr.doublings.at(event.doubling)
    let n = d.points.len()
    (
      "tree doubled "
        + if d.direction > 0 { "forward" } else { "backward" }
        + ", "
        + str(n)
        + if n == 1 { " leapfrog step" } else { " leapfrog steps" }
        + if d.outcome == "uturn" {
          "; the tree makes a U-turn, stop"
        } else if d.outcome == "subtree_uturn" {
          "; the new subtree makes a U-turn: discard it and stop"
        } else if d.outcome == "divergence" {
          "; divergence: discard the new subtree and stop"
        } else {
          ""
        }
    )
  } else {
    // The tree's valid states: the start and every doubling kept.
    let kept = tr.doublings.filter(d => d.outcome in ("merged", "uturn"))
    let states = 1 + kept.map(d => d.points.len()).sum(default: 0)
    "next state drawn from the " + str(states) + " states of the valid tree"
  }
}

#let duration(event) = {
  let stage = event.stage
  if stage.starts-with("update") {
    durations.update
  } else if (
    stage == "trajectory" and "step" in event
  ) {
    durations.step
  } else {
    durations.at(stage)
  }
}

// The frames of chain `name`: the start, every event of the detailed
// transitions (HMC's first trajectories step by step), then strides of
// transitions up to the last sample. Each frame has the event to draw, a
// caption and a duration.
#let frames-of(name) = {
  let chain = traces.at(name)
  let detailed = chain.transitions.len()
  let frames = (
    (
      event: (transition: 0, stage: "sample"),
      caption: "Start at θ⁰ = " + point(chain.samples.first()),
      ms: durations.start,
    ),
  )
  for event in mcmc-events(name) {
    let t = event.transition
    if t > detailed { break }
    let tr = chain.transitions.at(t - 1)
    let head = "Transition " + str(t) + ": "
    if (
      name == "hmc"
        and event.stage == "trajectory"
        and t <= hmc-step-transitions
    ) {
      let steps = tr.path.len() - 1
      for k in range(1, steps + 1) {
        let e = event + (step: k)
        frames.push((
          event: e,
          caption: head + "leapfrog step " + str(k) + " of " + str(steps),
          ms: duration(e),
        ))
      }
    } else {
      frames.push((
        event: event,
        caption: head + describe(name, tr, event),
        ms: duration(event),
      ))
    }
  }
  let n = chain.samples.len() - 1
  let first = detailed + 1
  for last in tail-ends(detailed, n) {
    frames.push((
      event: (transition: last, stage: "sample", first: first),
      caption: (
        "Transitions "
          + str(first)
          + " to "
          + str(last)
          + if last == n { ": all " } else { ": " }
          + str(last)
          + " samples"
          + if last < n { " so far" } else { "" }
      ),
      ms: durations.sample,
    ))
    first = last + 1
  }
  frames
}

// The layers of chain `name` for `frames`, as (from, until, overlay) with
// `until: none` for a layer shown to the end, in the order to stack them:
// the samples and faded details at the bottom, then the leapfrog steps, then
// the markers of the current transition, then the transient layers, which
// also carry their frame's caption and duration (and no overlay when the
// other layers show all of the frame).
#let layers-of(name, frames) = {
  let detailed = traces.at(name).transitions.len()
  let tail-start = frames.position(f => f.event.transition > detailed)
  // The frame of the last event of every detailed transition.
  let last-frame = (:)
  for (k, f) in frames.enumerate() {
    if f.event.transition <= detailed and is-final(f.event.stage) {
      last-frame.insert(str(f.event.transition), k)
    }
  }
  let persistent = ()
  let pieces = ()
  let transient = ()
  for (k, f) in frames.enumerate() {
    let e = f.event
    let t = e.transition
    let piece = (
      name in ("hmc", "nuts")
        and t >= 1
        and t <= detailed
        and not is-final(e.stage)
    )
    if piece {
      pieces.push((
        from: k,
        until: last-frame.at(str(t)),
        overlay: mcmc-piece(name, e),
      ))
    }
    transient.push((
      from: k,
      until: k + 1,
      overlay: if not piece {
        mcmc-overlay(name, e, samples: false, compact: true)
      },
      caption: f.caption,
      ms: f.ms,
    ))
    // The samples and faded details of the detailed transitions give way to
    // one layer with all the samples so far when the strides start.
    if t == 0 {
      persistent.push((
        from: k,
        until: tail-start,
        overlay: mcmc-increment(
          name,
          0,
          0,
        ),
      ))
    } else if t <= detailed and is-final(e.stage) {
      persistent.push((
        from: k,
        until: tail-start,
        overlay: mcmc-increment(
          name,
          t,
          t,
          trail: t,
        ),
      ))
    } else if t > detailed {
      let first = if k == tail-start { 0 } else { e.first }
      persistent.push((
        from: k,
        until: none,
        overlay: mcmc-increment(
          name,
          first,
          t,
        ),
      ))
    }
  }
  (
    persistent: (
      persistent
        + pieces.filter(l => not l.overlay.above)
        + pieces.filter(l => l.overlay.above)
    ),
    transient: transient,
  )
}

#let layer(l, last, width, class: "layer", ..attrs) = {
  let final = l.from <= last and (l.until == none or last < l.until)
  html.elem(
    "div",
    attrs: (
      class: class + if final { " final" } else { "" },
      data-from: str(l.from),
      ..if l.until != none { (data-until: str(l.until)) },
      ..attrs.named(),
    ),
    if l.overlay != none {
      html.frame(mcmc-figure(
        width: width,
        background: false,
        axes: false,
        overlay: l.overlay,
        compact: true,
      ))
    },
  )
}

#let button(action, label, body) = html.elem(
  "button",
  attrs: (type: "button", data-action: action, aria-label: label),
  body,
)

// The animation of chain `name`: the stage with its layers, the caption and
// the player's controls (hidden until player.js shows them), then `aside`
// (content to show with the animation, such as its legend) if given.
#let animation(name, width: width, aside: none) = {
  // Typst sizes an inline SVG in em of the text's size; the styles
  // (player.css) expect Typst's default, whatever the page's text.
  set text(size: 11pt)
  let frames = frames-of(name)
  let layers = layers-of(name, frames)
  let last = frames.len() - 1
  html.elem("figure", attrs: (class: "anim", data-frames: str(frames.len())), {
    html.elem("div", attrs: (class: "stage"), {
      html.elem("div", attrs: (class: "layer bg"), html.frame(
        mcmc-figure(
          width: width,
        ),
      ))
      for l in layers.persistent { layer(l, last, width) }
      for l in layers.transient {
        layer(
          l,
          last,
          width,
          class: "layer frame",
          data-caption: l.caption,
          data-ms: str(l.ms),
        )
      }
    })
    html.elem(
      "figcaption",
      attrs: (class: "caption", aria-live: "polite"),
      frames.last().caption,
    )
    html.elem("div", attrs: (class: "controls", hidden: ""), {
      button("restart", "Restart", [Restart])
      button("back", "Step back", [‹ Back])
      button("play", "Play", [Play])
      button("forward", "Step forward", [Next ›])
      html.elem("label", attrs: (class: "speed"), {
        html.elem("span", [Speed])
        html.elem("select", attrs: (data-action: "speed"), {
          for (value, label) in (
            ("0.25", "¼×"),
            ("0.5", "½×"),
            ("1", "1×"),
            ("2", "2×"),
            ("4", "4×"),
          ) {
            html.elem(
              "option",
              attrs: (value: value, ..if value == "1" { (selected: "") }),
              label,
            )
          }
        })
      })
      html.elem("input", attrs: (
        type: "range",
        min: "0",
        max: str(last),
        step: "1",
        value: str(last),
        aria-label: "Frame",
        data-action: "scrub",
      ))
      html.elem("output", attrs: (class: "counter"), [#(last + 1) / #(
          last + 1
        )])
    })
    if aside != none { html.elem("div", attrs: (class: "aside"), aside) }
  })
}

// The legend of the marks that the animation of chain `name` draws.
#let legend-kinds = (
  mh: ("current", "proposal", "accepted", "rejected", "sample", "density"),
  gibbs: ("current", "update", "sample", "density"),
  hmc: ("start", "momentum", "trajectory", "current", "sample", "density"),
  nuts: (
    "start",
    "momentum",
    "doubling",
    "discarded",
    "current",
    "sample",
    "density",
  ),
)

#let legend(name) = html.elem("ul", attrs: (class: "legend"), {
  // As in `animation`.
  set text(size: 11pt)
  for kind in legend-kinds.at(name) {
    html.elem("li", {
      html.frame(mcmc-key(kind))
      key-labels.at(kind)
    })
  }
})

// Typst names the clip paths of an SVG after their shape, so every layer of
// every animation refers to the same few ids, and a browser takes the first
// element with an id in the whole page. If that element is in a part of the
// page that is not rendered (`display: none`, such as a slide that is not
// shown), the layers that refer to it lose their clip. A page that hides
// animations puts these first, where they are always rendered (but not
// seen): figures with the clip paths of the background and of the overlays.
#let clip-defs(width: width) = {
  set text(size: 11pt)
  html.frame(mcmc-figure(width: width, background: false))
  html.frame(mcmc-figure(
    width: width,
    background: false,
    axes: false,
    // Something to clip, or the clip path is left out.
    overlay: (samples: ((0, 0),), drawing: none),
    compact: true,
  ))
}
