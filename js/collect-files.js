"use strict";

// Loaded only when collecting media, in CEP's Node context.
const fs = require("fs");
const fsp = fs.promises;
const path = require("path");

async function directory(value) {
  if (typeof value !== "string" || !path.isAbsolute(value) || !(await fsp.stat(value)).isDirectory())
    throw new Error("存放目录不可用，请重新选择。");
  return fsp.realpath(value);
}

function safeLabel(value) {
  // Only the *package folder* is sanitized, never a media filename.
  return Array.from(String(value || "Selection").replace(/[<>:"/\\|?*\x00-\x1f]/g, "_")
    .replace(/^\.+|[. ]+$/g, "")).slice(0, 44).join("") || "Selection";
}

async function collect(data, parent, progress) {
  const dest = await directory(parent);
  const plan = [], seen = new Set(), names = new Map();
  for (const entry of data.files) {
    const src = entry.path;
    if (!path.isAbsolute(src)) throw new Error("不是本地媒体路径：" + src);
    const name = path.basename(src);
    if ((entry.still !== true && /\d\.(?:png|jpe?g|tiff?|bmp|gif|dpx|exr|tga|cin|psd|dng|heic|webp|jp2)$/i.test(name)) ||
        /\.(?:r3d|aepx?|mts|m2ts)$/i.test(name) ||
        /[/\\](?:BDMV|BPAV|XDROOT|CONTENTS[/\\](?:VIDEO|AUDIO|CLIPS001))[/\\]/i.test(src)) {
      throw new Error("可能含多文件依赖，请用项目管理器处理：" + name);
    }
    const real = await fsp.realpath(src);
    const identity = JSON.stringify([real, name]);
    if (seen.has(identity)) continue;
    seen.add(identity);
    const st = await fsp.stat(real);
    if (!st.isFile()) throw new Error("不是普通媒体文件：" + name);
    await fsp.access(real, fs.constants.R_OK);
    // Also protect on case-insensitive and Unicode-normalising filesystems.
    const key = name.normalize("NFC").toLowerCase(), ordinal = (names.get(key) || 0) + 1;
    names.set(key, ordinal);
    plan.push({real, name, group: ordinal === 1 ? "Media" : "Media-" + ordinal, st});
  }
  if (!plan.length) throw new Error("选区为空。");
  const prefix = "Cyan Copy - " + safeLabel(data.label);
  let out;
  for (let n = 1; ; n++) {
    out = path.join(dest, prefix + (n === 1 ? "" : " (" + n + ")"));
    try { await fsp.mkdir(out, {mode: 0o700}); break; }
    catch (e) { if (e.code !== "EEXIST") throw e; }
  }
  const marker = path.join(out, "INCOMPLETE.txt");
  try {
    await fsp.writeFile(marker, "Collection incomplete / 此包尚未完成\n", {flag: "wx"});
    const made = new Set();
    for (let i = 0; i < plan.length; i++) {
      const f = plan[i], folder = path.join(out, f.group);
      if (!made.has(folder)) { await fsp.mkdir(folder); made.add(folder); }
      if (progress) progress(i + 1, plan.length);
      const target = path.join(folder, f.name);
      await fsp.copyFile(f.real, target, fs.constants.COPYFILE_EXCL);
      const after = await fsp.stat(f.real), copy = await fsp.stat(target);
      if (after.size !== f.st.size || after.mtimeMs !== f.st.mtimeMs || copy.size !== f.st.size)
        throw new Error("复制期间源文件发生变化：" + f.name);
    }
    await fsp.unlink(marker);
    return {folder: out, count: plan.length};
  } catch (e) {
    // Never recursively delete a user-visible destination to roll back.
    throw new Error("打包未完成：" + out + "\n" + e.message);
  }
}

module.exports = {collect, directory};
