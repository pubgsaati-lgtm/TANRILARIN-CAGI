// Only validated maplayout and interiors JSON may be written by local Toolkit.
const fs=require("node:fs"),path=require("node:path"),crypto=require("node:crypto");
const validators={action_studio:require("../toolkit/action-studio-model.js"),playtest:require("../toolkit/playtest-schema.js"),movement:require("../toolkit/movement-schema.js"),maplayout:require("../toolkit/map-model.js"),interiors:require("../toolkit/interior-schema.js"),materials:require("../toolkit/material-schema.js")};
const defaults={action_studio:{schema_version:1,actors:{},rooms:{}},playtest:{schema_version:1,hour:10,gold:200,visitors:10,weather:"auto",show_targets:false},movement:{schema_version:1,walk_multiplier:1},maplayout:{schema_version:1,regions:{karakuyu:[],sile:[]}},interiors:{schema_version:1,rooms:{}},materials:{schema_version:1,rooms:{},library:{}}};
function fail(message,status=400){const e=new Error(message);e.status=status;throw e;}
function destination(root,kind){if(!validators[kind]||!Object.hasOwn(validators,kind))fail("Bu belge kaydedilemez.");return path.join(root,"content","living",kind+".json");}
function hash(raw){return crypto.createHash("sha256").update(raw).digest("hex");}
function safe(target){if(fs.existsSync(target)&&(fs.lstatSync(target).isSymbolicLink()||!fs.statSync(target).isFile()))fail("Sembolik dosya reddedildi.");}
function get(root,kind){
 const target=destination(root,kind);safe(target);
 const raw=fs.existsSync(target)?fs.readFileSync(target):Buffer.from(JSON.stringify(defaults[kind]));
 let document;try{document=JSON.parse(raw);}catch{fail("Proje JSON bozuk; eski dosyaya dokunulmadı.",409);}
 return {document,sha:hash(raw)};
}
function validate(kind,doc){
 let errors;try{errors=validators[kind].validate(doc);}catch{fail("Belge şeması geçersiz.");}
 if(errors.length)fail(errors.slice(0,5).join(" / "));
}
function count(kind,doc){return ["materials","movement","playtest","action_studio"].includes(kind)?0:kind==="maplayout"?["karakuyu","sile"].reduce((n,r)=>n+doc.regions[r].length,0):Object.values(doc.rooms).reduce((n,a)=>n+a.length,0);}
function checkAssets(root,kind,doc){
 if(kind==="movement"||kind==="playtest")return;
 const assets=fs.realpathSync(path.join(root,"assets")),refs=[];
 if(kind==="action_studio"){
  for(const [actor,profile] of Object.entries(doc.actors)){
   const manifestFile=path.join(root,'assets/characters',actor+'_mixamo','manifest.json');
   if(!fs.existsSync(manifestFile))fail('Karakter animasyonları bulunamadı: '+actor);
   const manifest=JSON.parse(fs.readFileSync(manifestFile,'utf8'));
   for(const clip of Object.values(profile.bindings))if(!Object.hasOwn(manifest.clips,clip))fail('Animasyon bulunamadı: '+clip);
   for(const list of Object.values(profile.variants||{}))for(const v of list)if(!Object.hasOwn(manifest.clips,v.clip))fail('Varyasyon henüz hazırlanmadı: '+v.clip);
   for(const [action,prop] of Object.entries(profile.props)){
    refs.push(prop.asset);const clip=profile.bindings[action]||action;
    if(!Object.hasOwn(manifest.clips,clip))fail('Eşya için önce mevcut animasyon ata.');
    for(const frames of Object.values(prop.anchors))for(const frame of Object.keys(frames))if(+frame>=manifest.clips[clip].frames)fail('El bağlantı karesi animasyon dışında.');
   }
  }
  const interiorsFile=path.join(root,'content/living/interiors.json');
  const interiors=fs.existsSync(interiorsFile)?JSON.parse(fs.readFileSync(interiorsFile,'utf8')):{rooms:{}};
  for(const [room,entry]of Object.entries(doc.rooms))for(const point of entry.points)if(!interiors.rooms[room]?.some(item=>item.id===point.object))fail('İş noktasının nesnesi önce oda editöründe kaydedilmeli.');
 }else if(kind==="maplayout"){
  for(const region of ["karakuyu","sile"]){
   for(const item of doc.regions[region]){
    if(["building","prop","vegetation"].includes(item.kind))refs.push(item.asset);
   }
   // Visual replacement PNGs are validated just like normal placed assets.
   for(const entry of Object.values(doc.visual_overrides?.[region]||{})){
    if(entry&&typeof entry.asset==="string")refs.push(entry.asset);
   }
  }
 }else if(kind==="materials"){
  for(const entry of Object.values(doc.library))for(const ref of Object.values(entry.maps))if(ref.path)refs.push(ref.path);
 }else{
  for(const entries of Object.values(doc.rooms))for(const item of entries)refs.push(item.asset);
 }
 for(const ref of refs){
  const candidate=path.resolve(root,ref.slice(6));
  if(!fs.existsSync(candidate))fail("PNG bulunamadı: "+ref);
  const real=fs.realpathSync(candidate);
  if(!real.startsWith(assets+path.sep)||!real.toLowerCase().endsWith(".png")||!fs.statSync(real).isFile())fail("PNG yalnız assets/ klasöründe olabilir.");
 }
}
function atomic(target,data){
 const temp=target+".studio-"+crypto.randomBytes(8).toString("hex");
 try{fs.writeFileSync(temp,data,{flag:"wx"});fs.renameSync(temp,target);}finally{if(fs.existsSync(temp))fs.unlinkSync(temp);}
}
function save(root,kind,doc,baseline,selectedRoom=""){
 if(!validators[kind]||!Object.hasOwn(validators,kind))fail("Bu belge kaydedilemez.");
 if(typeof baseline!=="string"||!/^[a-f0-9]{64}$/.test(baseline))fail("Eski kayıt kimliği eksik.",409);
 const current=get(root,kind);
 if(current.sha!==baseline)fail("Başka sekme dosyayı değiştirdi; üzerine yazılmadı.",409);
 if(kind==="action_studio"){
  validate(kind,doc);
  const merged=JSON.parse(JSON.stringify(current.document));
  if(typeof selectedRoom!=='string')fail('Bölüm seç.');
  if(selectedRoom.startsWith('actor:')){const actor=selectedRoom.slice(6);if(!Object.hasOwn(doc.actors,actor))fail('Karakter seç.');merged.actors[actor]=doc.actors[actor];}
  else {if(!Object.hasOwn(doc.rooms,selectedRoom))fail('Oda seç.');merged.rooms[selectedRoom]=doc.rooms[selectedRoom];}
  doc=merged;
 }
 if(kind==="materials"){
  if(typeof selectedRoom!=="string"||!/^[a-zA-Z0-9_.-]{1,120}$/.test(selectedRoom)||["__proto__","constructor","prototype"].includes(selectedRoom))fail("Oda kimliği geçersiz.");
  validate(kind,doc);
  const merged=JSON.parse(JSON.stringify(current.document));
  merged.rooms[selectedRoom]=doc.rooms[selectedRoom]||{};
  for(const slot of Object.values(merged.rooms[selectedRoom]))merged.library[slot.material]=doc.library[slot.material];
  doc=merged;
 }
 if(kind==="interiors"){
  // Save one room without removing furniture in other rooms.
  if(typeof selectedRoom!=="string"||!/^[a-zA-Z0-9_.-]{1,120}$/.test(selectedRoom)||["__proto__","constructor","prototype"].includes(selectedRoom))fail("Oda kimliği geçersiz.");
  if(!doc||!doc.rooms||!Array.isArray(doc.rooms[selectedRoom]))fail("Seçili oda taslakta bulunamadı.");
  const merged=JSON.parse(JSON.stringify(current.document));
  merged.rooms[selectedRoom]=doc.rooms[selectedRoom];
  if(doc.room_plans&&Object.hasOwn(doc.room_plans,selectedRoom)){merged.room_plans??={};merged.room_plans[selectedRoom]=doc.room_plans[selectedRoom];}
  if(doc.window_lights&&Object.hasOwn(doc.window_lights,selectedRoom)){merged.window_lights??={};merged.window_lights[selectedRoom]=doc.window_lights[selectedRoom];}
  // A room owns its custom collision lines. Merge only this room; other rooms,
  // including their collision paths, are never overwritten by this editor.
  if(doc.collision_paths&&Object.hasOwn(doc.collision_paths,selectedRoom)){
   merged.collision_paths??={};
   merged.collision_paths[selectedRoom]=doc.collision_paths[selectedRoom];
  }
  doc=merged;
 }
 validate(kind,doc);
 if(count(kind,current.document)>0&&count(kind,doc)===0)fail("Dolu harita boş JSON ile silinemez.",409);
 const content=Buffer.from(JSON.stringify(doc,null,2)+"\n");
 if(content.length>2400000)fail("Belge çok büyük (2.4 MB sınırı).");
 checkAssets(root,kind,doc);
 const target=destination(root,kind),directory=path.dirname(target),revisionPath=path.join(directory,"bridge-revision.json");
 safe(revisionPath);
 let revision=0;const previousRevision=fs.existsSync(revisionPath)?fs.readFileSync(revisionPath):null;
 if(previousRevision){try{revision=JSON.parse(previousRevision).revision;}catch{fail("Bridge revizyon bozuk.",409);}}
 if(!Number.isSafeInteger(revision)||revision<0)fail("Bridge revizyon geçersiz.",409);
 if(JSON.stringify(current.document)===JSON.stringify(doc))return {sha:current.sha,revision,path:"content/living/"+kind+".json",changed:false};
 const old=fs.existsSync(target)?fs.readFileSync(target):null;
 const backups=path.join(directory,"studio-backups");
 fs.mkdirSync(backups,{recursive:true});
 const stamp=new Date().toISOString().replace(/[:.]/g,"-")+"-"+crypto.randomBytes(4).toString("hex");
 if(old)fs.writeFileSync(path.join(backups,kind+"-"+stamp+".json"),old,{flag:"wx"});
 if(previousRevision)fs.writeFileSync(path.join(backups,"revision-"+stamp+".json"),previousRevision,{flag:"wx"});
 try{atomic(target,content);atomic(revisionPath,Buffer.from(JSON.stringify({revision:revision+1},null,2)+"\n"));}
 catch(e){
  if(old)atomic(target,old);else if(fs.existsSync(target))fs.unlinkSync(target);
  if(previousRevision)atomic(revisionPath,previousRevision);else if(fs.existsSync(revisionPath))fs.unlinkSync(revisionPath);
  throw e;
 }
 return {sha:hash(content),revision:revision+1,path:"content/living/"+kind+".json",changed:true};
}
module.exports={get,save,hash};
