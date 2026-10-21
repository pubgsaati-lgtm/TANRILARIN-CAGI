const assert=require("node:assert/strict"),fs=require("node:fs"),path=require("node:path"),vm=require("node:vm");
const Schema=require("../toolkit/interior-schema.js"),Model=require("../toolkit/studio-model.js");
const item=(id,asset,layer)=>({id,asset,x:640,y:375,width:100,height:80,angle:0,z:0,flip_x:false,flip_y:false,solid:false,collision:{width:80,height:40},behavior:"decor",...(layer?{layer}:{})});
const room="karakuyu.toolkit_cami";
const entries=[item("rug","res://assets/objects/hali_yesil_01.png"),item("lamp","res://assets/objects/avize_01.png"),item("wall","res://assets/objects/duvar_mumluk_02.png"),item("seat","res://assets/objects/minber_01.png","object")];
const candidate={schema_version:1,rooms:{[room]:entries}};
assert.deepEqual(Schema.validate(candidate),[],"legacy rooms must load without layer field");
for(const newLayer of ["floor","wall","object","ceiling"]){
 const copy=structuredClone(candidate);copy.rooms[room][0].layer=newLayer;
 assert.deepEqual(Schema.validate(copy),[],"explicit "+newLayer+" accepted");
}
const invalid=structuredClone(candidate);invalid.rooms[room][0].layer="player_front";
assert.ok(Schema.validate(invalid).length,"invalid layer must be rejected");
const calls=[],elements=new Map;
class Element{
 constructor(id=""){this.id=id;this.value=id==="room"?room:id==="building"?"mescit":id==="grid-size"?"16":"";this.checked=["game-view","grid","actor-preview"].includes(id);this.style={};this.options=[];this.selectedOptions=[];this.tagName="DIV";}
 replaceChildren(...children){this.options=children;return this;}
 add(option){this.options.push(option);}
 append(){}
 getContext(){return new Proxy({drawImage:(...args)=>calls.push(args)}, {get:(target,key)=>target[key]??(()=>{}),set:(target,key,value)=>(target[key]=value,true)});}
 getBoundingClientRect(){return {left:0,top:0,width:1280,height:720};}
 setPointerCapture(){}
 click(){this.onclick?.();}
}
class FakeImage{
 constructor(){this.complete=true;this.naturalWidth=256;this.naturalHeight=256;this.src="";}
}
const doc={
 getElementById:id=>{if(!elements.has(id))elements.set(id,new Element(id));return elements.get(id);},
 createElement:name=>new Element(name),createTextNode:()=>({})
};
const win={location:{search:"?room="+encodeURIComponent(room)},addEventListener:()=>{},confirm:()=>true};
const fakeFetch=async url=>({ok:true,json:async()=>url==="/asset-index"?[]:{revision:0}});
let saved;
const StudioSave={load:async kind=>kind==="interiors"?candidate:{schema_version:1,regions:{karakuyu:[],sile:[]}},save:async(kind,value,activeRoom)=>{saved={kind,value,activeRoom};return {path:"content/living/interiors.json"};}};
const Option=function(label,value){this.text=label;this.value=value};
const source=fs.readFileSync(path.join(__dirname,"../toolkit/interiors.js"),"utf8");
const context={document:doc,window:win,Image:FakeImage,Option,StudioModel:Model,InteriorSchema:Schema,InteriorWarp:require("../toolkit/interior-warp.js"),StudioSave,ToolkitBridge:{validate:()=>[]},crypto:{randomUUID:()=>"123"},fetch:fakeFetch,structuredClone,console};
vm.runInNewContext(source,context);
(async()=>{
 await new Promise(r=>setImmediate(r)); 
 const files=calls.filter(a=>a[0]&&a[0].src).map(a=>a[0].src);
 const index=part=>files.findIndex(s=>s.includes(part));
 assert.ok(index("lodge-demo/room.png")>=0,"editor must render real Godot room backplate");
 assert.ok(index("hali_yesil")>=0&&index("adult.png")>=0&&index("avize_01")>=0,"preview must render rug/actor/chandelier");
 assert.ok(index("hali_yesil")<index("adult.png"),"rug must stay behind actor");
 assert.ok(index("adult.png")<index("avize_01"),"ceiling fixture must stay in front of actor");
 const canvas=doc.getElementById("canvas");
 canvas.onpointerdown({altKey:true,clientX:630,clientY:350});
 doc.getElementById("fix-layers").click();
 doc.getElementById("save").click();
 await new Promise(r=>setImmediate(r));
 assert.equal(saved?.activeRoom,room,"Save must preserve selected room ID");
 const out=saved.value.rooms[room];
 assert.equal(out.find(e=>e.id==="rug").layer,"floor");
 assert.equal(out.find(e=>e.id==="lamp").layer,"ceiling");
 assert.equal(out.find(e=>e.id==="wall").layer,"wall");
 assert.equal(out.find(e=>e.id==="seat").layer,"object");
 console.log("InteriorLiveLayerPreviewTest PASS");
})().catch(error=>{console.error(error);process.exitCode=1;});
