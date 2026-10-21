(function(root){
'use strict';
const paint=typeof module!=="undefined"?require("./collision-paint.js"):root.CollisionPaint;
const shopKinds=['greengrocer','bakery','grocer','fisher','woodcutter','miner','tailor','smith','butcher','farmer','rancher','carpenter','herbalist'];
const id=v=>typeof v==='string'&&/^[a-zA-Z0-9_.-]{1,120}$/.test(v)&&!['__proto__','constructor','prototype'].includes(v);
const num=(v,a,b)=>Number.isFinite(v)&&v>=a&&v<=b;
const asset=v=>typeof v==='string'&&/^res:\/\/assets\/[^\\:\u0000-\u001f]+\.png$/i.test(v)&&!v.includes('..');
function validate(data){
 if(!data||data.schema_version!==1||!data.regions||Object.keys(data.regions).some(k=>!['karakuyu','sile'].includes(k)))return ['Harita şeması geçersiz.'];
 const errors=[...paint.validate(data.collision_paths,2496,1664,name=>['karakuyu','sile'].includes(name))];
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
    if(!z||!id(z.id)||ids.has(z.id)||!num(z.x,0,2400)||!num(z.y,0,1560)||!num(z.width,96,1000)||!num(z.height,96,1000)||z.x+z.width>2496||z.y+z.height>1664)errors.push(r+": Living bölgesi geçersiz.");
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
 if(item.collision_custom!==undefined&&typeof item.collision_custom!=='boolean')errors.push(item.id+': çizimli çarpışma seçimi geçersiz.');
 if(item.service!==undefined){
   if(item.kind!=='building'||!['decor','house','shop','worship','inn'].includes(item.service))errors.push(item.id+': bilinmeyen hizmet türü.');
   if(item.service==='house'&&(!item.solid||typeof item.name!=='string'||!item.name.trim()||item.name.length>64||!Number.isInteger(item.price)||item.price<1||item.price>1000))errors.push(item.id+': ev adı/fiyatı geçersiz.');
   if(item.service==='shop'&&(!item.solid||!shopKinds.includes(item.shop_kind)||!Number.isInteger(item.owner_id)||item.owner_id<0||item.owner_id>31))errors.push(item.id+': dükkân türü veya gerçek NPC sahibi geçersiz.');
   if(['worship','inn'].includes(item.service)&&(!item.solid||typeof item.name!=='string'||!item.name.trim()||item.name.length>64))errors.push(item.id+': ibadethane adı ve çarpışması gerekli.');
 }
 }const linkedDoors=new Set();
 for(const door of items.filter(v=>v?.kind==='door')){
   const building=items.find(v=>v?.id===door.building_id&&v.kind==='building'&&['house','worship','inn'].includes(v.service));
   if(!building||Math.hypot(building.x-door.x,building.y-door.y)>190||linkedDoors.has(door.building_id))errors.push(door.id+': kapı gerçek bir eve en fazla 190 birim uzakta bağlanmalı (ev başına 1 kapı).');
   linkedDoors.add(door.building_id);
 }
 if(data.road_mode?.[region]==='custom'&&items.filter(v=>v?.kind==='road').length<3)errors.push(region+': özel yol modu için en az üç yol çiz.');
 }return errors;
}
function move(data,region,id,x,y,grid){const result=structuredClone(data),item=result.regions[region].find(v=>v.id===id);if(item){item.x=Math.max(32,Math.min(2464,grid?Math.round(x/grid)*grid:x));item.y=Math.max(32,Math.min(1632,grid?Math.round(y/grid)*grid:y));}return result;}
const api={validate,move};if(typeof module!=='undefined')module.exports=api;else root.MapModel=api;
})(globalThis);
