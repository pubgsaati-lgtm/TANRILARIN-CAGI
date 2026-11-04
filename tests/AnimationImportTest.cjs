const assert=require('node:assert/strict'),fs=require('node:fs'),path=require('node:path'),os=require('node:os');
const {create,id}=require('../tools/studio-animations.cjs');
const root=fs.mkdtempSync(path.join(os.tmpdir(),'animation-import-'));
const lib=path.join(root,'assets/characters/shared_library');fs.mkdirSync(lib,{recursive:true});
fs.writeFileSync(path.join(lib,'catalog.json'),JSON.stringify({actors:{},clips:{}}));
const s=create(root);
assert(!id('../outside'));assert(!id('__proto__'));assert(id('koylu_ayse'));
assert.throws(()=>s.upload({kind:'animation',name:'bad.exe',base64:'AAAA'}));
assert.throws(()=>s.upload({kind:'animation',name:'bad.fbx',base64:Buffer.alloc(100).toString('base64')}));
assert.throws(()=>s.compile({actor:'../x',clip:'walk',source:'x'}));
assert.throws(()=>s.compile({actor:'founder',clip:'walk',source:'x',speed:Infinity}));
assert.throws(()=>s.addActor({id:'a',category:'unknown'}));
(async()=>{const j=s.compile({actor:'missing',clip:'walk',source:'missing'});for(;;){await new Promise(r=>setTimeout(r,10));const v=s.job(j.id);if(v.state==='failed')break;assert.notEqual(v.state,'done');}
assert.deepEqual(s.list().catalog,{actors:{},clips:{}},'failed job must not publish');
console.log('AnimationImportTest PASS: type, path, range, failed publish');
})().catch(e=>{console.error(e);process.exitCode=1;});
