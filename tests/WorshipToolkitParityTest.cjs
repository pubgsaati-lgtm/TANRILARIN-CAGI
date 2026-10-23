'use strict';
const assert=require('node:assert/strict');
const fs=require('node:fs');
const path=require('node:path');
const schema=require('../toolkit/schema.js');
const source=JSON.parse(fs.readFileSync(path.join(__dirname,'../content/living/worship.json'),'utf8'));
assert.deepEqual(schema.defaults.worship,source,'reset uses current runtime defaults');
const legacy={schema_version:1,times:[360,750,930,1110,1260],names:['Sabah','Öğle','İkindi','Akşam','Yatsı'],season_offsets:[0,-30,0,30],duration:30,wage:2};
const before=JSON.stringify(legacy);
assert.deepEqual(schema.validate('worship',legacy),[],'legacy schedule remains supported');
assert.equal(JSON.stringify(legacy),before,'validation never migrates imported times or adds fields');
for(const [key,min,max] of [['duration',15,60],['ceremony_minutes',30,120],['travel_lead_minutes',30,180],['early_entry_minutes',1,60],['entry_interval_minutes',1,12],['door_timeout_minutes',5,45]]) {
  for(const bad of [min-1,max+1,1.5,null,'5',NaN,Infinity]) assert.ok(schema.validate('worship',{...source,[key]:bad}).length,key+' invalid '+String(bad));
  for(const good of [min,max]) assert.deepEqual(schema.validate('worship',{...source,[key]:good}),[],key+' inclusive bounds');
}
assert.ok(schema.validate('worship',{...source,travel_lead_minutes:30,early_entry_minutes:60}).length,'early entry cannot precede departure');
console.log('WorshipToolkitParityTest PASS: shipped defaults, legacy preservation and scheduler bounds');
