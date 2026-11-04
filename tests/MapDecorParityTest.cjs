const assert=require('node:assert/strict'),fs=require('node:fs');
const model=require('../toolkit/map-model.js');
const catalog=JSON.parse(fs.readFileSync('content/living/world-decor.json','utf8'));
for(const region of ['karakuyu','sile']){
 const entries=catalog.regions[region];assert(entries.some(x=>x.type==='tree'));assert(entries.some(x=>x.type==='plant'));
 assert.equal(new Set(entries.map(x=>x.key)).size,entries.length);
}
assert.equal(catalog.regions.karakuyu.filter(x=>x.key.startsWith('decor.bench.')).length,10);
assert.equal(catalog.regions.karakuyu.filter(x=>x.type==='table').length,3);
const doc={schema_version:1,regions:{karakuyu:[],sile:[]},visual_overrides:{karakuyu:{'decor.tree.0':{x:120,y:340,hidden:true},'decor.bench.9':{x:400,y:500}}}};
assert.deepEqual(model.validate(doc),[]);
doc.visual_overrides.karakuyu['decor.tree.0'].x=-1;assert(model.validate(doc).length);
console.log('MapDecorParityTest PASS');
