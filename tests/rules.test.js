"use strict";

const assert = require("assert");

function validDateMatch(name) {
  return /(?:0[1-9]|1[0-2])(?:0[1-9]|[12][0-9]|3[01])/.exec(String(name));
}

function updatedNameInfo(name, today) {
  const match = validDateMatch(name);
  if (!match) return null;
  let remainder = name.slice(match.index + 4);
  const versionMatch = /^(?:-\d+)+/.exec(remainder);
  if (versionMatch) {
    const afterVersion = remainder.slice(versionMatch[0].length);
    if (afterVersion === "" || /^[\s_]/.test(afterVersion)) remainder = afterVersion;
  }
  return { name: name.slice(0, match.index) + today + remainder, insertionIndex: match.index + 4 };
}

function effectiveMMDD(date) {
  const effective = new Date(date.getTime());
  if (effective.getHours() < 6) effective.setDate(effective.getDate() - 1);
  return `${String(effective.getMonth() + 1).padStart(2, "0")}${String(effective.getDate()).padStart(2, "0")}`;
}

function uniqueName(baseName, existingNames, insertionIndex) {
  if (!existingNames.includes(baseName)) return baseName;
  const prefix = baseName.slice(0, insertionIndex);
  const remainder = baseName.slice(insertionIndex);
  for (let number = 2; number < 100000; number += 1) {
    const candidate = `${prefix}-${number}${remainder}`;
    if (!existingNames.includes(candidate)) return candidate;
  }
  throw new Error("No unique name");
}

function nextDateVersionName(baseName, existingNames, insertionIndex) {
  const prefix = baseName.slice(0, insertionIndex);
  const suffix = baseName.slice(insertionIndex);
  const versionPrefix = `${prefix}-`;
  let maximum = 0;
  for (const existingValue of existingNames) {
    const existing = String(existingValue);
    if (existing === baseName) {
      maximum = Math.max(maximum, 1);
      continue;
    }
    if (!existing.startsWith(versionPrefix)) continue;
    const numberEnd = existing.length - suffix.length;
    if (numberEnd <= versionPrefix.length) continue;
    if (suffix && existing.slice(numberEnd) !== suffix) continue;
    const numberText = existing.slice(versionPrefix.length, numberEnd);
    if (!/^\d+$/.test(numberText)) continue;
    const version = Number(numberText);
    if (version >= 2) maximum = Math.max(maximum, version);
  }
  return maximum === 0 ? baseName : `${prefix}-${maximum + 1}${suffix}`;
}

assert.deepEqual(updatedNameInfo("测试0907", "0908"), { name: "测试0908", insertionIndex: 6 });
assert.deepEqual(updatedNameInfo("测试0907-4", "0908"), { name: "测试0908", insertionIndex: 6 });
assert.deepEqual(updatedNameInfo("测试0907-2-3", "0908"), { name: "测试0908", insertionIndex: 6 });
assert.deepEqual(updatedNameInfo("测试0907-2 文案", "0908"), { name: "测试0908 文案", insertionIndex: 6 });
assert.deepEqual(updatedNameInfo("测试0907-2_文案", "0908"), { name: "测试0908_文案", insertionIndex: 6 });
assert.deepEqual(updatedNameInfo("测试0907-2机位", "0908"), { name: "测试0908-2机位", insertionIndex: 6 });
assert.equal(updatedNameInfo("测试", "0908"), null);
assert.equal(uniqueName("测试0908", ["测试0908"], 6), "测试0908-2");
assert.equal(uniqueName("测试0908", ["测试0908", "测试0908-2"], 6), "测试0908-3");
assert.equal(uniqueName("成片0908版", ["成片0908版"], 6), "成片0908-2版");
assert.equal(nextDateVersionName("Sequence 1m52s_0908", [], 19), "Sequence 1m52s_0908");
assert.equal(
  nextDateVersionName("Sequence 1m52s_0908", ["Sequence 1m52s_0908-2"], 19),
  "Sequence 1m52s_0908-3"
);
assert.equal(
  nextDateVersionName("Sequence 1m52s_0908", ["Sequence 1m52s_0908", "Sequence 1m52s_0908-2"], 19),
  "Sequence 1m52s_0908-3"
);
assert.equal(
  nextDateVersionName("Sequence 1m52s_0908", ["Sequence 1m52s_0908-3"], 19),
  "Sequence 1m52s_0908-4"
);
assert.equal(
  nextDateVersionName("Sequence 1m52s_0908", ["Sequence 1m52s_0908-2 Alt Cut"], 19),
  "Sequence 1m52s_0908"
);
assert.equal(
  uniqueName("Sequence 1m38s_0908 Alt Cut", ["Sequence 1m38s_0908"], 20),
  "Sequence 1m38s_0908 Alt Cut"
);

const existingProjectSequences = [
  "Sequence 1m38s_0907",
  "Sequence 1m38s_0907-2",
  "Sequence 1m38s_0907 Alt Cut"
];
const baseSequence = updatedNameInfo("Sequence 1m38s_0907-2", "0907");
const alternateSequence = updatedNameInfo("Sequence 1m38s_0907-2 Alt Cut", "0907");
assert.equal(
  uniqueName(baseSequence.name, existingProjectSequences, baseSequence.insertionIndex),
  "Sequence 1m38s_0907-3"
);
assert.equal(
  uniqueName(alternateSequence.name, existingProjectSequences, alternateSequence.insertionIndex),
  "Sequence 1m38s_0907-2 Alt Cut"
);

assert.equal(effectiveMMDD(new Date(2026, 8, 8, 0, 0, 0)), "0907");
assert.equal(effectiveMMDD(new Date(2026, 8, 8, 5, 59, 59)), "0907");
assert.equal(effectiveMMDD(new Date(2026, 8, 8, 6, 0, 0)), "0908");
assert.equal(effectiveMMDD(new Date(2026, 0, 1, 2, 0, 0)), "1231");

console.log("CClone rule tests passed.");
