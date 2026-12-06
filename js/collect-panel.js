(function () {
  "use strict";
  var key = "cyanCopy.collection.v1", cs, sheet, prefs, auto, folder, status, close, busy = false;
  function read() {
    try { return JSON.parse(window.localStorage.getItem(key)) || {}; }
    catch (_) { return {}; }
  }
  function save(enabled, path) {
    window.localStorage.setItem(key, JSON.stringify({enabled: !!enabled, path: path || ""}));
    refresh();
  }
  function refresh() {
    var p = read();
    auto.checked = p.enabled === true && !!p.path;
    folder.textContent = p.path ? p.path.split(/[/\\]/).filter(Boolean).pop() || p.path : "选择目录…";
    folder.title = p.path ? "更换：" + p.path : "选择或新建目录";
  }
  function host(method) {
    return new Promise(function (resolve, reject) {
      // No short timeout: the native directory picker may legitimately stay open.
      cs.evalScript("CreatorDateClone." + method + "()", function (raw) {
        try {
          var result = JSON.parse(raw);
          if (!result.ok) throw new Error(result.message);
          resolve(result.data);
        } catch (e) { reject(e); }
      });
    });
  }
  function hide() {
    if (busy) return;
    sheet.hidden = true;
    document.body.classList.remove("pack-open");
    document.getElementById("sun-play").focus();
  }
  function show(settings, msg) {
    sheet.hidden = false;
    document.body.classList.add("pack-open");
    prefs.hidden = !settings; status.hidden = settings;
    status.textContent = msg || ""; status.title = msg || "";
    close.disabled = busy;
    if (!busy) (settings ? auto : close).focus();
  }
  async function changePrefs(picking) {
    if (busy) return;
    var p = read(), enabled = auto.checked, target = p.path;
    busy = true;
    try {
      if (picking || (enabled && !target)) {
        target = await host("pickCollectionFolder");
        if (!target) { refresh(); return; }
      }
      save(enabled, target);
    } catch (e) {
      busy = false; show(false, "设置未保存：" + e.message);
    } finally { busy = false; }
  }
  function bind(bridge) {
    cs = bridge;
    if (sheet) return;
    function el(id) { return document.getElementById(id); }
    sheet = el("pack-sheet"); prefs = el("pack-prefs"); auto = el("pack-auto");
    folder = el("pack-folder"); status = el("pack-status"); close = el("pack-close");
    folder.addEventListener("click", function () { changePrefs(true); });
    auto.addEventListener("change", function () { changePrefs(false); });
    close.addEventListener("click", hide);
    document.addEventListener("keydown", function (e) {
      if (!sheet.hidden && e.key === "Escape") { e.preventDefault(); hide(); }
    });
  }
  window.CyanCollection = {
    settings: function (bridge) {
      bind(bridge);
      if (!busy) { refresh(); show(true); }
    },
    run: async function (bridge) {
      bind(bridge);
      if (busy || !sheet.hidden) return;
      busy = true;
      try {
        show(false, "正在读取选区…");
        var data = await host("collectSelection");
        var load = window.cep_node ? window.cep_node.require : require;
        var copier = load(load("path").join(cs.getSystemPath(SystemPath.EXTENSION), "js", "collect-files.js"));
        var p = read(), target = null;
        if (p.enabled === true && p.path) {
          try { target = await copier.directory(p.path); } catch (_) { /* ask for a replacement */ }
        }
        if (!target) {
          target = await host("pickCollectionFolder");
          if (!target) { busy = false; hide(); return; }
          if (p.enabled === true) save(true, target);
        }
        var result = await copier.collect(data, target, function (n, total) {
          status.textContent = "正在复制 " + n + " / " + total;
        });
        busy = false;
        show(false, "已收集 " + result.count + " 个文件" +
          (data.skippedSequences ? "（略过 " + data.skippedSequences + " 个序列）" : "") + "\n" + result.folder);
      } catch (e) {
        busy = false; show(false, e.message || String(e));
      }
    }
  };
}());
