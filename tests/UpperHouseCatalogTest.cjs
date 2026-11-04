const assert=require('node:assert/strict'),fs=require('node:fs');
const {plans}=require('../content/living/floorplans.json');
for(let n=1;n<=5;n++){
 const p=plans['anatolian_'+n]; assert.equal(p.floors.length,2,'every new house has an upper floor');
 const f=p.floors[1]; assert(f.presentation.night_backplate);
 for(const k of ['backplate','night_backplate'])assert(fs.existsSync(f.presentation[k].replace('res://','')));
 assert.equal(f.items.length,0);assert(f.stairs.some(s=>s.target===0&&s.baked));
 assert(f.rooms.some(r=>r.outdoor));assert(f.presentation.rain_regions.length>0);
 assert(plans['anatolian_'+n+'_v2'],'preserve previous saved geometry');
}
console.log('PASS UpperHouseCatalogTest');
