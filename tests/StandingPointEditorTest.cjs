const assert=require("node:assert/strict"),fs=require("node:fs"),path=require("node:path"),vm=require("node:vm");
const root=path.resolve(__dirname,"..");
const model=require("../toolkit/studio-model.js");
const warp=require("../toolkit/interior-warp.js");
const schema=require("../toolkit/interior-schema.js");
const paint=require("../toolkit/collision-paint.js");
const clone=v=>JSON.parse(JSON.stringify(v));
const furniture={
 id:"couch",asset:"res://assets/test/couch.png",x:560,y:400,width:180,height:90,z:0,angle:0,layer:"object",
 flip_x:false,flip_y:false,solid:true,collision:{width:140,height:50},behavior:"seat"
};
const savedRoom={schema_version:1,rooms:{"karakuyu.test_room":[furniture]}};
async function openRoom(start){
 const el=new Map();let saved=null;
 const ctx=new Proxy({},{get:()=>()=>{},set:(obj,key,value)=>(obj[key]=value,true)});
 class Element{
  constructor(id){
   this.id=id;this.value=({room:"karakuyu.test_room",building:"house","grid-size":"16","seat-count":"1","seat-facing":"auto","collision-tool":"off"})[id]||"";
   this.checked=!!({"game-view":1,"show-seats":1,"grid":1}[id]);this.options=[];this.selectedOptions=[];this.style={};this.textContent="";this.children=[];
  }
  add(value){this.options.push(value);}
  append(...args){this.children.push(...args);}
  replaceChildren(){this.options=[];this.children=[];}
  getContext(){return ctx;}
  getBoundingClientRect(){return {left:0,top:0,width:1280,height:720};}
  setPointerCapture(){}
  click(){this.onclick?.();}
 }
 const get=id=>{if(!el.has(id))el.set(id,new Element(id));return el.get(id);};
 const document={getElementById:get,createElement:name=>new Element(name),createTextNode:t=>({textContent:t})};
 class Image{constructor(){this.complete=false;this.naturalWidth=0;this.naturalHeight=0;}set src(v){this.path=v;}}
 const Option=function(t,v){this.text=t;this.value=v;this.selected=false;};
 const events={}; const window={location:null,addEventListener(name,handler){events[name]=handler;}};
 const StudioSave={load:async kind=>kind==="interiors"?clone(start):{regions:{karakuyu:[]}},
  save:async(k,doc)=>{saved=clone(doc);return {path:"content/living/interiors.json"};}};
 const source=fs.readFileSync(path.join(root,"toolkit/interiors.js"),"utf8");
 vm.runInNewContext(source,{document,window,Image,Option,StudioModel:model,InteriorWarp:warp,
  InteriorSchema:schema,CollisionPaint:paint,StudioSave,ToolkitBridge:{validate:()=>[]},
  crypto:{randomUUID:()=>String(Date.now())},structuredClone:clone,
  fetch:async url=>({ok:true,json:async()=>url.includes("revision")?{revision:1}:[]}),console});
 for(let attempt=0;attempt<15&&get("objects").options.length===0;attempt++)
  await new Promise(resolve=>setImmediate(resolve));
 assert.equal(get("objects").options.length,1,"wait for existing room furniture before starting edit");
 return {get,events,save:async()=>{await get("save").onclick();return saved;}};
}
(async()=>{
 const {get,events,save}=await openRoom(savedRoom);
 get("add-standing").click();
 assert.equal(get("seat-facing").disabled,false);
 get("seat-facing").value="7";get("seat-facing").onchange();
 get("canvas").onpointerdown({clientX:640,clientY:480,pointerId:1});
 get("canvas").onpointermove({clientX:900,clientY:480,pointerId:1});get("canvas").onpointerup();
 let data=await save();
 const marker=data.rooms["karakuyu.test_room"][1];
 assert.equal(marker.behavior,"standing");assert.equal(marker.seat_facing,7);
 assert.ok(marker.x>800);assert.equal(marker.solid,false);
 assert.deepEqual(schema.validate(data),[]);
 events.keydown({key:"Delete",target:{tagName:"BODY"},preventDefault(){}});
 data=await save();assert.equal(data.rooms["karakuyu.test_room"].length,1);
 get("undo").click();data=await save();
 assert.equal(data.rooms["karakuyu.test_room"][1].seat_facing,7);
 assert.deepEqual(data.rooms["karakuyu.test_room"][0],savedRoom.rooms["karakuyu.test_room"][0]);
 console.log("StandingPointEditorTest PASS: add, facing, move, delete, undo, valid save; original furniture preserved");
})().catch(e=>{console.error(e);process.exitCode=1});
