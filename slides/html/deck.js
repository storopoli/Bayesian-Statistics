// The reading and presenting modes of the HTML deck (html-deck.typ), in plain
// JavaScript with no dependencies. Without it, a page is a column of slides.
//
// - Reading (default): the slides in a column. The URL's fragment follows the
//   slide in view (#slide-12), and a URL with a fragment opens at its slide.
// - Presenting (the Present button or P; `?present` in the URL, so that it
//   survives a reload): one slide at a time. Next: →, ↓, Space, Page Down or
//   a swipe to the left; previous: ←, ↑, Shift+Space, Page Up or a swipe to
//   the right; Home and End: the first and the last slide; F: full screen;
//   Escape: back to reading at the same slide (in full screen, the browser
//   takes the first Escape to leave it). Going past the last or the first
//   slide opens the next or the previous page of the deck.
// - The MCMC animations of lecture 12 (mcmc/player.js), on slides of their
//   own: in presenting mode, K plays or pauses the animation of the slide,
//   "," and "." step back and forward, 0 goes back to its start, and "<" and
//   ">" make it slower or faster. Its controls take the keys they use when
//   they have the focus (Tab): Space and Enter for a button; the arrows, Page
//   Up, Page Down, Home and End for the slider and the speed list. Any other
//   key goes to the deck, Escape takes the focus out of the controls, and a
//   control used with the mouse or by touch does not keep the focus, so the
//   deck's keys keep moving between slides. A swipe that starts on the
//   controls does not change slides.
(() => {
  "use strict";

  const slides = Array.from(document.querySelectorAll("section.slide"));
  if (slides.length === 0) {
    return;
  }
  const root = document.documentElement;
  let current = 0;
  let presenting = false;

  // The index of the slide that holds the element with id `hash` (without
  // the "#"), or -1. Links that Typst makes inside a slide (a section in the
  // outline, a footnote) lead to an element of its drawing.
  const slideOf = (hash) => {
    let id = hash;
    try {
      id = decodeURIComponent(hash);
    } catch {
      // Not encoded.
    }
    const target = id ? document.getElementById(id) : null;
    const slide = target ? target.closest("section.slide") : null;
    return slide ? slides.indexOf(slide) : -1;
  };

  const updateUrl = () => {
    const url =
      location.pathname +
      (presenting ? "?present" : "") +
      "#" +
      slides[current].id;
    if (url !== location.pathname + location.search + location.hash) {
      history.replaceState(history.state, "", url);
    }
  };

  // Presenting controls.
  const controls = document.createElement("div");
  controls.className = "deck-controls";
  controls.setAttribute("role", "toolbar");
  controls.setAttribute("aria-label", "Slide controls");
  // Icons: the paths of 24 x 24 SVGs, drawn with the current color.
  const icons = {
    prev: "M15 5l-7 7 7 7",
    next: "M9 5l7 7-7 7",
    fullscreen: "M4 9V4h5M15 4h5v5M20 15v5h-5M9 20H4v-5",
    exit: "M6 6l12 12M18 6L6 18",
  };
  const svg = "http://www.w3.org/2000/svg";
  const button = (action, label, keys) => {
    const b = document.createElement("button");
    b.type = "button";
    b.dataset.action = action;
    b.title = label + " (" + keys + ")";
    b.setAttribute("aria-label", label);
    const icon = document.createElementNS(svg, "svg");
    icon.setAttribute("viewBox", "0 0 24 24");
    icon.setAttribute("aria-hidden", "true");
    const path = document.createElementNS(svg, "path");
    path.setAttribute("d", icons[action]);
    icon.append(path);
    b.append(icon);
    controls.append(b);
    return b;
  };
  button("prev", "Previous slide", "←");
  const counter = document.createElement("span");
  counter.className = "counter";
  counter.setAttribute("aria-live", "polite");
  controls.append(counter);
  button("next", "Next slide", "→");
  const fullscreen = button("fullscreen", "Full screen", "F");
  fullscreen.hidden = !root.requestFullscreen;
  button("exit", "Back to reading", "Esc");
  document.body.append(controls);

  const show = (index) => {
    // A control of the slide that goes away gives up the focus.
    if (slides[current].contains(document.activeElement)) {
      document.activeElement.blur();
    }
    // Reading moves `current` without moving the class.
    document
      .querySelector("section.slide.current")
      ?.classList.remove("current");
    current = Math.max(0, Math.min(slides.length - 1, index));
    slides[current].classList.add("current");
    counter.textContent = current + 1 + " / " + slides.length;
    updateUrl();
  };

  // The previous or the next page of the deck, in presenting mode.
  const openPage = (rel) => {
    const link = document.querySelector("nav.pages a[rel=" + rel + "]");
    if (!link) {
      return;
    }
    const target = link.dataset.present || link.getAttribute("href");
    const [page, fragment] = target.split("#");
    location.href = page + "?present" + (fragment ? "#" + fragment : "");
  };

  const next = () => {
    if (current < slides.length - 1) {
      show(current + 1);
    } else {
      openPage("next");
    }
  };

  const previous = () => {
    if (current > 0) {
      show(current - 1);
    } else {
      openPage("prev");
    }
  };

  // The cursor and the controls hide after a moment without the mouse.
  let idleTimer = 0;
  const wake = () => {
    root.classList.remove("idle");
    clearTimeout(idleTimer);
    if (presenting) {
      idleTimer = setTimeout(() => root.classList.add("idle"), 2000);
    }
  };

  const present = (index) => {
    presenting = true;
    root.classList.add("presenting");
    show(index);
    wake();
  };

  const read = () => {
    presenting = false;
    root.classList.remove("presenting", "idle");
    clearTimeout(idleTimer);
    if (document.fullscreenElement) {
      document.exitFullscreen().catch(() => {});
    }
    slides[current].scrollIntoView({ block: "center" });
    updateUrl();
  };

  const toggleFullscreen = () => {
    if (document.fullscreenElement) {
      document.exitFullscreen().catch(() => {});
    } else if (root.requestFullscreen) {
      root.requestFullscreen().catch(() => {});
    }
  };

  // Reading mode: the current slide is the one across a line near the top of
  // the screen.
  const observer = new IntersectionObserver(
    (entries) => {
      if (presenting) {
        return;
      }
      // Only a change of slide changes the URL: a page opened without a
      // fragment keeps it, and so does a link to an element of a slide.
      for (const entry of entries) {
        const index = slides.indexOf(entry.target);
        if (entry.isIntersecting && index !== current) {
          current = index;
          updateUrl();
        }
      }
    },
    { rootMargin: "-30% 0px -69% 0px" },
  );
  slides.forEach((slide) => observer.observe(slide));

  const presentButton = document.querySelector("header.bar .present");
  if (presentButton) {
    presentButton.hidden = false;
    presentButton.addEventListener("click", () => present(current));
  }

  // The controls of the animations' players (mcmc/player.js), and the keys
  // that a control with the focus uses itself.
  const player = "figure.anim .controls";
  const playerControl = (target) =>
    target.closest?.(`${player} :is(button, select, input)`) ?? null;
  const moveKeys = [
    "ArrowLeft",
    "ArrowRight",
    "ArrowUp",
    "ArrowDown",
    "PageUp",
    "PageDown",
    "Home",
    "End",
  ];
  const usesKey = (control, key) =>
    control.matches("input")
      ? moveKeys.includes(key)
      : key === " " ||
        key === "Enter" ||
        (control.matches("select") && moveKeys.includes(key));

  // The keys of the animation of the slide shown, as player actions: the
  // `data-action` of a button, or a change of speed.
  const animationKeys = {
    k: "play",
    K: "play",
    ",": "back",
    ".": "forward",
    0: "restart",
    "<": "slower",
    ">": "faster",
  };
  const animate = (action) => {
    const panel = slides[current].querySelector(player);
    if (!panel || panel.hidden) {
      return false;
    }
    if (action === "slower" || action === "faster") {
      const speed = panel.querySelector('[data-action="speed"]');
      const index = speed.selectedIndex + (action === "faster" ? 1 : -1);
      if (index >= 0 && index < speed.options.length) {
        speed.selectedIndex = index;
        speed.dispatchEvent(new Event("change"));
      }
    } else {
      panel.querySelector(`[data-action="${action}"]`).click();
    }
    return true;
  };

  // In presenting mode, a control used with the mouse or by touch gives the
  // focus back, so that the deck's keys keep moving between slides.
  let pointerSelect = null;
  document.addEventListener(
    "pointerdown",
    (event) => {
      const control = playerControl(event.target);
      pointerSelect = control?.matches("select") ? control : null;
    },
    { passive: true },
  );
  document.addEventListener("click", (event) => {
    const control = playerControl(event.target);
    if (presenting && event.detail > 0 && control?.matches("button")) {
      control.blur();
    }
  });
  document.addEventListener("pointerup", (event) => {
    const control = playerControl(event.target);
    if (presenting && control?.matches("input")) {
      control.blur();
    }
  });
  document.addEventListener("change", (event) => {
    if (presenting && event.target === pointerSelect) {
      event.target.blur();
    }
    pointerSelect = null;
  });

  controls.addEventListener("click", (event) => {
    const action = event.target.closest("button")?.dataset.action;
    if (action === "prev") previous();
    else if (action === "next") next();
    else if (action === "fullscreen") toggleFullscreen();
    else if (action === "exit") read();
  });

  document.addEventListener("keydown", (event) => {
    if (event.altKey || event.ctrlKey || event.metaKey) {
      return;
    }
    const key = event.key;
    const control = playerControl(event.target);
    if (control) {
      if (usesKey(control, key)) {
        return;
      }
      if (key === "Escape") {
        control.blur();
        event.preventDefault();
        return;
      }
    } else if (
      event.target.closest("input, select, textarea, [contenteditable]")
    ) {
      return;
    }
    if (key === "p" || key === "P") {
      if (presenting) read();
      else present(current);
    } else if (key === "f" || key === "F") {
      if (!presenting) present(current);
      toggleFullscreen();
    } else if (!presenting) {
      return;
    } else if (["ArrowRight", "ArrowDown", "PageDown"].includes(key)) {
      next();
    } else if (key === " ") {
      if (event.shiftKey) previous();
      else next();
    } else if (["ArrowLeft", "ArrowUp", "PageUp"].includes(key)) {
      previous();
    } else if (key === "Home") {
      show(0);
    } else if (key === "End") {
      show(slides.length - 1);
    } else if (key === "Escape") {
      read();
    } else if (!(
      Object.hasOwn(animationKeys, key) && animate(animationKeys[key])
    )) {
      return;
    }
    event.preventDefault();
    wake();
  });

  document.addEventListener("mousemove", wake, { passive: true });
  document.addEventListener("pointerdown", wake, { passive: true });

  // Swipes, in presenting mode.
  let touch = null;
  document.addEventListener(
    "touchstart",
    (event) => {
      // Not a swipe on an animation's controls (its slider).
      touch =
        event.touches.length === 1 && !event.target.closest(player)
          ? event.touches[0]
          : null;
    },
    { passive: true },
  );
  document.addEventListener(
    "touchend",
    (event) => {
      if (!presenting || !touch) {
        return;
      }
      const end = event.changedTouches[0];
      const dx = end.clientX - touch.clientX;
      const dy = end.clientY - touch.clientY;
      touch = null;
      if (Math.abs(dx) > 50 && Math.abs(dx) > 1.5 * Math.abs(dy)) {
        if (dx < 0) next();
        else previous();
      }
    },
    { passive: true },
  );

  // A link to another slide of the page.
  window.addEventListener("hashchange", () => {
    const index = slideOf(location.hash.slice(1));
    if (index < 0) {
      return;
    }
    if (presenting) {
      show(index);
    } else {
      current = index;
      slides[index].scrollIntoView();
    }
  });

  const start = slideOf(location.hash.slice(1));
  if (new URLSearchParams(location.search).has("present")) {
    present(Math.max(start, 0));
  } else if (start >= 0) {
    current = start;
    // The browser scrolls to the element of the fragment, but one inside a
    // slide's drawing may not be laid out yet (see `content-visibility` in
    // deck.css): show its slide.
    const target = document.getElementById(location.hash.slice(1));
    if (target.closest("section.slide > .frame")) {
      slides[start].scrollIntoView();
    }
  }
})();
