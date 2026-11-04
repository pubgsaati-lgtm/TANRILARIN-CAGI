const assert=require('node:assert/strict'),fs=require('node:fs'),os=require('node:os'),path=require('node:path');
const persist=require('../tools/studio-persist.cjs');
const root=fs.mkdtempSync(path.join(os.tmpdir(),'floor-mix-'));
try{
 fs.mkdirSync(path.join(root,'assets'));
 fs.mkdirSync(path.join(root,'content/living'),{recursive:true});
 const original={schema_version:1,rooms:{house:[], 'house.floor_1':[]},room_plans:{house:{plan:'anatolian_1',floor:0},'house.floor_1':{plan:'anatolian_3',floor:1}}};
 fs.writeFileSync(path.join(root,'content/living/interiors.json'),JSON.stringify(original));
 const before=persist.get(root,'interiors'),draft=structuredClone(original);
 draft.room_plans['house.floor_1']={plan:'anatolian_5',floor:1};draft.room_plans.house={plan:'anatolian_2',floor:0};
 persist.save(root,'interiors',draft,before.sha,'house.floor_1');
 const saved=persist.get(root,'interiors');
 assert.deepEqual(saved.document.room_plans.house,original.room_plans.house);
 assert.equal(saved.document.room_plans['house.floor_1'].plan,'anatolian_5');
 assert.deepEqual(saved.document.rooms,original.rooms);
 draft.room_plans['house.floor_1'].plan='missing';
 assert.throws(()=>persist.save(root,'interiors',draft,saved.sha,'house.floor_1'));
 assert.equal(persist.get(root,'interiors').sha,saved.sha);
 console.log('FloorPlanSelectionTest PASS: independent floors, preserved furnishings, invalid selection rejected');
}finally{fs.rmSync(root,{recursive:true,force:true});}
