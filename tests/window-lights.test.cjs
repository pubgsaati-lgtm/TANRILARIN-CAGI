const assert=require('node:assert/strict');
const lights=require('../toolkit/window-lights-model.js');
const lamp=lights.defaults('one');
assert.deepEqual(lights.validate({room:[lamp]}),[]);
assert.ok(lights.validate({room:[{...lamp,length:Infinity}]}).length);
assert.ok(lights.validate({room:[{...lamp,width:-10}]}).length);
assert.ok(lights.validate({room:Array(9).fill(lamp)}).length);
assert.equal(lights.rays({...lamp,enabled:false},false).length,0);
assert.equal(lights.rays(lamp,false).length,4);
assert.notDeepEqual(lights.rays(lamp,false),lights.rays({...lamp,angle:60},false));
const schema=require('../toolkit/interior-schema.js');
assert.ok(schema.validate({schema_version:1,rooms:{room:[]},window_lights:{room:[{...lamp,length:-1}]}}).length);
console.log('window-lights PASS');

const fs=require('node:fs'),vm=require('node:vm');
for(const name of ['interiors.html','bridge.html','materials.html']){
 const source=fs.readFileSync(require.resolve('../toolkit/'+name),'utf8'),env={};
 for(const match of source.matchAll(/src="([^"]+)"/g)){
  if(['window-lights-model.js','collision-paint.js','interior-warp.js','interior-schema.js'].includes(match[1]))vm.runInNewContext(fs.readFileSync(require.resolve('../toolkit/'+match[1]),'utf8'),env);
 }
 assert.equal(env.InteriorSchema.validate({schema_version:1,rooms:{}}).length,0,name+' loads schema dependencies');
}
console.log('window-light browser schema dependencies PASS');
