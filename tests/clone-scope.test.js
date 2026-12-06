"use strict";

const assert = require("assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const context = { Time: function () {} };
vm.createContext(context);
const jsxPath = path.join(__dirname, "..", "jsx", "date-clone.jsx");
const jsx = fs.readFileSync(jsxPath, "utf8").replace(/^#target[^\n]*\n/, "");
vm.runInContext(jsx, context);

const creator = context.CreatorDateClone;

function sequence(name) {
  return { name: name };
}

function bin(name, sequences) {
  return { type: "BIN", name: name, directSequences: sequences || [] };
}

function parent(items) {
  return { items: items };
}

creator.children = function (item) { return item.items || []; };
creator.directSequences = function (item) { return item.directSequences || []; };

const bin0907 = bin("Bin_0907", [sequence("Sequence 1m52s_0907")]);
const bin0908v2 = bin("Bin_0908-2", [sequence("Sequence 1m52s_0908-2")]);
const other0808 = bin("Other_0908", [sequence("Sequence 1m52s_0908-20")]);
const unrelatedParent = parent([
  bin("Bin_0908-9", [sequence("Sequence 1m52s_0908-9")])
]);
const currentParent = parent([bin0907, bin0908v2, other0808]);

assert.deepEqual(
  Array.from(creator.sequenceNamesInSiblingBinSeries(currentParent, "Bin_0908", "0908")),
  ["Sequence 1m52s_0907", "Sequence 1m52s_0908-2"]
);
assert.deepEqual(
  Array.from(creator.sequenceNamesInSiblingBinSeries(currentParent, "Other_0908", "0908")),
  ["Sequence 1m52s_0908-20"]
);
assert.equal(
  Array.from(creator.sequenceNamesInSiblingBinSeries(currentParent, "Bin_0908", "0908")).indexOf(
    unrelatedParent.items[0].directSequences[0].name
  ),
  -1
);

console.log("CClone sibling-bin scope tests passed.");
