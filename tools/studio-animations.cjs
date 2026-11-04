'use strict';
const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto'),{spawn}=require('node:child_process');
const id=x=>typeof x==='string'&&/^[a-z][a-z0-9_]{0,63}$/.test(x)&&!['constructor','prototype','__proto__'].includes(x);
const read=p=>JSON.parse(fs.readFileSync(p,'utf8').replace(/^\uFEFF/,''));
function atomic(p,d){fs.mkdirSync(path.dirname(p),{recursive:true});const t=p+'.tmp-'+crypto.randomBytes(6).toString('hex');fs.writeFileSync(t,JSON.stringify(d,null,2)+'\n');fs.renameSync(t,p);}
function blender(){const base='C:/Program Files/Blender Foundation';const candidates=fs.existsSync(base)?fs.readdirSync(base).sort().reverse().map(n=>path.join(base,n,'blender.exe')):[];const p=[process.env.BLENDER_EXE,...candidates].find(p=>p&&fs.existsSync(p));if(!p)throw Error('Blender bulunamadı. BLENDER_EXE yolunu ayarla.');return p;}
function create(root){
 const library=path.join(root,'assets/characters/shared_library'),catalogPath=path.join(library,'catalog.json'),indexPath=path.join(library,'imports.json');
 const jobs=new Map();let tail=Promise.resolve();
 const index=()=>fs.existsSync(indexPath)?read(indexPath):{sources:{}};
 function catalog(){return read(catalogPath);}
 function sourceFile(relative){const p=path.resolve(library,relative);if(!p.startsWith(library+path.sep)||!fs.existsSync(p)||fs.lstatSync(p).isSymbolicLink())throw Error('Kaynak yolu geçersiz.');return p;}
 function run(script,args,job,timeout=1800000){return new Promise((resolve,reject)=>{
  const child=spawn(blender(),['--background','--factory-startup','--disable-autoexec','--python-exit-code','1','--python',path.join(root,'tools',script),'--',...args],{cwd:root,windowsHide:true,shell:false});
  let log='',settled=false;const timer=setTimeout(()=>{child.kill();finish(Error('Dönüştürme zaman aşımı.'));},timeout);
  function finish(e){if(settled)return;settled=true;clearTimeout(timer);e?reject(e):resolve();}
  child.stdout.on('data',b=>{log=(log+b.toString()).slice(-16000);job.progress=(job.progress||0)+(b.toString().match(/Saved:/g)||[]).length;});
  child.stderr.on('data',b=>{log=(log+b.toString()).slice(-16000);});
  child.on('error',finish);child.on('close',code=>{fs.writeFileSync(path.join(job.dir,'blender.log'),log);finish(code===0?null:Error('Blender dönüştüremedi: '+log.slice(-1400)));});
 });}
 function enqueue(kind,task){
  if([...jobs.values()].filter(j=>['queued','running'].includes(j.state)).length>=30)throw Error('Kuyruk dolu; mevcut işlemleri bekle.');
  const key=crypto.randomBytes(10).toString('hex'),dir=path.join(root,'.test-runs','animation-'+key);fs.mkdirSync(dir,{recursive:true});
  const job={id:key,kind,state:'queued',progress:0,dir};jobs.set(key,job);
  tail=tail.then(async()=>{job.state='running';try{job.result=await task(job);job.state='done';}catch(e){job.error=e.message;job.state='failed';}});
  return {id:key,state:job.state};
 }
 function upload(data){
  if(!['animation','model','rig'].includes(data.kind)||typeof data.name!=='string'||typeof data.base64!=='string')throw Error('Dosya seç.');
  const ext=path.extname(data.name).toLowerCase();
  if((data.kind==='animation'||data.kind==='rig')?ext!=='.fbx':ext!=='.glb')throw Error('Animasyon/iskelet FBX, renkli model GLB olmalı.');
  if(data.base64.length>140000000||! /^[A-Za-z0-9+/]*={0,2}$/.test(data.base64))throw Error('Dosya geçersiz veya 100 MB sınırını aşıyor.');
  const bytes=Buffer.from(data.base64,'base64');if(bytes.length<24||bytes.length>100*1024*1024)throw Error('Dosya boyutu geçersiz.');
  const magic=bytes.subarray(0,24).toString();if(ext==='.glb'?magic.slice(0,4)!=='glTF':!magic.startsWith('Kaydara FBX Binary')&&!magic.startsWith('; FBX'))throw Error('Dosya türü içeriğiyle uyuşmuyor.');
  const hash=crypto.createHash('sha256').update(bytes).digest('hex'),key='src_'+(data.kind==='animation'?'':data.kind+'_')+hash.slice(0,20),relative='sources/imported/'+key+ext,file=path.join(library,relative);
  fs.mkdirSync(path.dirname(file),{recursive:true});if(!fs.existsSync(file))fs.writeFileSync(file,bytes,{flag:'wx'});
  return enqueue('inspect',async job=>{
   const out=path.join(job.dir,'probe.json');await run('probe_character.py',[file,out],job,180000);
   const probe=read(out);if(data.kind==='animation'&&(!probe.actions.length||!probe.bones.includes('Hips')))throw Error('Animasyon veya uyumlu Mixamo iskeleti bulunamadı.');
   const doc=index();doc.sources[key]={id:key,name:path.basename(data.name),kind:data.kind,path:relative,...probe};atomic(indexPath,doc);return doc.sources[key];
  });
 }
 function compile(data){
  if(!id(data.actor)||!id(data.clip))throw Error('Karakter/klip kimliği geçersiz.');
  const speed=Number(data.speed??1);if(!Number.isFinite(speed)||speed<.1||speed>4)throw Error('Hız .1–4 arasında olmalı.');
  return enqueue('render',async job=>{
   const cat=catalog(),entry=index().sources[data.source];if(!cat.actors[data.actor]||entry?.kind!=='animation')throw Error('Karakter veya FBX seç.');
   const action=entry.actions[0],start=Number(data.start??0),end=Number(data.end??action.duration);
   if(!Number.isFinite(start)||!Number.isFinite(end)||start<0||end<=start||end>action.duration+.001)throw Error('Kesme aralığı animasyon sınırları dışında.');
   sourceFile(entry.path);
   // Unique rendered clip IDs keep open-game texture caches and old bindings intact.
   const key=data.clip+'_'+job.id.slice(0,8);
   cat.clips[key]={source:entry.path,sha256:crypto.createHash('sha256').update(fs.readFileSync(sourceFile(entry.path))).digest('hex'),actors:[data.actor],label:entry.name,source_range:[action.start+start*30,action.start+end*30],frames:16,max_frames:48,sample_fps:12,loop:data.loop!==false,category:'imported',playback_duration:(end-start)/speed};
   const spec=path.join(job.dir,'catalog.json'),out=path.join(job.dir,'render');atomic(spec,cat);
   await run('render_character_library.py',['--actor',data.actor,'--only',key,'--catalog',spec,'--out',out],job);
   const rendered=read(path.join(out,'manifest.json'));if(!rendered.clips[key]||!fs.existsSync(path.join(out,key+'.png')))throw Error('Render eksik; oyun dosyası değiştirilmedi.');
   const dest=path.join(root,'assets/characters',data.actor+'_mixamo');fs.mkdirSync(dest,{recursive:true});fs.copyFileSync(path.join(out,key+'.png'),path.join(dest,key+'.png'));
   const mp=path.join(dest,'manifest.json'),manifest=fs.existsSync(mp)?read(mp):rendered;manifest.clips[key]=rendered.clips[key];atomic(mp,manifest);
   const latest=catalog();latest.clips[key]=cat.clips[key];atomic(catalogPath,latest);
   return {actor:data.actor,clip:key,manifest:'assets/characters/'+data.actor+'_mixamo/manifest.json'};
  });
 }
 function addActor(data){
  if(!id(data.id)||!['male','female','any'].includes(data.gender||'male')||!['villager','elder','visitor'].includes(data.category))throw Error('Karakter kimliği/kategorisi geçersiz.');
  return enqueue('character',async job=>{
   const cat=catalog(),sources=index().sources,model=sources[data.model],rig=sources[data.rig];
   if(cat.actors[data.id])throw Error('Bu karakter kimliği zaten var.');
   if(model?.kind!=='model')throw Error('Renkli GLB modelini seç.');
   if(!model.rigged&&(!rig?.rigged||rig.kind!=='rig'))throw Error('Bu GLB iskeletsiz. Mixamo’dan With Skin FBX yükleyip iskelet olarak seç.');
   const bones=rig?.bones||model.bones;if(!['Hips','Head','LeftHand','RightHand','LeftFoot','RightFoot'].every(b=>bones.includes(b)))throw Error('Mixamo uyumlu iskelet gerekli.');
   cat.actors[data.id]={model:model.path,...(rig?{rig:rig.path}:{}),category:data.category,gender:data.gender||'male',base_only:true,label:String(data.label||data.id).slice(0,80)};
   const spec=path.join(job.dir,'catalog.json'),out=path.join(job.dir,'render');atomic(spec,cat);
   await run('render_character_library.py',['--actor',data.id,'--only','idle,walk,chair_idle,floor_idle','--catalog',spec,'--out',out],job);
   const manifest=read(path.join(out,'manifest.json'));for(const key of ['idle','walk','chair_idle','floor_idle'])if(!manifest.clips[key])throw Error('Temel animasyonlar eksik.');
   const dest=path.join(root,'assets/characters',data.id+'_mixamo');fs.mkdirSync(dest,{recursive:true});
   for(const clip of Object.values(manifest.clips))fs.copyFileSync(path.join(out,clip.file),path.join(dest,clip.file));
   atomic(path.join(dest,'manifest.json'),manifest);const latest=catalog();latest.actors[data.id]=cat.actors[data.id];atomic(catalogPath,latest);
   return {actor:data.id};
  });
 }
 return {upload,compile,addActor,list:()=>({catalog:catalog(),sources:index().sources}),job:key=>{const j=jobs.get(key);if(!j)throw Error('İş bulunamadı.');const {dir,...safe}=j;return safe;}};
}
module.exports={create,id,atomic};
