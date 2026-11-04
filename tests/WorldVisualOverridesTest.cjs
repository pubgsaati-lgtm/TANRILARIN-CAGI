// Run: node tests/WorldVisualOverridesTest.cjs
// An isolated temporary project proves the Studio never edits player saves.
const assert=require("node:assert/strict"),fs=require("node:fs"),os=require("node:os"),path=require("node:path");
const Model=require("../toolkit/map-model.js"),Persist=require("../tools/studio-persist.cjs");
const root=fs.mkdtempSync(path.join(os.tmpdir(),"cagi-visual-preview-"));
const source={schema_version:1,regions:{karakuyu:[],sile:[]},
 housing_zones:{karakuyu:[{id:"safe_living",x:230,y:250,width:360,height:420}],sile:[]}};
try{
 const asset="res://assets/objects/house_0.png";
 fs.mkdirSync(path.join(root,"assets","objects"),{recursive:true});
 fs.mkdirSync(path.join(root,"content","living"),{recursive:true});
 fs.writeFileSync(path.join(root,"assets","objects","house_0.png"),"dummy-test-png");
 assert.deepEqual(Model.validate(source),[],"old authored Living must remain valid");
 const first=Persist.get(root,"maplayout");
 const saved=Persist.save(root,"maplayout",source,first.sha);
 const draft=structuredClone(source);
 draft.visual_overrides={karakuyu:{"home.0":{asset},"native.legacy_2":{asset},"decor.lantern.0":{hidden:true},"decor.bench.0":{asset,hidden:true},"decor.market.1":{hidden:true}}};
 draft.visual_overrides.karakuyu["decor.stage"]={hidden:true,x:1000,y:950};
 assert.deepEqual(Model.validate(draft),[],"all safe visual-only edits");
 const changed=Persist.save(root,"maplayout",draft,saved.sha);
 assert.equal(Persist.get(root,"maplayout").document.housing_zones.karakuyu[0].id,"safe_living","existing Living never erased");
 assert.ok(fs.readdirSync(path.join(root,"content","living","studio-backups")).length>0,"previous map backup exists");
 for(const [key,value] of Object.entries({"home.0":{hidden:true},"native.legacy_2":{hidden:true},"decor.well":{hidden:true},"decor.watermill":{hidden:true},"decor.lantern.6":{hidden:true},"decor.market.9":{hidden:true},"decor.bench.10":{hidden:true}})){
  const invalid=structuredClone(source);invalid.visual_overrides={karakuyu:{[key]:value}};
  assert.throws(()=>Persist.save(root,"maplayout",invalid,changed.sha),/PNG bulunamadı|gizlenemez|kimliği geçersiz|nesnesi/i,key+" must not be persisted");
 }
 assert.equal(Persist.get(root,"maplayout").sha,changed.sha,"invalid replacement cannot alter saved authored world");
 assert.equal(fs.existsSync(path.join(root,"user-data")) ,false,"no player save created");
 console.log("WorldVisualOverridesTest PASS: schema, PNG existence, protected buildings, Living, backup, isolation");
}finally{fs.rmSync(root,{recursive:true,force:true});}
