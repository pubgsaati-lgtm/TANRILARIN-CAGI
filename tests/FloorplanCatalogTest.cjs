const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const root = path.resolve(__dirname, '..');
const {plans, schema_version} = require('../content/living/floorplans.json');
const {presets} = require('../content/living/ready_buildings.json');
const keys = ['rich_1','rich_2','rich_3','rich_4','rich_5','normal_1','normal_2','normal_3','dergah_2floor'];
assert.equal(schema_version, 1);
assert.deepEqual(Object.keys(plans), keys);
const overlaps = (a,b) => a[0]<b[0]+b[2]&&a[0]+a[2]>b[0]&&a[1]<b[1]+b[3]&&a[1]+a[3]>b[1];
const inside = (r) => r.every(Number.isFinite)&&r[2]>0&&r[3]>0&&r[0]>=180&&r[1]>=190&&r[0]+r[2]<=1100&&r[1]+r[3]<=600;
const layouts = new Set();
const allItemIds = new Set();
for(const key of keys){
 const plan=plans[key];
 assert.equal(presets[key].floorplan,key);
 assert.deepEqual(presets[key].items,plan.floors[0].items,`${key}: ready furnishing matches ground floor`);
 layouts.add(JSON.stringify(plan.floors.map(f=>f.rooms.map(r=>r.rect))));
 for(const [fi,floor] of plan.floors.entries()){
  assert(floor.rooms.length>=2);
  assert.equal(floor.rooms.reduce((sum,r)=>sum+r.rect[2]*r.rect[3],0),920*410,`${key}: fully tiled`);
  for(const [i,r] of floor.rooms.entries()){
   assert(inside(r.rect),`${key}: ${r.id} inside ROOM`);
   assert(['wood','parquet','planks','stone','limestone'].includes(r.floor));
   assert(['wall','plaster','stonewall'].includes(r.wall));
   for(const other of floor.rooms.slice(i+1))assert(!overlaps(r.rect,other.rect),`${key}: rooms cannot overlap`);
  }
  for(const door of floor.doors){
   assert(inside(door.rect));
   assert(Math.max(...door.rect.slice(2))>=80,`${key}: doorway admits an actor`);
   assert(floor.walls.every(w=>!overlaps(w,door.rect)),`${key}: real opening in partition`);
  }
  assert.equal(new Set(floor.doors.map(d=>d.id)).size,floor.doors.length);
  assert(floor.walls.every(w=>!overlaps(w,[628,553,24,24])),`${key}: south entrance is clear`);
  // Shared door rectangles touch both adjacent rooms; every room must be reachable.
  const seen=new Set([floor.rooms.findIndex(r=>r.rect[0]<=640&&r.rect[0]+r.rect[2]>=640&&r.rect[1]+r.rect[3]===600)]);
  assert(!seen.has(-1),`${key}: south entrance has a room`);
  for(let pass=0;pass<floor.rooms.length;pass++)for(const door of floor.doors){
   const touched=floor.rooms.flatMap((r,i)=>overlaps(r.rect,door.rect)?[i]:[]);
   if(touched.some(i=>seen.has(i)))touched.forEach(i=>seen.add(i));
  }
  assert.equal(seen.size,floor.rooms.length,`${key}: all rooms reachable through authored openings`);
  for(const stair of floor.stairs){assert(inside(stair.rect));assert(plan.floors[stair.target]);assert.notEqual(stair.target,fi);}
  assert(floor.items.length>=6,`${key}: floor is furnished`);
  for(const item of floor.items){
   assert(!allItemIds.has(item.id),`unique furniture id: ${item.id}`);allItemIds.add(item.id);
   assert(inside([item.x-item.width/2,item.y-item.height/2,item.width,item.height]),`${item.id}: sprite inside ROOM`);
   assert(['decor','bed','bookshelf','seat','fireplace'].includes(item.behavior));
   assert(item.asset.endsWith('.png'));
   const bytes=fs.readFileSync(path.join(root,item.asset.slice(6)));
   assert.equal(bytes.subarray(1,4).toString(),'PNG',`${item.id}: real PNG asset`);
   assert(bytes.readUInt32BE(16)>=32&&bytes.readUInt32BE(20)>=32,`${item.id}: textured furniture`);
  }
 }
}
assert.equal(layouts.size,9,'nine structurally different floorplans');
const ref=plans.rich_1.floors[0];
for(const [id,left,top] of [['kitchen',true,true],['store',false,true],['bedroom',true,false],['study',false,false]]){
 const r=ref.rooms.find(r=>r.id===id).rect;assert.equal(r[0]<470,left);assert.equal(r[1]<390,top);
}
assert(ref.items.some(i=>i.behavior==='fireplace'&&i.x===640&&i.y<300));
assert.equal(plans.dergah_2floor.floors.length,2);
for(const behavior of ['bed','bookshelf'])assert(plans.dergah_2floor.floors[1].items.some(i=>i.behavior===behavior));
assert(plans.dergah_2floor.floors[1].items.some(i=>i.asset.endsWith('/table.png')));
assert(plans.dergah_2floor.floors[0].items.some(i=>i.asset.endsWith('/prayer_mat.png')));
console.log(`FLOORPLAN_CATALOG_PASS: nine distinct connected plans; ${allItemIds.size} textured furnishings; reference layout; furnished upstairs`);
