(function () {
  "use strict";

  var cs = new CSInterface();
  var sunButton;
  var cloneButton;
  var durationButton;
  var themeButton;
  var toolGroup;
  var easterEgg;
  var easterEggText;
  var sunAnimationTimer = null;
  var starAnimationTimer = null;
  var moonAnimationTimer = null;
  var easterEggTimer = null;
  var lastSunClickAt = 0;
  var sunClicks = [];
  var easterEggActive = false;
  var easterEggWindowMs = 1000;
  var easterEggDurationMs = 3000;
  var themeOrder = ["dark", "light", "darkest"];
  var themeStorageKey = "cclone.themePresetCycle";
  var themePresets = {
    darkest: {
      panel: "rgb(29, 29, 29)", scheme: "dark", cStart: "#ffffff", cEnd: "#9fbef8",
      cShadow: "#183270", accent: "#32d3da", warm: "#ffd244",
      text: "#f2f3f5", subtle: "rgba(255, 255, 255, 0.56)"
    },
    dark: {
      panel: "rgb(50, 50, 50)", scheme: "dark", cStart: "#ffffff", cEnd: "#9fbef8",
      cShadow: "#183270", accent: "#32d3da", warm: "#ffd244",
      text: "#f2f3f5", subtle: "rgba(255, 255, 255, 0.56)"
    },
    light: {
      panel: "rgb(230, 230, 230)", scheme: "light", cStart: "#29416f", cEnd: "#6288d1",
      cShadow: "#b5c4e3", accent: "#0aaab5", warm: "#d89800",
      text: "#24282f", subtle: "rgba(25, 31, 42, 0.58)"
    }
  };

  function storedThemePreset() {
    try {
      var stored = window.localStorage.getItem(themeStorageKey);
      return themePresets[stored] ? stored : "dark";
    } catch (error) {
      return "dark";
    }
  }

  function applyThemePreset(name, shouldStore) {
    if (!themePresets[name]) name = "dark";
    var preset = themePresets[name];
    var panelColor = preset.panel;
    document.documentElement.style.setProperty("--panel-background", panelColor);
    document.documentElement.style.setProperty("--tool-border", "transparent");
    document.documentElement.style.setProperty("--tool-shadow", "transparent");
    document.documentElement.style.setProperty("--c-start", preset.cStart);
    document.documentElement.style.setProperty("--c-end", preset.cEnd);
    document.documentElement.style.setProperty("--c-shadow", preset.cShadow);
    document.documentElement.style.setProperty("--star-color", preset.accent);
    document.documentElement.style.setProperty("--moon-color", preset.warm);
    document.documentElement.style.setProperty("--sun-color", preset.warm);
    document.documentElement.style.setProperty("--text-color", preset.text);
    document.documentElement.style.setProperty("--subtle-text", preset.subtle);
    document.documentElement.style.colorScheme = preset.scheme;
    document.documentElement.style.backgroundColor = panelColor;
    if (document.body) document.body.style.backgroundColor = panelColor;
    if (themeButton) {
      var label = name === "darkest" ? "Darkest" : (name === "light" ? "Light" : "Dark");
      themeButton.setAttribute("data-theme", name);
      themeButton.setAttribute("title", "底色：" + label + " · 点击切换");
      themeButton.setAttribute("aria-label", "当前底色 " + label + "，点击切换");
    }
    if (shouldStore) {
      try { window.localStorage.setItem(themeStorageKey, name); } catch (error) {}
    }
  }

  function cycleTheme() {
    var current = themeButton.getAttribute("data-theme") || storedThemePreset();
    var currentIndex = 0;
    for (var index = 0; index < themeOrder.length; index++) {
      if (themeOrder[index] === current) currentIndex = index;
    }
    applyThemePreset(themeOrder[(currentIndex + 1) % themeOrder.length], true);
  }

  function callHost(methodName, args) {
    return new Promise(function (resolve) {
      var settled = false;
      var timeout = setTimeout(function () {
        if (settled) return;
        settled = true;
        resolve({ ok: false, message: "Premiere 暂时没有响应，请稍后重试" });
      }, 15000);
      var encodedArgs = [];
      for (var index = 0; args && index < args.length; index++) encodedArgs.push(String(Number(args[index]) || 0));
      cs.evalScript("CreatorDateClone." + methodName + "(" + encodedArgs.join(",") + ")", function (raw) {
        if (settled) return;
        settled = true;
        clearTimeout(timeout);
        try {
          if (!raw || raw === "EvalScript error.") throw new Error("Premiere 脚本执行失败");
          resolve(JSON.parse(raw));
        } catch (error) {
          resolve({ ok: false, message: error.message || String(error) });
        }
      });
    });
  }

  function playSunAnimation() {
    if (sunAnimationTimer) clearTimeout(sunAnimationTimer);
    sunButton.classList.remove("sun-burst");
    void sunButton.offsetWidth;
    sunButton.classList.add("sun-burst");
    lastSunClickAt = Date.now();
    sunAnimationTimer = setTimeout(function () {
      sunButton.classList.remove("sun-burst");
      sunAnimationTimer = null;
    }, 900);
  }

  function handleSunClick(event) {
    playSunAnimation();
    // A keyboard activation may animate, but is not a physical triple click.
    if (event && event.detail === 0) { sunClicks = []; return; }
    var now = Date.now();
    sunClicks = sunClicks.filter(function (t) { return now >= t && now - t <= 1000; });
    sunClicks.push(now);
    if (sunClicks.length < 3) return;
    sunClicks = [];
    lastSunClickAt = 0;
    window.CyanCollection.run(cs);
  }

  function finishEasterEgg() {
    if (easterEggTimer) clearTimeout(easterEggTimer);
    easterEggTimer = null;
    easterEggActive = false;
    lastSunClickAt = 0;
    toolGroup.classList.remove("easter-active", "easter-stars");
    easterEgg.setAttribute("aria-hidden", "true");
    easterEgg.setAttribute("aria-label", "");
    easterEggText.textContent = "";
  }

  function playEasterEgg() {
    if (easterEggActive) return;
    var phrase = "星漢燦爛";
    easterEggActive = true;
    lastSunClickAt = 0;
    if (sunAnimationTimer) clearTimeout(sunAnimationTimer);
    if (starAnimationTimer) clearTimeout(starAnimationTimer);
    if (moonAnimationTimer) clearTimeout(moonAnimationTimer);
    sunButton.classList.remove("sun-burst");
    cloneButton.classList.remove("star-burst");
    durationButton.classList.remove("moon-burst");
    easterEgg.setAttribute("aria-hidden", "false");
    easterEgg.setAttribute("aria-label", phrase);
    easterEggText.textContent = phrase;
    toolGroup.classList.add("easter-active", "easter-stars");
    easterEggTimer = setTimeout(finishEasterEgg, easterEggDurationMs);
  }

  function playStarAnimation() {
    if (starAnimationTimer) clearTimeout(starAnimationTimer);
    cloneButton.classList.remove("star-burst");
    void cloneButton.offsetWidth;
    cloneButton.classList.add("star-burst");
    starAnimationTimer = setTimeout(function () {
      cloneButton.classList.remove("star-burst");
      starAnimationTimer = null;
    }, 900);
  }

  function playMoonAnimation() {
    if (moonAnimationTimer) clearTimeout(moonAnimationTimer);
    durationButton.classList.remove("moon-burst");
    void durationButton.offsetWidth;
    durationButton.classList.add("moon-burst");
    moonAnimationTimer = setTimeout(function () {
      durationButton.classList.remove("moon-burst");
      moonAnimationTimer = null;
    }, 900);
  }

  function flash(target, state) {
    target.classList.remove("success", "error");
    void target.offsetWidth;
    target.classList.add(state);
    setTimeout(function () { target.classList.remove(state); }, 700);
  }

  function executeClone() {
    if (cloneButton.disabled) return;
    playStarAnimation();
    cloneButton.disabled = true;
    cloneButton.classList.add("running");
    callHost("run", []).then(function (result) {
      cloneButton.disabled = false;
      cloneButton.classList.remove("running");
      if (!result || !result.ok) {
        flash(cloneButton, "error");
        window.alert(result && result.message ? result.message : "操作失败");
        return;
      }
      flash(cloneButton, "success");
      var data = result.data || {};
      cloneButton.title = "已创建 " + (data.binName || "新素材箱") + " · 克隆 " + (data.sequenceCount || 0) + " 个序列";
    });
  }

  function handleCloneClick() {
    var elapsed = Date.now() - lastSunClickAt;
    if (lastSunClickAt && elapsed >= 0 && elapsed <= easterEggWindowMs) {
      playStarAnimation();
      playEasterEgg();
      return;
    }
    executeClone();
  }

  function executeDuration() {
    if (durationButton.disabled) return;
    playMoonAnimation();
    durationButton.disabled = true;
    durationButton.classList.add("running");
    callHost("updateDurationNames", []).then(function (result) {
      durationButton.disabled = false;
      durationButton.classList.remove("running");
      if (!result || !result.ok) {
        flash(durationButton, "error");
        window.alert(result && result.message ? result.message : "操作失败");
        return;
      }
      flash(durationButton, "success");
      var data = result.data || {};
      durationButton.title = "已更新 " + (data.sequenceCount || 0) + " 个序列的时长标注";
    });
  }

  document.addEventListener("DOMContentLoaded", function () {
    toolGroup = document.getElementById("tool-group");
    easterEgg = document.getElementById("seal-easter-egg");
    easterEggText = document.getElementById("easter-egg-text");
    sunButton = document.getElementById("sun-play");
    cloneButton = document.getElementById("clone");
    durationButton = document.getElementById("duration");
    themeButton = document.getElementById("theme-cycle");
    sunButton.addEventListener("click", handleSunClick);
    sunButton.addEventListener("contextmenu", function (event) {
      event.preventDefault();
      sunClicks = []; lastSunClickAt = 0;
      window.CyanCollection.settings(cs);
    });
    document.addEventListener("mousedown", function (event) {
      if (!sunButton.contains(event.target) || event.button !== 0) sunClicks = [];
    }, true);
    cloneButton.addEventListener("click", function () { sunClicks = []; handleCloneClick(); });
    durationButton.addEventListener("click", function () { sunClicks = []; executeDuration(); });
    themeButton.addEventListener("click", function () { sunClicks = []; cycleTheme(); });
    applyThemePreset(storedThemePreset(), false);
    easterEgg.setAttribute("aria-hidden", "true");
  });
}());
