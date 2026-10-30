const assert=require("node:assert/strict");
const schema=require("../toolkit/interior-schema.js");
const bridge=require("../toolkit/bridge.js");
const scanner=require("../tools/asset-studio.cjs");
const path=require("node:path");
const item={id:"shelf",asset:"res://assets/packs/lodge-demo/furniture.png",x:640,y:300,width:120,height:90,angle:45,z:2,flip_x:true,flip_y:false,solid:true,collision:{width:80,height:30},behavior:"bookshelf"};
const document={schema_version:1,rooms:{"karakuyu.founder_home":[item]}};
assert.deepEqual(schema.validate(document),[]);
assert.deepEqual(bridge.validate({bridge_version:2,parent_revision:0,revision:1,documents:{interiors:document}},0),[]);
for(const patch of [{width:Infinity},{behavior:"execute"},{asset:"res://assets/../secret.png"},{collision:{width:-1,height:10}}]) {
  const changed=structuredClone(document);Object.assign(changed.rooms["karakuyu.founder_home"][0],patch);assert.ok(schema.validate(changed).length);
}
document.rooms["karakuyu.founder_home"].push(item);
assert.ok(schema.validate(document).length);
const assets=scanner.files(path.join(__dirname,"../assets"));
assert.ok(assets.some(asset=>asset.path.endsWith("kilim.png")));
assert.ok(assets.every(asset=>asset.path.startsWith("res://assets/")&&asset.path.endsWith(".png")));
function request(url,method="GET") {
  const response={status:200,headers:{},setHeader(key,value){this.headers[key]=value;},writeHead(status){this.status=status;},end(body){this.body=body;}};
  scanner.handler({url,method,headers:{host:"127.0.0.1:8765"}},response);return response;
}
assert.equal(request("/").status,200);
assert.equal(request("/toolkit/window-lights-model.js").status,200);
assert.equal(request("/toolkit/window-lights.js").status,200);
assert.equal(request("/asset-index").headers["Content-Type"],"application/json");
assert.ok(JSON.parse(request("/asset-index").body).length>0);
assert.equal(request("/scripts/Game.gd").status,404);
assert.equal(request("/asset-index","POST").status,405);
assert.equal(request("/assets/packs/lodge-demo/kilim.png").headers["Content-Type"],"image/png");
console.log("InteriorStudioTest PASS");
