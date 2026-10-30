const assert=require('node:assert/strict'),fs=require('node:fs'),os=require('node:os'),path=require('node:path');
const persist=require('../tools/studio-persist.cjs');
const root=fs.mkdtempSync(path.join(os.tmpdir(),'cagi-movement-'));
try {
 const first=persist.get(root,'movement');
 assert.equal(first.document.walk_multiplier,1);
 const saved=persist.save(root,'movement',{schema_version:1,walk_multiplier:2},first.sha);
 assert.equal(persist.get(root,'movement').document.walk_multiplier,2);
 for(const value of [0,4,'2',null]) assert.throws(()=>persist.save(root,'movement',{schema_version:1,walk_multiplier:value},saved.sha));
 assert.equal(persist.get(root,'movement').document.walk_multiplier,2);
 console.log('MovementSettingsTest PASS');
} finally {fs.rmSync(root,{recursive:true,force:true});}
