const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const {create}=require('../tools/studio-animations.cjs');
const root=process.cwd(),temp=fs.mkdtempSync(path.join(root,'.test-runs','actor-register-'));
fs.mkdirSync(path.join(temp,'tools'),{recursive:true});
for(const n of ['render_character_library.py','probe_character.py','pose_composition.py','social_motion.py'])fs.copyFileSync(path.join(root,'tools',n),path.join(temp,'tools',n));
const lib=path.join(root,'assets/characters/shared_library'),cat=JSON.parse(fs.readFileSync(path.join(lib,'catalog.json'),'utf8'));
const original=cat.actors.founder;cat.actors={};for(const c of Object.values(cat.clips))c.source=path.join(lib,c.source);
const dest=path.join(temp,'assets/characters/shared_library');fs.mkdirSync(dest,{recursive:true});fs.writeFileSync(path.join(dest,'catalog.json'),JSON.stringify(cat));
const s=create(temp);async function wait(j){for(;;){await new Promise(r=>setTimeout(r,200));const v=s.job(j.id);if(v.state==='failed')throw Error(v.error);if(v.state==='done')return v.result;}}
(async()=>{const m=await wait(s.upload({kind:'model',name:'model.glb',base64:fs.readFileSync(path.join(lib,original.model)).toString('base64')}));
const r=await wait(s.upload({kind:'rig',name:'rig.fbx',base64:fs.readFileSync(path.join(lib,original.rig)).toString('base64')}));
await wait(s.addActor({id:'test_villager',label:'Test',category:'villager',model:m.id,rig:r.id}));
const result=JSON.parse(fs.readFileSync(path.join(temp,'assets/characters/test_villager_mixamo/manifest.json'),'utf8'));assert.equal(Object.keys(result.clips).length,4);assert(s.list().catalog.actors.test_villager);console.log('Character registration PASS',temp);
})().catch(e=>{console.error(e);process.exitCode=1;});
