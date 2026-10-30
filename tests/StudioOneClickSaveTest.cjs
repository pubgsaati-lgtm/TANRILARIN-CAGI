const assert=require('node:assert/strict'),fs=require('node:fs'),os=require('node:os'),path=require('node:path'),store=require('../tools/studio-persist.cjs');
const root=fs.mkdtempSync(path.join(os.tmpdir(),'studio-save-'));
const home={id:'cami',kind:'building',service:'house',name:'Cami',price:5,asset:'res://assets/objects/house_0.png',x:1000,y:800,width:100,height:120,angle:0,solid:true};
const door={id:'cami_door',kind:'door',building_id:'cami',x:1000,y:850,width:40,height:40,angle:0,solid:false};
const map={schema_version:1,regions:{karakuyu:[home,door],sile:[]}};
const item={id:'mihrab',asset:'res://assets/objects/house_0.png',x:640,y:270,width:100,height:100,angle:0,z:-5,flip_x:false,flip_y:false,solid:false,collision:{width:80,height:40},behavior:'decor'};
try{
 fs.mkdirSync(path.join(root,'assets/objects'),{recursive:true});fs.writeFileSync(path.join(root,'assets/objects/house_0.png'),Buffer.from('test file'));
 const base=store.get(root,'maplayout');const a=store.save(root,'maplayout',map,base.sha);
 assert.equal(a.changed,true);
 assert.deepEqual(store.get(root,'maplayout').document,map);
 assert.throws(()=>store.save(root,'maplayout',map,base.sha),/Başka sekme/);
 assert.throws(()=>store.save(root,'maplayout',{schema_version:1,regions:{karakuyu:[],sile:[]}},a.sha),/boş|silinemez/i);
 const x='karakuyu.founder_home',y='karakuyu.toolkit_cami';
 const first=store.get(root,'interiors');
 const t1=store.save(root,'interiors',{schema_version:1,rooms:{[x]:[item]}},first.sha,x);
 const t2=store.save(root,'interiors',{schema_version:1,rooms:{[y]:[{...item,id:'other'}]}},t1.sha,y);
 const t3=store.save(root,'interiors',{schema_version:1,rooms:{[y]:[]}},t2.sha,y);
 const final=store.get(root,'interiors');
 assert.equal(final.document.rooms[x].length,1);
 assert.equal(final.document.rooms[y].length,0);
 assert.throws(()=>store.save(root,'interiors',{schema_version:1,rooms:{[x]:[]}},t3.sha,'../bad'),/geçersiz/);
 store.save(root,'maplayout',{...map,regions:{...map.regions,karakuyu:[{...home,name:'Yeni Cami'},door]}},a.sha);
 const backups=fs.readdirSync(path.join(root,'content/living/studio-backups'));
 assert.ok(backups.some(x=>x.startsWith('maplayout-'))&&backups.some(x=>x.startsWith('interiors-')));
 console.log('StudioOneClickSaveTest PASS');
}finally{fs.rmSync(root,{recursive:true,force:true})}