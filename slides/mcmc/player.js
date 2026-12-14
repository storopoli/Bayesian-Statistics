// The player of the MCMC animations (animation.typ): inlined in the MCMC
// animations page (animations.typ), and a file of the HTML deck
// (html-deck.typ) for the slides that show them.
//
// Every animation (`figure.anim`) is a stack of layers, each shown on frames
// `data-from` to `data-until` - 1 (to the end without `data-until`). Frame k
// has one transient layer (`.frame`) with its caption and duration (`data-ms`,
// at normal speed). Without this script, the page shows the last frame.
//
// Animations start paused, at their first frame, and never play by
// themselves; with `prefers-reduced-motion`, they play at half speed. An
// animation pauses when it leaves the screen: scrolled away, or on a slide
// that the HTML deck stops showing. The deck's keys use the buttons and the
// speed list (`data-action`) of the animation on the slide shown.
(() => {
  "use strict";

  const reducedMotion = window.matchMedia(
    "(prefers-reduced-motion: reduce)",
  ).matches;

  function setup(figure) {
    const layers = Array.from(
      figure.querySelectorAll(".layer[data-from]"),
      (el) => ({
        el,
        from: Number(el.dataset.from),
        until:
          el.dataset.until === undefined ? Infinity : Number(el.dataset.until),
      }),
    );
    const frames = Array.from(figure.querySelectorAll(".layer.frame")).sort(
      (a, b) => Number(a.dataset.from) - Number(b.dataset.from),
    );
    const n = frames.length;
    const caption = figure.querySelector(".caption");
    const controls = figure.querySelector(".controls");
    const control = (action) =>
      controls.querySelector(`[data-action="${action}"]`);
    const play = control("play");
    const speed = control("speed");
    const scrubber = control("scrub");
    const counter = controls.querySelector(".counter");

    let current = 0;
    let timer = null;

    function show(k) {
      current = Math.max(0, Math.min(n - 1, k));
      for (const layer of layers) {
        const on = layer.from <= current && current < layer.until;
        layer.el.classList.toggle("on", on);
      }
      const text = frames[current].dataset.caption;
      caption.textContent = text;
      scrubber.value = String(current);
      scrubber.setAttribute(
        "aria-valuetext",
        `Frame ${current + 1} of ${n}: ${text}`,
      );
      counter.textContent = `${current + 1} / ${n}`;
    }

    function setPlaying(playing) {
      if (!playing && timer !== null) {
        clearTimeout(timer);
        timer = null;
      }
      play.textContent = playing ? "Pause" : "Play";
      play.setAttribute("aria-label", playing ? "Pause" : "Play");
      // Announce captions only while paused, not at every frame.
      caption.setAttribute("aria-live", playing ? "off" : "polite");
    }

    function schedule() {
      const ms = Number(frames[current].dataset.ms) / Number(speed.value);
      timer = setTimeout(() => {
        if (current >= n - 1) {
          setPlaying(false);
          return;
        }
        show(current + 1);
        schedule();
      }, ms);
    }

    function start() {
      if (current >= n - 1) show(0);
      setPlaying(true);
      schedule();
    }

    function stop() {
      setPlaying(false);
    }

    play.addEventListener("click", () => (timer === null ? start() : stop()));
    control("restart").addEventListener("click", () => {
      stop();
      show(0);
    });
    control("back").addEventListener("click", () => {
      stop();
      show(current - 1);
    });
    control("forward").addEventListener("click", () => {
      stop();
      show(current + 1);
    });
    scrubber.addEventListener("input", () => {
      stop();
      show(Number(scrubber.value));
    });
    speed.addEventListener("change", () => {
      // Apply the new speed from the current frame on.
      if (timer !== null) {
        clearTimeout(timer);
        schedule();
      }
    });

    // An animation off the screen pauses (and must be started again).
    new IntersectionObserver((entries) => {
      if (!entries[entries.length - 1].isIntersecting) stop();
    }).observe(figure);

    if (reducedMotion) speed.value = "0.5";
    figure.classList.add("js");
    controls.hidden = false;
    setPlaying(false);
    show(0);
  }

  document.querySelectorAll("figure.anim").forEach(setup);
})();
