const assert=require('node:assert/strict'),fs=require('node:fs'),os=require('node:os'),path=require('node:path');
const persist=require('../tools/studio-persist.cjs');
const root=fs.mkdtempSync(path.join(os.tmpdir(),'cagi-action-'));
function write(file,value){const p=path.join(root,file);fs.mkdirSync(path.dirname(p),{recursive:true});fs.writeFileSync(p,typeof value==='string'?value:JSON.stringify(value));}
try{
 write('assets/cup.png','PNG');write('assets/characters/founder_mixamo/manifest.json',{clips:{walk:{frames:32}}});
 write('content/living/interiors.json',{schema_version:1,rooms:{room:[{id:'table'}]}});
 const doc={schema_version:1,actors:{founder:{bindings:{give:'walk'},variants:{chair_idle:[{clip:'walk',speed:1,duration:50,mode:'loop'}]},props:{give:{asset:'res://assets/cup.png',width:12,height:18,angle:0,front:true,anchors:{0:{0:[60,70]}}}}}},rooms:{room:{points:[{id:'p',object:'table',kind:'prepare',x:0,y:60,facing:3}]}}};
 let state=persist.get(root,'action_studio');
 const saved=persist.save(root,'action_studio',doc,state.sha,'actor:founder');
 assert.deepEqual(persist.get(root,'action_studio').document.rooms,{},'actor save excludes unsaved room');
 assert.throws(()=>persist.save(root,'action_studio',doc,state.sha,'room'),/sekme/);
 persist.save(root,'action_studio',doc,saved.sha,'room');state=persist.get(root,'action_studio');
 assert.equal(state.document.actors.founder.bindings.give,'walk');assert.equal(state.document.rooms.room.points.length,1);
 for(const change of [d=>d.actors.founder.bindings.give='missing',d=>d.actors.founder.variants.chair_idle[0].clip='missing',d=>d.actors.founder.props.give.asset='res://assets/missing.png',d=>d.actors.founder.props.give.anchors[0][32]=[0,0]]){
  const bad=structuredClone(doc);change(bad);assert.throws(()=>persist.save(root,'action_studio',bad,state.sha,'actor:founder'));assert.equal(persist.get(root,'action_studio').sha,state.sha);
 }
 const bad=structuredClone(doc);bad.rooms.room.points[0].object='deleted';assert.throws(()=>persist.save(root,'action_studio',bad,state.sha,'room'));
 assert.deepEqual(JSON.parse(fs.readFileSync(path.join(root,'content/living/interiors.json'))).rooms.room,[{id:'table'}]);
 console.log('ActionStudioSaveTest PASS: scoped merge, stale revision, missing assets/clips, frame limits, furniture preserved');
}finally{fs.rmSync(root,{recursive:true,force:true});}
