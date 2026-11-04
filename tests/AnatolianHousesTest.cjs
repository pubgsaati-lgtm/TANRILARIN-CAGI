const assert=require('node:assert/strict');
const {presets}=require('../content/living/ready_buildings.json');
const {plans}=require('../content/living/floorplans.json');
const editor=require('../toolkit/building-presets.js');
for(let n=1;n<=5;n++){
 const id='anatolian_'+n,p=presets[id]; assert(p, id+' exists');
 assert(editor.ids.includes(id)); assert.equal(p.service,'house');
 const floors=plans[p.floorplan].floors; assert.equal(floors.length,n<3?1:2);
 assert(floors[0].rooms.length>=2);
 if(n>=3){assert(floors[0].stairs.some(s=>s.target===1));assert(floors[1].stairs.some(s=>s.target===0));assert(floors[1].rooms.some(r=>r.outdoor===true));assert(floors[1].doors.some(d=>d.id==='balcony_door'));}
}
console.log('PASS AnatolianHousesTest');
