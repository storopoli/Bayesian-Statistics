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
  controls.className = "controls";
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
    slides[current].classList.remove("current");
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
    if (event.target.closest("input, select, textarea, [contenteditable]")) {
      return;
    }
    const key = event.key;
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
    } else {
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
      touch = event.touches.length === 1 ? event.touches[0] : null;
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
    if (target.closest(".frame")) {
      slides[start].scrollIntoView();
    }
  }
})();
