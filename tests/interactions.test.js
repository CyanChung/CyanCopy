"use strict";

const assert = require("assert");
const fs = require("fs");
const path = require("path");
const originalDateNow = Date.now;

function fakeButton() {
  const listeners = {};
  const classes = new Set();
  const attributes = {};
  return {
    disabled: false,
    title: "",
    textContent: "",
    offsetWidth: 43,
    listeners,
    addEventListener: function (type, listener) { listeners[type] = listener; },
    getAttribute: function (name) { return attributes[name]; },
    setAttribute: function (name, value) { attributes[name] = String(value); },
    classList: {
      add: function () {
        for (let index = 0; index < arguments.length; index++) classes.add(arguments[index]);
      },
      remove: function () {
        for (let index = 0; index < arguments.length; index++) classes.delete(arguments[index]);
      },
      contains: function (name) { return classes.has(name); }
    }
  };
}

(async function () {
  let domReady;
  const calls = [];
  const stored = {};
  const sunButton = fakeButton();
  const cloneButton = fakeButton();
  const durationButton = fakeButton();
  const themeButton = fakeButton();
  const toolGroup = fakeButton();
  const easterEgg = fakeButton();
  const easterEggText = fakeButton();
  let now = 10000;
  Date.now = function () { return now; };

  function FakeCSInterface() {}
  FakeCSInterface.prototype.evalScript = function (expression, callback) {
    calls.push(expression);
    callback(JSON.stringify({ ok: true, data: { sequenceCount: 1, binName: "Bin_0910" } }));
  };

  global.CSInterface = FakeCSInterface;
  global.window = {
    localStorage: {
      getItem: function (key) { return stored[key] || null; },
      setItem: function (key, value) { stored[key] = value; }
    },
    alert: function (message) { throw new Error("Unexpected alert: " + message); },
    cep: {
      fs: {
        showOpenDialog: function () { throw new Error("Decorative sun must not open a file dialog"); },
        readFile: function () { throw new Error("Decorative sun must not read a file"); },
        writeFile: function () { throw new Error("Decorative sun must not write a file"); }
      }
    }
  };
  global.document = {
    body: { style: {} },
    documentElement: { style: { setProperty: function () {} } },
    addEventListener: function (type, listener) {
      if (type === "DOMContentLoaded") domReady = listener;
    },
    getElementById: function (id) {
      if (id === "tool-group") return toolGroup;
      if (id === "seal-easter-egg") return easterEgg;
      if (id === "easter-egg-text") return easterEggText;
      if (id === "sun-play") return sunButton;
      if (id === "clone") return cloneButton;
      if (id === "duration") return durationButton;
      if (id === "theme-cycle") return themeButton;
      throw new Error("Unknown element: " + id);
    }
  };

  require("../js/main.js");
  domReady();

  const callsBeforeSun = calls.length;
  let packages = 0, settings = 0;
  window.CyanCollection = {run() { packages++; }, settings() { settings++; }};
  sunButton.listeners.click();
  assert.equal(sunButton.classList.contains("sun-burst"), true);
  assert.equal(calls.length, callsBeforeSun);
  assert.equal(sunButton.disabled, false);

  // Repeated clicks restart the animation and remain side-effect free.
  sunButton.listeners.click();
  assert.equal(sunButton.classList.contains("sun-burst"), true);
  assert.equal(calls.length, callsBeforeSun);

  // First click to third click, not two adjacent one-second intervals.
  now += 2000; sunButton.listeners.click();
  now += 600; sunButton.listeners.click();
  now += 600; sunButton.listeners.click();
  assert.equal(packages, 0);
  now += 400; sunButton.listeners.click();
  assert.equal(packages, 1);
  sunButton.listeners.click();
  sunButton.listeners.contextmenu({preventDefault() {}});
  sunButton.listeners.click(); sunButton.listeners.click();
  assert.equal(settings, 1); assert.equal(packages, 1);
  themeButton.listeners.click();
  now += 20; sunButton.listeners.click();
  assert.equal(packages, 1);
  // Restore the original theme for the separate theme assertions below.
  themeButton.listeners.click(); themeButton.listeners.click();

  now += 1001;
  cloneButton.listeners.click();
  durationButton.listeners.click();
  assert.equal(cloneButton.classList.contains("star-burst"), true);
  assert.equal(durationButton.classList.contains("moon-burst"), true);
  await new Promise(function (resolve) { setTimeout(resolve, 30); });
  assert.ok(calls.some(function (value) { return value.indexOf("CreatorDateClone.run(") === 0; }));
  assert.ok(calls.some(function (value) { return value.indexOf("CreatorDateClone.updateDurationNames(") === 0; }));
  assert.equal(cloneButton.disabled, false);
  assert.equal(durationButton.disabled, false);

  const callsBeforeMoonAfterSun = calls.length;
  now += 1000;
  sunButton.listeners.click();
  now += 500;
  durationButton.listeners.click();
  await new Promise(function (resolve) { setTimeout(resolve, 30); });
  assert.equal(calls.length, callsBeforeMoonAfterSun + 1);
  assert.equal(toolGroup.classList.contains("easter-active"), false);
  assert.equal(easterEgg.getAttribute("aria-hidden"), "true");

  const html = fs.readFileSync(path.join(__dirname, "..", "index.html"), "utf8");
  assert.ok(html.indexOf('id="duration"') < html.indexOf('id="clone"'));
  assert.ok(html.indexOf('id="clone"') < html.indexOf('id="sun-play"'));
  assert.ok(html.indexOf('src="icons/easter-stars.png"') >= 0);
  assert.ok(html.indexOf("火+闌, 火+粲, 漢, and 曐") >= 0);
  assert.equal(html.indexOf("easter-shuowen"), -1);

  assert.equal(themeButton.getAttribute("data-theme"), "dark");
  themeButton.listeners.click();
  assert.equal(stored["cclone.themePresetCycle"], "light");
  assert.equal(themeButton.getAttribute("data-theme"), "light");

  const callsBeforeStarsEgg = calls.length;
  now += 5000;
  sunButton.listeners.click();
  now += 500;
  cloneButton.listeners.click();
  assert.equal(calls.length, callsBeforeStarsEgg);
  assert.equal(toolGroup.classList.contains("easter-active"), true);
  assert.equal(toolGroup.classList.contains("easter-stars"), true);
  assert.equal(easterEgg.getAttribute("aria-label"), "星漢燦爛");
  assert.equal(easterEggText.textContent, "星漢燦爛");

  await new Promise(function (resolve) { setTimeout(resolve, 3020); });
  assert.equal(toolGroup.classList.contains("easter-active"), false);
  assert.equal(toolGroup.classList.contains("easter-stars"), false);
  assert.equal(easterEgg.getAttribute("aria-hidden"), "true");
  assert.equal(easterEggText.textContent, "");
  assert.equal(sunButton.classList.contains("sun-burst"), false);
  assert.equal(cloneButton.classList.contains("star-burst"), false);
  assert.equal(durationButton.classList.contains("moon-burst"), false);
  Date.now = originalDateNow;
  console.log("CClone interaction tests passed.");
}()).catch(function (error) {
  Date.now = originalDateNow;
  console.error(error);
  process.exit(1);
});
