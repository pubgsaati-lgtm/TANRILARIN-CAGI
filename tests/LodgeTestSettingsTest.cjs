const assert=require('node:assert/strict'),fs=require('node:fs'),os=require('node:os'),path=require('node:path');
const persist=require('../tools/studio-persist.cjs');
const root=fs.mkdtempSync(path.join(os.tmpdir(),'cagi-lodge-test-'));
try {
 const first=persist.get(root,'playtest');
 assert.equal(first.document.visitors,10);
 const document={schema_version:1,hour:14,gold:500,visitors:6,weather:'rain',show_targets:true};
 const saved=persist.save(root,'playtest',document,first.sha);
 assert.deepEqual(persist.get(root,'playtest').document,document);
 for(const change of [{visitors:100},{gold:-1},{hour:24},{weather:'bad'},{show_targets:1}]) assert.throws(()=>persist.save(root,'playtest',{...document,...change},saved.sha));
 assert.throws(()=>persist.save(root,'playtest',document,first.sha));
 console.log('LodgeTestSettingsTest PASS');
} finally {fs.rmSync(root,{recursive:true,force:true});}
