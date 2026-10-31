const assert=require('node:assert/strict');
const m=require('../toolkit/action-studio-model.js');
const doc={schema_version:1,actors:{founder:{bindings:{walk:'walk'},props:{walk:{asset:'res://assets/cup.png',width:12,height:18,angle:0,front:true,anchors:{0:{0:[60,70],10:[80,70]}}}}}},rooms:{room:{points:[{id:'cup',object:'table',kind:'pickup',x:30,y:40,facing:3}]}}};
assert.deepEqual(m.validate(doc),[]);
assert.deepEqual(m.anchor(doc.actors.founder.props.walk,0,5),[70,70]);
assert.equal(m.anchor(doc.actors.founder.props.walk,1,5),null);
assert.deepEqual(m.world({x:100,y:100,angle:90},doc.rooms.room.points[0]).map(Math.round),[60,130]);
for(const mutate of [d=>d.actors.founder.props.walk.asset='res://../secret.png',d=>d.rooms.room.points.push(d.rooms.room.points[0]),d=>d.rooms.room.points[0].facing=9]){const bad=structuredClone(doc);mutate(bad);assert(m.validate(bad).length);}
assert(m.warnings(doc.rooms.room.points,[],[]).some(x=>x.includes('nesne')));
assert(m.warnings(doc.rooms.room.points,[{id:'table',x:500,y:400,angle:0}],[]).some(x=>x.includes('ulaşılamıyor')));
console.log('ActionStudioTest PASS');
