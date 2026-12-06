"use strict";

const assert = require("assert");

let themeListener;
let domReady;
const storedValues = {};
let environment = {
  appSkinInfo: {
    appBarBackgroundColor: { color: { red: 64, green: 65, blue: 66, alpha: 255 } },
    panelBackgroundColorSRGB: { color: { red: 52.2, green: 53.1, blue: 54.4, alpha: 255 } }
  }
};
const properties = {};
function fakeButton() {
  const listeners = {};
  const attributes = {};
  return {
    disabled: false,
    title: "",
    listeners: listeners,
    addEventListener: function (type, listener) { listeners[type] = listener; },
    getAttribute: function (name) { return attributes[name]; },
    setAttribute: function (name, value) { attributes[name] = String(value); },
    classList: { add: function () {}, remove: function () {} }
  };
}
const button = fakeButton();
const themeCycle = fakeButton();
const groupClasses = new Set();
const toolGroup = {
  classList: {
    add: function (name) { groupClasses.add(name); },
    remove: function (name) { groupClasses.delete(name); }
  }
};
function FakeCSInterface() {}
FakeCSInterface.THEME_COLOR_CHANGED_EVENT = "com.adobe.csxs.events.ThemeColorChanged";
FakeCSInterface.prototype.getHostEnvironment = function () { return environment; };
FakeCSInterface.prototype.addEventListener = function (type, listener) {
  if (type === FakeCSInterface.THEME_COLOR_CHANGED_EVENT) themeListener = listener;
};

global.CSInterface = FakeCSInterface;
global.window = {
  __adobe_cep__: {
    getHostEnvironment: function () { return JSON.stringify(environment); }
  },
  localStorage: {
    getItem: function (key) { return storedValues[key] || null; },
    setItem: function (key, value) { storedValues[key] = value; }
  },
  addEventListener: function () {},
  alert: function () {}
};
global.document = {
  body: { style: {} },
  documentElement: {
    style: {
      colorScheme: "",
      setProperty: function (name, value) { properties[name] = value; }
    },
    addEventListener: function () {}
  },
  addEventListener: function (type, listener) {
    if (type === "DOMContentLoaded") domReady = listener;
  },
  getElementById: function (id) {
    if (id === "tool-group") return toolGroup;
    if (id === "theme-cycle") return themeCycle;
    return button;
  }
};

require("../js/main.js");
domReady();

assert.equal(properties["--panel-background"], "rgb(50, 50, 50)");
assert.equal(global.document.body.style.backgroundColor, "rgb(50, 50, 50)");
assert.equal(global.document.documentElement.style.colorScheme, "dark");
assert.equal(themeListener, undefined);
assert.equal(themeCycle.getAttribute("data-theme"), "dark");

themeCycle.listeners.click();
assert.equal(properties["--panel-background"], "rgb(230, 230, 230)");
assert.equal(global.document.documentElement.style.colorScheme, "light");
assert.equal(storedValues["cclone.themePresetCycle"], "light");
assert.equal(themeCycle.getAttribute("data-theme"), "light");

themeCycle.listeners.click();
assert.equal(properties["--panel-background"], "rgb(29, 29, 29)");
assert.equal(storedValues["cclone.themePresetCycle"], "darkest");
assert.equal(themeCycle.getAttribute("data-theme"), "darkest");

themeCycle.listeners.click();
assert.equal(properties["--panel-background"], "rgb(50, 50, 50)");
assert.equal(global.document.documentElement.style.colorScheme, "dark");
assert.equal(storedValues["cclone.themePresetCycle"], "dark");
assert.equal(themeCycle.getAttribute("data-theme"), "dark");

environment = {
  appSkinInfo: {
    panelBackgroundColor: { color: { red: 231, green: 232, blue: 233, alpha: 255 } }
  }
};
assert.equal(properties["--panel-background"], "rgb(50, 50, 50)");
assert.equal(global.document.documentElement.style.colorScheme, "dark");

console.log("CClone theme tests passed.");
