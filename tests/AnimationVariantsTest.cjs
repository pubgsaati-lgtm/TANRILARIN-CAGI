const assert=require('node:assert/strict');
const m=require('../toolkit/action-studio-model.js');
const d={schema_version:1,actors:{founder:{bindings:{},props:{},variants:{chair_idle:[{clip:'chair_idle',speed:1,duration:50,mode:'loop'}]}}},rooms:{}};
assert.deepEqual(m.validate(d),[]);
const bad=structuredClone(d);bad.actors.founder.variants.chair_idle[0].speed=-1;
assert(m.validate(bad).length,'negative animation speed must be rejected');
const bad2=structuredClone(d);bad2.actors.founder.variants.chair_idle[0].duration=Infinity;
assert(m.validate(bad2).length,'infinite duration rejected');
console.log('PASS AnimationVariantsTest');
