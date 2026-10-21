const assert=require("node:assert/strict"),fs=require("node:fs"),path=require("node:path"),vm=require("node:vm");
const Warp=require("../toolkit/interior-warp.js"),Schema=require("../toolkit/interior-schema.js"),StudioModel=require("../toolkit/studio-model.js");
const room="karakuyu.toolkit_demo";
const prop=(id,asset,x,y,width=100,height=80)=>({id,asset,x,y,width,height,angle:0,z:0,flip_x:false,flip_y:false,solid:false,collision:{width:80,height:40},behavior:"decor"});
const originals=[...Array.from({length:6},(_,i)=>prop("rug"+i,"res://assets/packs/room-kit/rug.png",320+i*100,360)),{...prop("mihrab","res://assets/objects/house_0.png",640,125,180,190),layer:"wall"}];
const source={schema_version:1,rooms:{[room]:originals}};
const elements=new Map(),listeners={};let saved=null;
class Element{
 constructor(id){this.id=id;this.value=id==="room"?room:id==="building"?"mescit":id==="grid-size"?"16":"";this.checked=["game-view","grid","actor-preview"].includes(id);this.style={};this.options=[];this.selectedOptions=[];this.tagName="DIV";this.textContent="";}
 replaceChildren(...items){this.options=items;return this;}add(x){this.options.push(x);}append(){}
 getContext(){return new Proxy({},{get:(o,k)=>o[k]||(()=>{}),set:(o,k,v)=>(o[k]=v,true)});}
 getBoundingClientRect(){return {left:0,top:0,width:1280,height:720};}setPointerCapture(){}click(){this.onclick?.();}
}
const document={getElementById(id){if(!elements.has(id))elements.set(id,new Element(id));return elements.get(id);},createElement:id=>new Element(id),createTextNode:()=>({})};
class Image{constructor(){this.complete=true;this.naturalWidth=256;this.naturalHeight=256;this.src="";}}
const window={location:{search:"?room="+room},addEventListener:(key,cb)=>listeners[key]=cb,confirm:()=>true};
const StudioSave={load:async kind=>kind==="interiors"?structuredClone(source):{schema_version:1,regions:{karakuyu:[],sile:[]}},save:async(kind,data,name)=>{saved={kind,data:structuredClone(data),name};return {path:"content/living/interiors.json"};}};
const fakeFetch=async url=>({ok:true,json:async()=>url==="/asset-index"?[]:{revision:0}});
const Option=function(label,value){this.text=label;this.value=value;this.selected=false;};
const code=fs.readFileSync(path.join(__dirname,"../toolkit/interiors.js"),"utf8");
vm.runInNewContext(code,{document,window,Image,Option,InteriorWarp:Warp,StudioModel,InteriorSchema:Schema,StudioSave,ToolkitBridge:{validate:()=>[]},crypto:{randomUUID:()=>"id"},fetch:fakeFetch,structuredClone,console});
(async()=>{
 await new Promise(resolve=>setImmediate(resolve));
 const get=id=>document.getElementById(id),canvas=get("canvas");
 assert.equal(get("objects").options.length,7,"must load all original room objects");
 canvas.ondblclick({clientX:320,clientY:360,altKey:false});
 assert.equal(get("objects").options.filter(x=>x.selected).length,6,"double click must select six identical rugs");
 listeners.keydown({key:"Delete",ctrlKey:false,metaKey:false,target:{tagName:"DIV"},preventDefault:()=>{}});
 assert.equal(get("objects").options.length,1,"Delete must remove only six rugs");
 get("undo").click();
 assert.equal(get("objects").options.length,7,"Undo restores deleted rugs");
 canvas.onpointerdown({clientX:640,clientY:125,altKey:false,shiftKey:false,ctrlKey:false,pointerId:1});
 canvas.onpointerup();
 get("warp-mode").click();
 assert.match(get("warp-mode").textContent,/AÇIK/);
 canvas.onpointerdown({clientX:550,clientY:30,altKey:false,shiftKey:false,ctrlKey:false,pointerId:1});
 canvas.onpointermove({clientX:535,clientY:26});
 canvas.onpointerup();
 get("save").click();
 await new Promise(resolve=>setImmediate(resolve));
 assert.equal(saved?.name,room,"Save retains selected room");
 const output=saved.data.rooms[room],mihrab=output.find(e=>e.id==="mihrab");
 assert.equal(output.length,7,"all other decorations remain");
 assert.equal(mihrab.warp.length,9,"nine mesh points persisted");
 assert.deepEqual(Schema.validate(saved.data),[],"warped room document is valid");
 console.log("InteriorMultiSelectWarpTest PASS");
})().catch(error=>{console.error(error);process.exitCode=1;});
