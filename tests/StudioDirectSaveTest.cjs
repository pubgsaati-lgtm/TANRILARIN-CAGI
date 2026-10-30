const assert=require("node:assert/strict");
const fs=require("node:fs"),os=require("node:os"),path=require("node:path");
const persist=require("../tools/studio-persist.cjs");
const root=fs.mkdtempSync(path.join(os.tmpdir(),"cagi-studio-save-"));
function add(relative){const p=path.join(root,relative);fs.mkdirSync(path.dirname(p),{recursive:true});fs.writeFileSync(p,"PNG");}
try{
 fs.mkdirSync(path.join(root,"content","living"),{recursive:true});
 add("assets/buildings/cami_dis_01.png");
 add("assets/objects/mihrap_01.png");
 const map={
  schema_version:1,regions:{karakuyu:[
   {id:"test_ev_1",kind:"building",service:"house",name:"İbadethane",price:5,
    asset:"res://assets/buildings/cami_dis_01.png",x:1100,y:700,width:174,height:165,angle:0,solid:true},
   {id:"kapi_1",kind:"door",building_id:"test_ev_1",x:1100,y:760,width:40,height:40,angle:0,solid:false}
  ],sile:[]}
 };
 const snapshot=persist.get(root,"maplayout");
 const first=persist.save(root,"maplayout",map,snapshot.sha);
 assert.equal(first.revision,1);
 assert.equal(persist.get(root,"maplayout").document.regions.karakuyu.length,2);
 assert.throws(()=>persist.save(root,"maplayout",{...map,regions:{karakuyu:[],sile:[]}},snapshot.sha),/sekme|silinemez/);
 const room={schema_version:1,rooms:{
  "karakuyu.toolkit_test_ev_1":[{
   id:"object_1",asset:"res://assets/objects/mihrap_01.png",x:640,y:270,width:170,height:190,
   angle:0,z:-5,flip_x:false,flip_y:false,solid:true,collision:{width:80,height:40},behavior:"decor"
  }]
 }};
 const interiorBaseline=persist.get(root,"interiors").sha;
 const saved=persist.save(root,"interiors",room,interiorBaseline,"karakuyu.toolkit_test_ev_1");
 assert.equal(saved.revision,2);
 assert.equal(persist.get(root,"interiors").document.rooms["karakuyu.toolkit_test_ev_1"].length,1);
 assert.equal(persist.get(root,"maplayout").document.regions.karakuyu.length,2,"interior save must preserve map");
 assert.throws(()=>persist.save(root,"interiors",room,interiorBaseline,"karakuyu.toolkit_test_ev_1"),/sekme/);
 const again=persist.save(root,"interiors",room,saved.sha,"karakuyu.toolkit_test_ev_1");
 assert.equal(again.revision,2,"idempotent save must not advance revision");
 assert.ok(fs.readdirSync(path.join(root,"content","living","studio-backups")).length>0);
 const bad=structuredClone(map);bad.regions.karakuyu[0].asset="res://assets/missing.png";
 assert.throws(()=>persist.save(root,"maplayout",bad,first.sha),/PNG bulunamadı/);
 assert.equal(persist.get(root,"maplayout").sha,first.sha,"bad PNG must not corrupt prior save");
 const lights=require("../toolkit/window-lights-model.js");
 let live=persist.get(root,"interiors");
 let draft=structuredClone(live.document);draft.rooms.other=[];draft.window_lights={other:[lights.defaults("other_light")]};
 persist.save(root,"interiors",draft,live.sha,"other");
 live=persist.get(root,"interiors");draft=structuredClone(live.document);
 draft.window_lights["karakuyu.toolkit_test_ev_1"]=[lights.defaults("mine")];
 draft.window_lights.other=[];
 persist.save(root,"interiors",draft,live.sha,"karakuyu.toolkit_test_ev_1");
 let result=persist.get(root,"interiors");
 assert.equal(result.document.window_lights.other.length,1,"selected room save preserves other room lights");
 assert.equal(result.document.rooms["karakuyu.toolkit_test_ev_1"].length,1,"light edits preserve furniture");
 draft=structuredClone(result.document);draft.window_lights["karakuyu.toolkit_test_ev_1"][0].length=-1;
 assert.throws(()=>persist.save(root,"interiors",draft,result.sha,"karakuyu.toolkit_test_ev_1"));
 assert.equal(persist.get(root,"interiors").sha,result.sha,"invalid light leaves saved room unchanged");
 console.log("StudioDirectSaveTest PASS: map, room, no overwrite, backup, asset checks");
}finally{fs.rmSync(root,{recursive:true,force:true});}
