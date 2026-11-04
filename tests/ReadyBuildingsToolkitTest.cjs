const assert=require('node:assert/strict');
const ready=require('../toolkit/building-presets.js'),map=require('../toolkit/map-model.js');
const catalog={presets:{tailor:{name:'Terzi',asset:'res://assets/visual/buildings/merchant.png',service:'shop',shop_kind:'tailor',staff_capacity:3}}};
const doc={schema_version:1,regions:{karakuyu:[],sile:[]}};
const occupied=[{kind:'home',x:240,y:280,width:180,height:180}];
for(let n=0;n<12;n++){
 const pair=ready.create(doc,'karakuyu','tailor',catalog,{ownerId:4,occupied});
 assert.equal(pair.building.ready_preset,'tailor');assert.equal(pair.building.staff_capacity,3);assert.equal(pair.building.owner_id,4);
 assert.equal(pair.door.building_id,pair.building.id);
 assert(!ready.blocked(pair.building,occupied.concat(doc.regions.karakuyu),'legacy'));
 doc.regions.karakuyu.push(pair.building,pair.door);
}
assert.equal(new Set(doc.regions.karakuyu.map(v=>v.id)).size,24);
assert.deepEqual(map.validate(doc),[]);
for(const invalid of ['unknown','__proto__']){const bad=structuredClone(doc);bad.regions.karakuyu[0].ready_preset=invalid;assert(map.validate(bad).length);}
for(const invalid of [-1,13,1.5]){const bad=structuredClone(doc);bad.regions.karakuyu[0].staff_capacity=invalid;assert(map.validate(bad).length);}
assert.throws(()=>ready.create(doc,'karakuyu','tailor',catalog,{ownerId:32}),/sahib/);
assert.throws(()=>ready.create(doc,'karakuyu','tailor',catalog,{ownerId:1,occupied:[{kind:'road',x:1248,y:832,width:2496,height:1664}]}),/Boş/);
console.log('READY_BUILDINGS_TOOLKIT_PASS: unique IDs, clear placements, linked shop doors, owner and capacity validation');

// Integration against the shipped catalog and the existing village geometry.
const fs=require('node:fs');
const shipped=JSON.parse(fs.readFileSync(require.resolve('../content/living/ready_buildings.json'),'utf8'));
const world=JSON.parse(fs.readFileSync(require.resolve('../content/living/world.json'),'utf8'));
const native=JSON.parse(fs.readFileSync(require.resolve('../content/living/native-world-buildings.json'),'utf8')).native_world_houses;
const actual={schema_version:1,regions:{karakuyu:[],sile:[]}};
const villageItems=[...world.regions.karakuyu.homes.map(h=>({...h,kind:'home',width:144,height:160})),...native.map(h=>({...h,kind:'native',width:144,height:160}))];
for(const id of ready.ids){const pair=ready.create(actual,'karakuyu',id,shipped,{ownerId:ready.owners("karakuyu",world.regions.karakuyu.npcs)[0].id,occupied:villageItems});actual.regions.karakuyu.push(pair.building,pair.door);}
assert.deepEqual(map.validate(actual),[]);
assert.equal(actual.regions.karakuyu.find(v=>v.ready_preset==='tailor').staff_capacity,3);
assert.equal(actual.regions.karakuyu.find(v=>v.ready_preset==='carpenter').staff_capacity,3);
assert.equal(actual.regions.karakuyu.find(v=>v.ready_preset==='herbalist').staff_capacity,2);
console.log('READY_BUILDINGS_CATALOG_PASS: all shipped presets placed alongside actual village');

// Exercise the actual UI button, ownership selection, capacity edit and undo.
const vm=require('node:vm'),elements=new Map(),events={};let saved={}, persisted=null;
class Element{constructor(){this.value='';this.checked=false;this.style={};this.options=[];this.tagName='DIV';}replaceChildren(...items){this.options=items;this.value=items[0]?.value||'';}add(item){this.options.push(item);if(this.options.length===1)this.value=item.value;}getContext(){return new Proxy({},{get:()=>()=>{}});}click(){this.onclick?.();}}
for(const match of fs.readFileSync(require.resolve('../toolkit/bridge.html'),'utf8').matchAll(/id="([^"]+)"/g))elements.set(match[1],new Element());
const get=id=>elements.get(id);get('map-region').value='karakuyu';get('map-tool').value='select';get('map-grid').value='16';
const schema=require('../toolkit/schema.js');
const env={document:{getElementById:get},window:{addEventListener:(event,fn)=>events[event]=fn},Image:class{constructor(){this.complete=true;this.naturalWidth=100;}},Option:class{constructor(text,value){this.text=text;this.value=value;}},StudioModel:require('../toolkit/studio-model.js'),LivingSchema:schema,MapModel:map,BuildingPresets:ready,ToolkitEditor:{setDocuments:data=>saved=structuredClone(data),getDocuments:()=>saved},StudioSave:{save:async(name,data)=>{assert.equal(name,'maplayout');assert.deepEqual(map.validate(data),[]);persisted=structuredClone(data);return {path:'content/living/map-layout.json'};},load:async()=>({schema_version:1,regions:{karakuyu:[],sile:[]}})},fetch:async url=>({ok:true,json:async()=>url.includes('ready_buildings')?shipped:url.includes('native-world')?{native_world_houses:native}:url.endsWith('/world.json')?world:url.endsWith('/zones.json')?schema.defaults.zones:url.includes('asset-index')?[]:{}}),structuredClone,Date};
vm.runInNewContext(fs.readFileSync(require.resolve('../toolkit/map-ui.js'),'utf8'),env);
(async()=>{await new Promise(resolve=>setImmediate(resolve));assert.equal(get('map-ready-add').disabled,false);assert.equal(get('map-ready-owner').options.length,1,'house preset does not require an NPC shop owner');
 assert.deepEqual(Array.from(get('map-ready-preset').options,item=>item.value),ready.ids,'all furnished choices appear in the real select');
 get('map-ready-preset').value='tailor';get('map-ready-owner').value='4';get('map-ready-add').click();
 let building=saved.maplayout.regions.karakuyu.find(v=>v.kind==='building');assert(building,get('map-status').textContent);assert.equal(building.owner_id,4);assert.equal(building.ready_preset,'tailor');assert.equal(saved.maplayout.regions.karakuyu.length,2);
 get('map-staff-capacity').value='5';get('map-staff-capacity').onchange();assert.equal(saved.maplayout.regions.karakuyu[0].staff_capacity,5);
 get('map-undo').click();assert.equal(saved.maplayout.regions.karakuyu[0].staff_capacity,3);
 const uiIds=ready.ids.filter(id=>!id.startsWith('anatolian_'));
 for(const id of uiIds.filter(id=>id!=='tailor')){get('map-ready-preset').value=id;get('map-ready-add').click();assert(saved.maplayout.regions.karakuyu.some(item=>item.ready_preset===id),get('map-status').textContent);}
 assert.equal(saved.maplayout.regions.karakuyu.length,uiIds.length*2);assert.deepEqual(map.validate(saved.maplayout),[]);assert.deepEqual(saved.world,world);
 await get('map-save').onclick();assert(persisted,get('map-status').textContent);assert.deepEqual(persisted,saved.maplayout);assert.equal(new Set(persisted.regions.karakuyu.map(i=>i.id)).size,uiIds.length*2);
 console.log('READY_BUILDINGS_UI_PASS: actual add button, existing NPC selection, staff edit, undo, source world preserved');
})().catch(error=>{console.error(error);process.exitCode=1;});
