"use strict";

const assert = require("assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

function FakeTime() { this.seconds = 0; }
FakeTime.prototype.getFormatted = function () { throw new Error("use arithmetic fallback"); };

const context = { Time: FakeTime };
vm.createContext(context);
const jsxPath = path.join(__dirname, "..", "jsx", "date-clone.jsx");
const jsx = fs.readFileSync(jsxPath, "utf8").replace(/^#target[^\n]*\n/, "");
vm.runInContext(jsx, context);

const creator = context.CreatorDateClone;
const ticksPerSecond = 254016000000;
const fps = 25;
const frameTicks = ticksPerSecond / fps;

function sequenceForFrames(frameCount) {
  return {
    name: "Test",
    timebase: String(frameTicks),
    end: String(frameCount * frameTicks),
    getInPoint: function () { return "-400000"; },
    getOutPoint: function () { return "-400000"; },
    getSettings: function () { throw new Error("fallback"); }
  };
}

function labelForFrames(frameCount) {
  const sequence = sequenceForFrames(frameCount);
  const info = creator.durationFrameCount(sequence);
  return creator.durationLabel(creator.durationParts(sequence, info));
}

assert.equal(labelForFrames(53 * fps + 12), "53s12f");
assert.equal(labelForFrames(12 * fps + 6), "12s06f");
assert.equal(labelForFrames(59 * fps), "59s");
assert.equal(labelForFrames(60 * fps), "1m00s");
assert.equal(labelForFrames(61 * fps + 1), "1m01s01f");
assert.equal(labelForFrames(69 * fps), "1m09s");
assert.equal(labelForFrames(70 * fps), "1m10s");
assert.equal(labelForFrames(72 * fps + 13), "1m12s13f");
assert.equal(labelForFrames(98 * fps), "1m38s");

const inOutSequence = sequenceForFrames(300 * fps);
inOutSequence.getInPoint = function () { return "10"; };
inOutSequence.getOutPoint = function () { return String(82 + 13 / fps); };
inOutSequence.getInPointAsTime = function () { return { ticks: String(10 * ticksPerSecond) }; };
inOutSequence.getOutPointAsTime = function () { return { ticks: String((82 * fps + 13) * frameTicks) }; };
const inOutInfo = creator.durationFrameCount(inOutSequence);
assert.equal(inOutInfo.source, "inOut");
assert.equal(creator.durationLabel(creator.durationParts(inOutSequence, inOutInfo)), "1m12s13f");

assert.equal(
  creator.nameWithDuration("Sequence 1m38s_0908", "53s12f"),
  "Sequence 53s12f_0908"
);
assert.equal(
  creator.nameWithDuration("Sequence_0908", "1m12s13f"),
  "Sequence 1m12s13f_0908"
);
assert.equal(
  creator.nameWithDuration("Sequence", "69s"),
  "Sequence 69s"
);

const activeSequence = sequenceForFrames(72 * fps + 13);
activeSequence.name = "Sequence 1m38s_0908";
activeSequence.sequenceID = "active-1";
activeSequence.projectItem = { nodeId: "project-sequence-1", name: activeSequence.name };
activeSequence.end = String((72 * fps + 13) * frameTicks);
context.app = {
  project: {
    activeSequence: activeSequence,
    sequences: { numSequences: 1, 0: activeSequence }
  },
  getCurrentProjectViewSelection: function () { return [activeSequence.projectItem]; }
};
const activeResult = JSON.parse(creator.updateDurationNames());
assert.equal(activeResult.ok, true);
assert.equal(activeResult.data.sequenceCount, 1);
assert.equal(activeSequence.name, "Sequence 1m12s13f_0908");
assert.equal(activeSequence.projectItem.name, "Sequence 1m12s13f_0908");

const selectedSequence = sequenceForFrames(53 * fps + 12);
selectedSequence.name = "Selected_0908";
selectedSequence.sequenceID = "selected-2";
selectedSequence.projectItem = { nodeId: "project-sequence-2", name: selectedSequence.name };
context.app.project.sequences = { numSequences: 2, 0: activeSequence, 1: selectedSequence };
context.app.getCurrentProjectViewSelection = function () { return [selectedSequence.projectItem]; };
const selectedResult = JSON.parse(creator.updateDurationNames());
assert.equal(selectedResult.ok, true);
assert.equal(selectedSequence.name, "Selected 53s12f_0908");

console.log("CClone duration tests passed.");
