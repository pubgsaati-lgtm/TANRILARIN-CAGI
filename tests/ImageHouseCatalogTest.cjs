const assert=require('node:assert/strict');
const fs=require('node:fs');
const {plans}=require('../content/living/floorplans.json');
const {presets}=require('../content/living/ready_buildings.json');
const paths=new Set();
for(let n=1;n<=5;n++){
 const id='anatolian_'+n,f=plans[id].floors[0];
 assert(f.presentation.baked_shell);assert.equal(f.doors.length,0);
 assert.equal(f.presentation.window_panes.length,2);
 assert(fs.existsSync(f.presentation.backplate.replace('res://','')));
 paths.add(f.presentation.backplate);
 assert.deepEqual(presets[id].items,f.items);
 assert(plans[id+'_legacy'],'old save geometry retained');
 assert.equal(plans[id].floors.length,plans[id+'_legacy'].floors.length);
}
assert.equal(paths.size,5);
const layouts=new Set();
for(let n=2;n<=5;n++){const f=plans['anatolian_'+n].floors[0]; assert.equal(f.items.length,0);layouts.add(JSON.stringify(f.walls));assert(f.entry.length===2);}
assert.equal(layouts.size,4,'four structurally distinct empty homes');
console.log('PASS ImageHouseCatalogTest');
