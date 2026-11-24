(function(root){
'use strict';
const paint=typeof module!=="undefined"?require("./collision-paint.js"):root.CollisionPaint;
const shopKinds=['greengrocer','bakery','grocer','fisher','woodcutter','miner','tailor','smith','butcher','farmer','rancher','carpenter','herbalist'];
const id=v=>typeof v==='string'&&/^[a-zA-Z0-9_.-]{1,120}$/.test(v)&&!['__proto__','constructor','prototype'].includes(v);
const num=(v,a,b)=>Number.isFinite(v)&&v>=a&&v<=b;
const asset=v=>typeof v==='string'&&/^res:\/\/assets\/[^\\:\u0000-\u001f]+\.png$/i.test(v)&&!v.includes('..');
// Optional house placements live in maplayout, never overwrite world.json or save slots.
function validatePositions(doc,kind){
 const errors=[];
 if(doc===undefined)return errors;
 if(!doc||typeof doc!=="object"||Array.isArray(doc))return [kind+": invalid placement map"];
 for(const [region,records] of Object.entries(doc)){
  if(!["karakuyu","sile"].includes(region)||!records||typeof records!=="object"||Array.isArray(records)){errors.push(kind+": unknown region");continue;}
  if(Object.keys(records).length>32){errors.push(kind+": too many houses");continue;}
  for(const [id,point] of Object.entries(records)){
   const known=kind==="native_positions"?/^(?:legacy_[0-7]|founder)$/.test(id):/^(?:[0-9]|[12][0-9]|3[01])$/.test(id);
   if(!known||!Array.isArray(point)||point.length!==2||!num(point[0],100,2300)||!num(point[1],200,1460)){
    errors.push(kind+": invalid house location "+id);continue;
   }
   // World terrain paints these original corridors; relocated homes may not overlap them.
   const x=point[0],y=point[1];
   if((x>=325&&x<=2275&&y>=755&&y<=870)||(x>=1160&&x<=1330&&y>=125&&y<=1575))
    errors.push(kind+": house on protected road "+id);
  }
 }
 return errors;
}
// Visual overrides never remove a native building, collision, NPC, deed or room.
const visualKey=key=>/^(?:native\.legacy_[0-7]|home\.(?:[0-9]|[12][0-9]|3[01])|decor\.(?:well|watermill|stage|market\.[0-2]|lantern\.[0-4]|bench\.[0-9]|(?:tree|plant|table|shrub)\.(?:0|[1-9][0-9]{0,2})))$/.test(key);
const safeHide=key=>/^decor\.(?:stage|lantern\.[0-4]|bench\.[0-9]|(?:tree|plant|table|shrub)\.(?:0|[1-9][0-9]{0,2})|market\.[0-2])$/.test(key);
const movableDecor=key=>/^decor\.(?:stage|bench\.[0-9]|(?:tree|plant|table|shrub)\.(?:0|[1-9][0-9]{0,2}))$/.test(key);
function validateVisualOverrides(data){
 const errors=[];
 if(data.visual_overrides===undefined)return errors;
 if(!data.visual_overrides||typeof data.visual_overrides!=='object'||Array.isArray(data.visual_overrides))return ['Görsel değiştirme kaydı geçersiz.'];
 for(const [region,records] of Object.entries(data.visual_overrides)){
  if(!['karakuyu','sile'].includes(region)||!records||typeof records!=='object'||Array.isArray(records)||Object.keys(records).length>512){errors.push('Görsel kayıt bölgesi geçersiz.');continue;}
  for(const [key,value] of Object.entries(records)){
   if(!visualKey(key)||!value||typeof value!=='object'||Array.isArray(value)||Object.keys(value).some(k=>!['asset','hidden','x','y'].includes(k))){errors.push('Görsel kayıt kimliği geçersiz: '+key);continue;}
   if(value.asset!==undefined&&!asset(value.asset))errors.push('Yeni PNG yolu geçersiz: '+key);
   if(value.hidden!==undefined&&(typeof value.hidden!=='boolean'||!safeHide(key)))errors.push('Bu oyun nesnesi gizlenemez: '+key);
   if(('x' in value||'y' in value)&&(!movableDecor(key)||!Number.isFinite(value.x)||!Number.isFinite(value.y)||value.x<0||value.x>2496||value.y<0||value.y>1664))errors.push('Dekor konumu geçersiz: '+key);
   if(value.asset===undefined&&value.hidden!==true&&value.x===undefined)errors.push('Boş görsel kaydı: '+key);
  }
 }
 return errors;
}
function validate(data){
 if(!data||data.schema_version!==1||!data.regions||Object.keys(data.regions).some(k=>!['karakuyu','sile'].includes(k)))return ['Harita şeması geçersiz.'];
 const errors=[...paint.validate(data.collision_paths,2496,1664,name=>['karakuyu','sile'].includes(name)),...validatePositions(data.native_positions,'native_positions'),...validatePositions(data.home_positions,'home_positions'),...validateVisualOverrides(data)];
 if(data.road_mode!==undefined){
   if(!data.road_mode||typeof data.road_mode!=='object'||Array.isArray(data.road_mode))errors.push('Yol modu nesne olmalı.');
   else for(const [region,mode] of Object.entries(data.road_mode))if(!['karakuyu','sile'].includes(region)||!['legacy','custom'].includes(mode))errors.push('Yol modu geçersiz.');
 }
 if(data.housing_zones!==undefined){
  if(!data.housing_zones||typeof data.housing_zones!=="object"||Array.isArray(data.housing_zones)||Object.keys(data.housing_zones).some(r=>!["karakuyu","sile"].includes(r)))errors.push("Living bölgeleri geçersiz.");
  else for(const [r,zones]of Object.entries(data.housing_zones)){
   if(!Array.isArray(zones)||zones.length>24){errors.push(r+": en fazla 24 Living bölgesi.");continue;}
   const ids=new Set();
   for(const z of zones){
    if(!z||z.purpose!==undefined&&!['housing','social'].includes(z.purpose)||!id(z.id)||ids.has(z.id)||!num(z.x,0,2400)||!num(z.y,0,1560)||!num(z.width,96,1000)||!num(z.height,96,1000)||z.x+z.width>2496||z.y+z.height>1664)errors.push(r+": Living bölgesi geçersiz.");
    else ids.add(z.id);
   }
  }
 }
 for(const region of ['karakuyu','sile']){const items=data.regions[region];if(!Array.isArray(items)||items.length>500){errors.push('En fazla 500 nesne.');continue;}const seen=new Set();
 for(const item of items){if(!item||!id(item.id)||seen.has(item.id)){errors.push('Benzersiz nesne kimliği gerekli.');continue;}seen.add(item.id);
 if(!['building','prop','vegetation','road','spawn','door'].includes(item.kind)||!num(item.x,32,2464)||!num(item.y,32,1632)||!num(item.width,8,800)||!num(item.height,8,800)||!num(item.angle,-180,180)||typeof item.solid!=='boolean')errors.push(item.id+': sınır veya tür geçersiz.');
 if(['building','prop','vegetation'].includes(item.kind)&&!asset(item.asset))errors.push(item.id+': PNG yolu geçersiz.');
 if(item.kind==='spawn'&&!['player','visitor'].includes(item.role))errors.push('Başlangıç rolü player / visitor olmalı.');
 if(item.kind==='road'&&item.solid)errors.push(item.id+': yol çarpışması kapalı olmalı.');
 if(item.kind==='door'&&(item.solid||!id(item.building_id)))errors.push(item.id+': kapı için geçerli bina bağlantısı gerekli.');
 if(item.model_3d!==undefined&&(item.kind!=='building'||!Number.isInteger(item.model_3d)||!num(item.model_3d,0,15)))errors.push(item.id+': 3D model 0–15 arasında tam sayı olmalı.');
 if(item.scale_3d!==undefined&&(item.kind!=='building'||!num(item.scale_3d,0.5,2)))errors.push(item.id+': 3D ölçek 0.5–2 arasında olmalı.');
 if(item.collision_custom!==undefined&&typeof item.collision_custom!=='boolean')errors.push(item.id+': çizimli çarpışma seçimi geçersiz.');
 if(item.ready_preset!==undefined&&(item.kind!=='building'||!['village','farm','merchant','tailor','carpenter','herbalist','dergah','rich_1','rich_2','rich_3','rich_4','rich_5','normal_1','normal_2','normal_3','dergah_2floor','anatolian_1','anatolian_2','anatolian_3','anatolian_4','anatolian_5'].includes(item.ready_preset)))errors.push(item.id+': hazır bina türü geçersiz.');
 if(item.staff_capacity!==undefined&&(item.kind!=='building'||!Number.isInteger(item.staff_capacity)||item.staff_capacity<0||item.staff_capacity>12))errors.push(item.id+': çalışan kapasitesi 0–12 olmalı.');
 if(item.service!==undefined){
   if(item.kind!=='building'||!['decor','house','shop','worship','inn'].includes(item.service))errors.push(item.id+': bilinmeyen hizmet türü.');
   if(item.service==='house'&&(!item.solid||typeof item.name!=='string'||!item.name.trim()||item.name.length>64||!Number.isInteger(item.price)||item.price<1||item.price>1000))errors.push(item.id+': ev adı/fiyatı geçersiz.');
   if(item.service==='shop'&&(!item.solid||!shopKinds.includes(item.shop_kind)||!Number.isInteger(item.owner_id)||item.owner_id<0||item.owner_id>31))errors.push(item.id+': dükkân türü veya gerçek NPC sahibi geçersiz.');
   if(['worship','inn'].includes(item.service)&&(!item.solid||typeof item.name!=='string'||!item.name.trim()||item.name.length>64))errors.push(item.id+': ibadethane adı ve çarpışması gerekli.');
 }
 }const linkedDoors=new Set();
 for(const door of items.filter(v=>v?.kind==='door')){
   const building=items.find(v=>v?.id===door.building_id&&v.kind==='building'&&['house','shop','worship','inn'].includes(v.service));
   if(!building||Math.hypot(building.x-door.x,building.y-door.y)>190||linkedDoors.has(door.building_id))errors.push(door.id+': kapı gerçek bir eve en fazla 190 birim uzakta bağlanmalı (ev başına 1 kapı).');
   linkedDoors.add(door.building_id);
 }
 if(data.road_mode?.[region]==='custom'&&items.filter(v=>v?.kind==='road').length<3)errors.push(region+': özel yol modu için en az üç yol çiz.');
 }return errors;
}
function move(data,region,id,x,y,grid){const result=structuredClone(data),item=result.regions[region].find(v=>v.id===id);if(item){item.x=Math.max(32,Math.min(2464,grid?Math.round(x/grid)*grid:x));item.y=Math.max(32,Math.min(1632,grid?Math.round(y/grid)*grid:y));}return result;}
const api={validate,move,validateVisualOverrides,safeHide,movableDecor};if(typeof module!=='undefined')module.exports=api;else root.MapModel=api;
})(globalThis);
