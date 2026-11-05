const assert=require("node:assert/strict"),fs=require("node:fs"),vm=require("node:vm");
const model=require("../toolkit/studio-model.js"),schema=require("../toolkit/interior-schema.js"),bridge=require("../toolkit/bridge.js");
const elements=new Map();
class Element{
  constructor(tag="DIV"){this.tagName=tag;this.children=[];this.options=[];this.value="";this.checked=false;this.style={};this.disabled=false;}
  set id(value){this._id=value;elements.set(value,this);}
  get id(){return this._id;}
  append(...nodes){this.children.push(...nodes);}
  add(option){this.options.push(option);if(this.options.length===1)this.value=option.value;}
  replaceChildren(){this.children=[];this.options=[];}
  get selectedOptions(){return this.options.filter(option=>option.selected);}
  getContext(){return new Proxy({},{get:()=>()=>{}});}
  getBoundingClientRect(){return {left:0,top:0,width:1280,height:720};}
  setPointerCapture(){}
  insertBefore(node){this.children.unshift(node);}
  addEventListener(){}
  click(){this.onclick?.();}
}
const html=fs.readFileSync(require.resolve("../toolkit/interiors.html"),"utf8");
for(const match of html.matchAll(/id="([^"]+)"/g)){const element=new Element();element.id=match[1];}
elements.get("assets").parentElement=new Element();
elements.get("room").value="karakuyu.founder_home";
elements.get("grid").checked=true;elements.get("grid-size").value="16";elements.get("building").value="house";elements.get("revision").value="0";
const events={};let confirmation=true,exported,serial=0;
const environment={
 document:{getElementById:id=>elements.get(id),createElement:tag=>new Element(tag.toUpperCase()),createTextNode:text=>text},
 window:{addEventListener:(name,handler)=>events[name]=handler,confirm:()=>confirmation,alert:()=>{}},
 Option:class{constructor(text,value){this.text=text;this.value=value;this.selected=false;}},
 Image:class{constructor(){this.complete=true;this.naturalWidth=64;}},
 StudioModel:model,InteriorSchema:schema,ToolkitBridge:bridge,Blob,structuredClone,
 InteriorWarp:require('../toolkit/interior-warp.js'),CollisionPaint:require('../toolkit/collision-paint.js'),
 StudioSave:{load:async kind=>kind==='interiors'?{schema_version:1,rooms:{}}:{schema_version:1,regions:{karakuyu:[],sile:[]}}},
 URL:{createObjectURL:blob=>{exported=blob;return "blob:test";},revokeObjectURL(){}},
 crypto:{randomUUID:()=>String(++serial)},
 fetch:async url=>({ok:true,json:async()=>url==="/asset-index"?[{name:"kitaplik.png",path:"res://assets/kitaplik.png",url:"/assets/kitaplik.png"}]:url.includes("revision")?{revision:0}:{schema_version:1,rooms:{}}})
};
vm.runInNewContext(fs.readFileSync(require.resolve("../toolkit/interiors.js"),"utf8"),environment);
const press=key=>events.keydown({ctrlKey:true,key,target:{tagName:"BODY"},preventDefault(){}});
const data=async()=>{elements.get("export").click();return JSON.parse(await exported.text());};
(async()=>{
 await new Promise(resolve=>setImmediate(resolve));
 elements.get("assets").children[0].click();
 elements.get("behavior").value="bookshelf";elements.get("behavior").onchange();
 press("d");
 let items=(await data()).documents.interiors.rooms["karakuyu.founder_home"];
 assert.equal(items.length,2);assert.notEqual(items[0].id,items[1].id);
 press("z");assert.equal((await data()).documents.interiors.rooms["karakuyu.founder_home"].length,1);
 press("y");assert.equal((await data()).documents.interiors.rooms["karakuyu.founder_home"].length,2);
 elements.get("preview-template").click();
 assert.equal((await data()).documents.interiors.rooms["karakuyu.founder_home"].length,2);
 confirmation=false;elements.get("apply-template").click();
 assert.equal((await data()).documents.interiors.rooms["karakuyu.founder_home"].length,2);
 confirmation=true;elements.get("apply-template").click();
 assert.equal((await data()).documents.interiors.rooms["karakuyu.founder_home"].length,5);
 press("z");assert.equal((await data()).documents.interiors.rooms["karakuyu.founder_home"].length,2);
 const routeCheck=model.routes;model.routes=()=>({entryBlocked:false,blocked:[]});
 let launched=0;
 environment.StudioSave.save=async()=>{throw Error('save conflict');};
 environment.StudioSave.play=async()=>{launched++;return {message:'opened'};};
 await elements.get('play-game').onclick();assert.equal(launched,0,'failed save cannot start the game');
 environment.StudioSave.save=async()=>({path:'interiors.json'});
 await elements.get('play-game').onclick();assert.equal(launched,1,'launch follows successful save');
 assert.equal(elements.get('play-game').disabled,false);
 model.routes=routeCheck;
 console.log("StudioUiTest PASS: editor handlers and save-before-play success/failure");
})().catch(error=>{console.error(error);process.exitCode=1;});
