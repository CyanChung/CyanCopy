"use strict";
const assert = require("assert").strict, fs = require("fs"), path = require("path"), vm = require("vm");
const source = fs.readFileSync(path.join(__dirname,"../js/collect-panel.js"),"utf8");
const stored = {}, picked = [], copied = [], requested = [];
function boot() {
  const elements = {};
  const document = {body:{classList:{add(){},remove(){}}},addEventListener(){},getElementById(id) {
    return elements[id] || (elements[id] = {hidden:true,focus(){},addEventListener(name,cb){this[name]=cb;}});
  }};
  const window = {localStorage:{getItem:k=>stored[k],setItem:(k,v)=>{stored[k]=v;}}};
  const copier = {directory:async p=>{if(p==="/missing")throw Error();return p;},
    collect:async (d,p,progress)=>{copied.push(p);progress(1,1);return {count:1,folder:p};}};
  const cs = {getSystemPath:()=>"/ext",evalScript(expr,cb){
    requested.push(expr);
    cb(JSON.stringify({ok:true,data:expr.includes("pickCollectionFolder")?picked.shift():{files:[{path:"/clip.mov"}]}}));
  }};
  vm.runInNewContext(source,{window,document,SystemPath:{EXTENSION:1},require:k=>k==="path"?path:copier});
  return {ui:window.CyanCollection,cs,el:elements};
}
(async()=>{
  let {ui,cs,el}=boot();
  picked.push(null);
  await ui.run(cs); assert.equal(copied.length,0); assert.equal(el["pack-sheet"].hidden,true);
  picked.push("/once"); await ui.run(cs); assert.deepEqual(copied,["/once"]);
  el["pack-close"].click(); ui.settings(cs);
  picked.push("/preset"); el["pack-auto"].checked=true; el["pack-auto"].change();
  await new Promise(resolve=>setImmediate(resolve));
  ({ui,cs,el}=boot()); // panel reopened; localStorage survived
  const count=requested.filter(s=>s.includes("pickCollectionFolder")).length;
  await Promise.all([ui.run(cs),ui.run(cs)]);
  assert.deepEqual(copied,["/once","/preset"]);
  assert.equal(requested.filter(s=>s.includes("pickCollectionFolder")).length,count);
  el["pack-close"].click(); ui.settings(cs); el["pack-auto"].checked=false;
  el["pack-auto"].change(); el["pack-close"].click();
  picked.push("/new"); await ui.run(cs); assert.equal(copied.pop(),"/new");
  console.log("Destination settings, cancellation and busy-guard tests passed.");
})().catch(e=>{console.error(e);process.exitCode=1;});
