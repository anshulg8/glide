(() => {
  // Theme switcher (Auto / Light / Dark)
  const root = document.documentElement;
  const themeBtn = document.getElementById("theme-toggle");
  const sunIcon = document.getElementById("icon-sun");
  const moonIcon = document.getElementById("icon-moon");
  const miniBtns = document.querySelectorAll("[data-set-theme]");

  function resolveSystemTheme() {
    return window.matchMedia && window.matchMedia("(prefers-color-scheme: light)").matches ? "light" : "dark";
  }

  function applyTheme(mode) {
    const resolved = mode === "system" ? resolveSystemTheme() : mode;
    if (resolved === "light") {
      root.setAttribute("data-theme", "light");
      if (sunIcon) sunIcon.style.display = "none";
      if (moonIcon) moonIcon.style.display = "block";
    } else {
      root.removeAttribute("data-theme");
      if (sunIcon) sunIcon.style.display = "block";
      if (moonIcon) moonIcon.style.display = "none";
    }
    miniBtns.forEach((btn) => {
      btn.classList.toggle("active", btn.dataset.setTheme === mode);
    });
    localStorage.setItem("glide-site-theme", mode);
  }

  const savedMode = localStorage.getItem("glide-site-theme") || "system";
  applyTheme(savedMode);

  themeBtn?.addEventListener("click", () => {
    const isLight = root.getAttribute("data-theme") === "light";
    applyTheme(isLight ? "dark" : "light");
  });

  miniBtns.forEach((btn) => {
    btn.addEventListener("click", () => applyTheme(btn.dataset.setTheme));
  });

  // Scroll Reveal
  const observer = new IntersectionObserver(
    (entries) => {
      entries.forEach((entry) => {
        if (entry.isIntersecting) {
          entry.target.classList.add("visible");
          observer.unobserve(entry.target);
        }
      });
    },
    { threshold: 0.1 }
  );
  document.querySelectorAll(".reveal").forEach((el) => observer.observe(el));

  // Bento card spotlight hover
  document.querySelectorAll(".bento-card").forEach((card) => {
    card.addEventListener("pointermove", (e) => {
      const r = card.getBoundingClientRect();
      card.style.setProperty("--mx", `${e.clientX - r.left}px`);
      card.style.setProperty("--my", `${e.clientY - r.top}px`);
    });
  });

  // Interactive Trackpad Demo State
  const state = {
    brightness: 72,
    volume: 64,
    keyboard: 48,
    warmth: 35,
    micMuted: false,
    volMuted: false,
    playing: true,
  };

  const hudIcon = document.getElementById("hud-icon");
  const hudTitle = document.getElementById("hud-title");
  const hudVal = document.getElementById("hud-val");
  const hudFill = document.getElementById("hud-fill");
  const hapticPill = document.getElementById("haptic-pill");
  const trackpadSurface = document.getElementById("trackpad-surface");
  const touchDot = document.getElementById("touch-dot");

  // Zone switcher (Entire / Bottom Half / Bottom Quarter)
  document.querySelectorAll("[data-set-zone]").forEach((btn) => {
    btn.addEventListener("click", () => {
      const z = btn.dataset.setZone;
      if (trackpadSurface) trackpadSurface.setAttribute("data-zone", z);
      document.querySelectorAll("[data-set-zone]").forEach((b) => b.classList.toggle("active", b === btn));
    });
  });

  let hapticTimer = null;
  function flashHaptic(text) {
    if (!hapticPill || !trackpadSurface) return;
    hapticPill.textContent = text;
    hapticPill.classList.add("active");
    trackpadSurface.classList.add("pulse");
    clearTimeout(hapticTimer);
    hapticTimer = setTimeout(() => {
      hapticPill.classList.remove("active");
      trackpadSurface.classList.remove("pulse");
    }, 550);
  }

  const meta = {
    brightness: { title: "Brightness", icon: "☀️", color: "#f29426" },
    volume: { title: "Volume", icon: "🔊", color: "#338cf2" },
    keyboard: { title: "Keyboard", icon: "⌨️", color: "#26bfd9" },
    warmth: { title: "Night Shift", icon: "🌅", color: "#ff9429" },
  };

  function syncSliders() {
    for (const key of ["brightness", "volume", "keyboard", "warmth"]) {
      const val = state[key];
      const fillEl = document.getElementById(`slider-${key}`);
      const readEl = document.getElementById(`readout-${key}`);
      if (fillEl) fillEl.style.width = `${Math.max(5, val)}%`;
      if (readEl) {
        readEl.textContent = key === "volume" && state.volMuted ? "Muted" : `${val}%`;
      }
    }
  }

  function updateHUD(key, val) {
    const info = meta[key];
    if (!info) return;
    hudIcon.textContent = key === "volume" && state.volMuted ? "🔇" : info.icon;
    hudTitle.textContent = key === "volume" && state.volMuted ? "Muted" : info.title;
    hudVal.textContent = `${val}%`;
    hudFill.style.width = `${Math.max(4, val)}%`;
    hudFill.style.background = info.color;
  }

  function showDiscreteHUD(icon, title, label, color) {
    hudIcon.textContent = icon;
    hudTitle.textContent = title;
    hudVal.textContent = label;
    hudFill.style.width = "100%";
    hudFill.style.background = color;
    flashHaptic("Tap Haptic");
  }

  // Edge dragging with 50% midpoint detent & 0%/100% boundary bump
  document.querySelectorAll(".edge-zone").forEach((zone) => {
    const key = zone.dataset.control;
    const axis = zone.dataset.axis;
    let dragging = false;

    function handleMove(clientX, clientY) {
      const rect = zone.getBoundingClientRect();
      const surfRect = trackpadSurface.getBoundingClientRect();
      if (touchDot) {
        touchDot.style.left = `${Math.max(8, Math.min(surfRect.width - 8, clientX - surfRect.left))}px`;
        touchDot.style.top = `${Math.max(8, Math.min(surfRect.height - 8, clientY - surfRect.top))}px`;
        touchDot.classList.add("visible");
      }

      let pct = axis === "y" ? 1 - (clientY - rect.top) / rect.height : (clientX - rect.left) / rect.width;
      pct = Math.max(0, Math.min(1, pct));
      const prev = state[key];
      const rounded = Math.round(pct * 100);

      if ((prev < 50 && rounded >= 50) || (prev > 50 && rounded <= 50)) {
        flashHaptic("⚡ 50% Detent Click");
      } else if ((prev > 0 && rounded === 0) || (prev < 100 && rounded === 100)) {
        flashHaptic("⚡ Boundary Bump");
      }

      if (key === "volume" && rounded > 0) state.volMuted = false;
      state[key] = rounded;
      syncSliders();
      updateHUD(key, rounded);
    }

    zone.addEventListener("pointerdown", (e) => {
      dragging = true;
      zone.classList.add("active");
      zone.setPointerCapture(e.pointerId);
      handleMove(e.clientX, e.clientY);
    });

    zone.addEventListener("pointermove", (e) => {
      if (!dragging) return;
      handleMove(e.clientX, e.clientY);
    });

    const stopDrag = () => {
      dragging = false;
      zone.classList.remove("active");
      touchDot?.classList.remove("visible");
    };
    zone.addEventListener("pointerup", stopDrag);
    zone.addEventListener("pointercancel", stopDrag);
  });

  // Corner & 3-finger tap actions
  document.getElementById("corner-tl")?.addEventListener("click", () => {
    state.micMuted = !state.micMuted;
    showDiscreteHUD(
      state.micMuted ? "🎙️" : "🎤",
      "Microphone",
      state.micMuted ? "Muted" : "Active",
      state.micMuted ? "#ef4444" : "#2ec299"
    );
  });

  document.getElementById("corner-tr")?.addEventListener("click", () => {
    state.volMuted = !state.volMuted;
    syncSliders();
    updateHUD("volume", state.volume);
    flashHaptic("Tap Haptic");
  });

  document.getElementById("corner-bl")?.addEventListener("click", () => {
    state.playing = !state.playing;
    showDiscreteHUD("⏯️", "Media", state.playing ? "Playing" : "Paused", "#8f7aeb");
  });

  document.getElementById("corner-br")?.addEventListener("click", () => {
    showDiscreteHUD("🎧", "Audio Output", "AirPods Pro", "#26bfd9");
  });

  document.getElementById("center-tap")?.addEventListener("click", () => {
    showDiscreteHUD("🔒", "3-Finger Tap", "Lock Screen", "#8f7aeb");
  });

  syncSliders();
  updateHUD("brightness", state.brightness);

  // Copy terminal command button
  const copyBtn = document.getElementById("copy-xattr");
  copyBtn?.addEventListener("click", async () => {
    const cmd = "xattr -cr /Applications/Glide.app";
    try {
      await navigator.clipboard.writeText(cmd);
      copyBtn.textContent = "Copied!";
      setTimeout(() => {
        copyBtn.textContent = "Copy";
      }, 1800);
    } catch {
      copyBtn.textContent = "Select & Copy";
    }
  });
})();
