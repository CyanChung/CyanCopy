"use strict";
const assert = require("assert").strict, vm = require("vm");
const fs = require("fs"), f = fs.promises, path = require("path"), os = require("os");
const copier = require("../js/collect-files");
const host = vm.createContext({app: {project: {}}});
vm.runInContext(fs.readFileSync(path.join(__dirname, "../jsx/date-clone.jsx"), "utf8").replace(/^#target[^\n]*\n/, ""), host);
function snapshot(items) {
  host.app.getCurrentProjectViewSelection = () => items;
  return JSON.parse(host.CreatorDateClone.collectSelection());
}
const clip = (id, file) => ({nodeId: id, name: "PR alias", getMediaPath: () => file});
function bin(id, children) { return {name: "Rushes", type: "BIN", nodeId: id, children: Object.assign(children, {numItems: children.length})}; }

(async function () {
  const tmp = await f.mkdtemp(path.join(os.tmpdir(), "cyan-collection-test-"));
  try {
    const out = path.join(tmp, "out"), a = path.join(tmp, "一"), b = path.join(tmp, "二");
    await Promise.all([out,a,b].map(d => f.mkdir(d)));
    const name = "原片 01 #%.mov", pa = path.join(a,name), pb = path.join(b,name);
    await f.writeFile(pa, Buffer.from([0,1,2,255]));
    await f.writeFile(pb, "different");
    const ca = clip(1, pa), cb = clip(2, pb);
    const seq = {nodeId: 3, isSequence: () => true, getMediaPath() {throw Error("must not follow sequence");}};
    const sel = snapshot([bin(5,[ca,bin(4,[cb,seq])]), ca, clip(6,pa)]);
    assert.equal(sel.ok, true); assert.equal(sel.data.skippedSequences, 1);
    assert.equal(snapshot([]).ok, false); assert.equal(snapshot([seq]).ok,false);
    assert.equal(snapshot([Object.assign(clip(7,pa),{isOffline: () => true})]).ok,false);
    assert.equal(snapshot([Object.assign(clip(8,pa),{isMergedClip: () => true})]).ok,false);
    const old=path.join(out,"Cyan Copy - Selection");
    await f.mkdir(old); await f.writeFile(path.join(old,"KEEP"),"keep");
    const result = await copier.collect(sel.data,out);
    assert.notEqual(result.folder,await f.realpath(old)); assert.equal(result.count,2);
    assert.deepEqual(await f.readFile(path.join(result.folder,"Media",name)), await f.readFile(pa));
    assert.deepEqual(await f.readFile(path.join(result.folder,"Media-2",name)), await f.readFile(pb));
    assert.deepEqual((await f.readdir(result.folder)).sort(),["Media","Media-2"]);
    assert.equal(await f.readFile(path.join(old,"KEEP"),"utf8"),"keep");
    const before = await f.readdir(out);
    await assert.rejects(copier.collect({files:[{path:pa},{path:path.join(b,"missing.mov")}]},out));
    await assert.rejects(copier.collect({files:[{path:path.join(b,"frame0003.exr")}]},out),/依赖/);
    assert.deepEqual(await f.readdir(out),before);
    const extra = await copier.collect({files:[{path:pa}],label:"../../escape"},out);
    assert.equal(path.dirname(extra.folder),await f.realpath(out));
    const jpg = path.join(a,"photo01.jpg");
    await f.writeFile(jpg,"single");
    const single = Object.assign(clip(10,jpg),{getProjectMetadata:()=>'<x:Column.Intrinsic.MediaType>Still Image</x:Column.Intrinsic.MediaType>'});
    assert.equal((await copier.collect(snapshot([single]).data,out)).count,1);
    await assert.rejects(copier.collect(sel.data,out,n => {if(n===2) throw new Error("simulated interruption");}),/打包未完成/);
    assert.ok((await f.readdir(out)).some(dir=>fs.existsSync(path.join(out,dir,"INCOMPLETE.txt"))));
    console.log("Collection host and real-file isolation tests passed.");
  } finally { await f.rm(tmp,{recursive:true,force:true}); }
})().catch(e=>{console.error(e);process.exitCode=1;});
