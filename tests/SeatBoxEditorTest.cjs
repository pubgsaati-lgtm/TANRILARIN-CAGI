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
 const {get,save}=await openRoom(savedRoom);
 const canvas=get("canvas");
 get("seat-box-draw").click();
 canvas.onpointerdown({clientX:530,clientY:390,pointerId:1});
 canvas.onpointermove({clientX:574,clientY:420,pointerId:1});
 canvas.onpointerup();
 let data=await save();
 let sofa=data.rooms["karakuyu.test_room"][0];
 assert.equal(sofa.seat_boxes.length,1);
 assert.deepEqual(schema.validate(data),[]);
 assert.deepEqual([sofa.seat_boxes[0].x,sofa.seat_boxes[0].y],[-8,5]);
 assert.equal(sofa.seatable,true,"manual box enables seating on any object");
 get("seat-box-draw").click();get("seat-box-move").click();
 canvas.onpointerdown({clientX:552,clientY:405,pointerId:1});
 canvas.onpointermove({clientX:572,clientY:409,pointerId:1});
 canvas.onpointerup();
 data=await save();
 assert.deepEqual([data.rooms["karakuyu.test_room"][0].seat_boxes[0].x,data.rooms["karakuyu.test_room"][0].seat_boxes[0].y],[12,9]);
 get("seat-box-move").click();get("seat-box-erase").click();
 canvas.onpointerdown({clientX:572,clientY:409,pointerId:1});
 data=await save();
 assert.equal(data.rooms["karakuyu.test_room"][0].seat_boxes.length,0,"empty explicit boxes suppress automatic placements");
 get("undo").click();
 data=await save();
 assert.equal(data.rooms["karakuyu.test_room"][0].seat_boxes.length,1,"undo restores erased box");
 const reopened=await openRoom(data);
 const restored=await reopened.save();
 assert.deepEqual(restored.rooms["karakuyu.test_room"][0].seat_boxes,data.rooms["karakuyu.test_room"][0].seat_boxes,"save/reopen retains authored seating");
 const automatic=await openRoom({schema_version:1,rooms:{"karakuyu.test_room":[{...furniture,behavior:"decor",seatable:true,layer:"floor",seat_count:1}]}});
 automatic.get("seat-box-erase").click();
 automatic.get("canvas").onpointerdown({clientX:560,clientY:400,pointerId:1});
 const removed=await automatic.save();
 assert.deepEqual(removed.rooms["karakuyu.test_room"][0].seat_boxes,[],"automatic marker can be erased without deleting rug");
 assert.equal(removed.rooms["karakuyu.test_room"].length,1);
 const direct=await openRoom(savedRoom);
 direct.get('canvas').onpointerdown({clientX:560,clientY:400,pointerId:1});
 direct.events.keydown({key:'Delete',target:{tagName:'BODY'},preventDefault(){}});
 let directData=await direct.save();
 assert.equal(directData.rooms['karakuyu.test_room'].length,1,'marker deletion preserves furniture');
 assert.deepEqual(directData.rooms['karakuyu.test_room'][0].seat_boxes,[]);
 direct.get('undo').click();directData=await direct.save();
 assert.equal(directData.rooms['karakuyu.test_room'][0].seat_boxes,undefined,'undo restores automatic seat');
 direct.get('canvas').onpointerdown({clientX:560,clientY:400,pointerId:1});
 direct.get('seat-facing').value='7';direct.get('seat-facing').onchange();
 directData=await direct.save();assert.equal(directData.rooms['karakuyu.test_room'][0].seat_facing,7);
 const resizing=await openRoom(savedRoom),surface=resizing.get('canvas');
 surface.onpointerdown({clientX:560,clientY:400,pointerId:1});surface.onpointerup();
 surface.onpointerdown({clientX:650,clientY:445,pointerId:1});
 surface.onpointermove({clientX:695,clientY:467.5,pointerId:1});surface.onpointerup();
 let changed=await resizing.save();
 assert.equal(changed.rooms['karakuyu.test_room'][0].width,225,'corner drag resizes instead of moving');
 resizing.get('undo').click();changed=await resizing.save();
 assert.equal(changed.rooms['karakuyu.test_room'][0].width,180,'whole drag is one undo step');
 const precise=await openRoom(savedRoom),pc=precise.get('canvas');
 pc.onpointerdown({clientX:595,clientY:400,pointerId:1,ctrlKey:true});
 pc.onpointermove({clientX:615,clientY:410,pointerId:1,ctrlKey:true});pc.onpointerup();
 let edited=(await precise.save()).rooms['karakuyu.test_room'][0];assert.equal(edited.x,562);assert.equal(edited.y,401);
 precise.events.keydown({ctrlKey:true,key:'ArrowRight',target:{tagName:'BODY'},preventDefault(){}});
 precise.get('quick-order').value='20';precise.get('quick-order').onchange();
 precise.get('toggle-light').checked=true;precise.get('toggle-light').onchange();
 pc.onpointerdown({clientX:573,clientY:381,pointerId:1});pc.onpointerup();
 edited=(await precise.save()).rooms['karakuyu.test_room'][0];assert.equal(edited.x,563);assert.equal(edited.z,20);
 assert.equal(edited.effect.kind,'light');assert.equal(edited.effect.x,10);assert.equal(edited.effect.y,-20);
 precise.get('undo').click();edited=(await precise.save()).rooms['karakuyu.test_room'][0];assert.equal(edited.effect.x,0,'light placement is undoable');
 console.log("SeatBoxEditorTest PASS: seats, resize, fine movement, draw order, light positioning and undo");
})().catch(e=>{console.error(e);process.exitCode=1});
