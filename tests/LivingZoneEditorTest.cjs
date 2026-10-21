// End-to-end DOM simulation for Living placement. Runs with: node tests/LivingZoneEditorTest.cjs
const assert=require("node:assert/strict"),fs=require("node:fs"),path=require("node:path"),vm=require("node:vm");
const StudioModel=require("../toolkit/studio-model.js"),MapModel=require("../toolkit/map-model.js"),CollisionPaint=require("../toolkit/collision-paint.js");
const elements=new Map(),listeners={},drawn=[];let saved;
const ctx=new Proxy({fillText:(text)=>drawn.push(String(text))},{get:(target,key)=>target[key]||(()=>{}),set:(target,key,value)=>(target[key]=value,true)});
class Element{
 constructor(id){this.id=id;this.value={ "map-region":"karakuyu","map-tool":"select","map-grid":"16","map-roads":"legacy","map-collision-tool":"off","map-collision-width":"4" }[id]||"";this.checked=id==="map-collision-view";this.style={};this.options=[];this.tagName="DIV";this.textContent="";}
 getContext(){return ctx;}
 getBoundingClientRect(){return {left:0,top:0,width:1248,height:832};}
 setPointerCapture(){}
 replaceChildren(){this.options=[];}
 add(value){this.options.push(value);}
 append(){}
 click(){this.onclick?.();}
}
const get=id=>{if(!elements.has(id))elements.set(id,new Element(id));return elements.get(id);};
const document={getElementById:get,createElement:tag=>new Element(tag),createTextNode:text=>({textContent:text})};
const Option=function(text,value){this.text=text;this.value=value;};
class Image{constructor(){this.complete=true;this.naturalWidth=128;this.naturalHeight=128;this.onload=null;this.onerror=null;}set src(v){this._src=v;}}
const window={addEventListener:(name,handler)=>{listeners[name]=handler;}};
const layout={schema_version:1,regions:{karakuyu:[],sile:[]}};
const zone={x:920,y:560,width:220,height:190,capacity:40,regrowth:0,access:"public"};
const zones={schema_version:1,regions:{karakuyu:{meeting:zone},sile:{}}};
const world={schema_version:1,regions:{karakuyu:{homes:[],npcs:[]},sile:{homes:[],npcs:[]}}};
const fetch=async url=>({ok:true,json:async()=>url==="/asset-index"?[]:url.includes("zones.json")?structuredClone(zones):url.includes("world.json")?structuredClone(world):{}});
const StudioSave={load:async kind=>structuredClone(kind==="maplayout"?layout:{}),save:async(kind,doc)=>{saved={kind,doc:structuredClone(doc)};return {path:"content/living/maplayout.json"};}};
const ToolkitEditor={setDocuments(){},getDocuments(){return structuredClone({world,zones,maplayout:layout});}};
const code=fs.readFileSync(path.join(__dirname,"../toolkit/map-ui.js"),"utf8");
vm.runInNewContext(code,{document,window,Image,Option,StudioSave,StudioModel,MapModel,CollisionPaint,ToolkitEditor,LivingSchema:{defaults:{zones}},crypto:{randomUUID:()=>String(Date.now())},structuredClone,fetch,console,Date,Math});
(async()=>{
 await new Promise(resolve=>setImmediate(resolve));
 const canvas=get("map-canvas");
 get("map-living-draw").click();
 assert.equal(get("map-tool").value,"housing","Prominent Living button enables drawing");
 assert.equal(get("map-collision-tool").value,"off","Brush modes must not steal drawing input");
 canvas.onpointerdown({clientX:120,clientY:240,pointerId:1});
 canvas.onpointermove({clientX:320,clientY:380,pointerId:1});
 canvas.onpointerup();
 let data=window.ToolkitMapSnapshot();
 let living=data.maplayout.housing_zones.karakuyu;
 assert.equal(living.length,1,"One Living rectangle is created");
 assert.ok(living[0].width>=96&&living[0].height>=96);
 assert.deepEqual(MapModel.validate(data.maplayout),[],"Living region must save without schema errors");
 assert.deepEqual(data.zones,zones,"Existing cemetery/water/meeting schema is untouched");
 assert.ok(drawn.some(label=>label==="Living 1"),"Map renders a zone-like Living label");
 get("map-living-save").click();
 await new Promise(resolve=>setImmediate(resolve));
 assert.equal(saved?.kind,"maplayout");
 assert.deepEqual(saved.doc.housing_zones.karakuyu,living,"Living is saved in current maplayout JSON");
 get("map-living-select").click();
 assert.equal(get("map-tool").value,"select","Selecting is separate from drawing");
 get("map-selection").value="housing."+living[0].id;
 get("map-selection").onchange();
 get("map-delete").click();
 assert.equal(window.ToolkitMapSnapshot().maplayout.housing_zones.karakuyu.length,0,"Delete removes only chosen Living region");
 get("map-undo").click();
 assert.equal(window.ToolkitMapSnapshot().maplayout.housing_zones.karakuyu.length,1,"Undo restores region");
 console.log("LivingZoneEditorTest PASS");
})().catch(error=>{console.error(error);process.exitCode=1;});
