const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const bridgePath = path.join(__dirname, "../toolkit/bridge.js");
assert.ok(fs.existsSync(bridgePath), "bridge module exists");
const bridge = require(bridgePath);
const world = JSON.parse(fs.readFileSync(path.join(__dirname, "../content/living/world.json"), "utf8"));
const bundle = {bridge_version:2, revision:1, parent_revision:0, documents:{world}};
assert.deepEqual(bridge.validate(bundle, 0), []);
assert.ok(bridge.validate(bundle, 1).length, "stale revision rejected");
const bad = structuredClone(bundle);
bad.documents["../../project"] = world;
assert.ok(bridge.validate(bad, 0).length, "path traversal rejected");
bad.documents = {world:structuredClone(world)};
bad.documents.world.regions.sile.npcs = [{id:0,name:"Test",job:"Balıkçı",x:-1,y:300}];
assert.ok(bridge.validate(bad, 0).length, "bad coordinate rejected");
const duplicate = structuredClone(bundle);
duplicate.documents.world.regions.sile.npcs.push(duplicate.documents.world.regions.sile.npcs[0]);
assert.ok(bridge.validate(duplicate, 0).length, "duplicate NPC rejected");
console.log("ToolkitBridgeTest PASS");
const os = require("node:os");
const installer = require("../tools/install-bridge.cjs");
const directory = fs.mkdtempSync(path.join(os.tmpdir(),"cagi-bridge-"));
try {
  fs.writeFileSync(path.join(directory,"world.json"),JSON.stringify(world));
  assert.equal(installer.install(bundle,directory).checked,true);
  assert.equal(fs.existsSync(path.join(directory,"bridge-revision.json")),false,"check does not mutate");
  const result = installer.install(bundle,directory,true);
  assert.equal(result.revision,1);
  assert.ok(fs.existsSync(path.join(result.backup,"world.json")));
  assert.throws(() => installer.install(bundle,directory,true),/Eski/);
  assert.deepEqual(JSON.parse(fs.readFileSync(path.join(directory,"world.json"),"utf8")),world);
  const next = structuredClone(bundle);
  next.parent_revision = 1; next.revision = 2;
  next.documents.world.regions.sile.culture = "Değişti";
  const copy = fs.copyFileSync;
  let calls = 0;
  try {
    fs.copyFileSync = (...args) => { if (++calls===2) throw Error("Simulated disk error"); return copy(...args); };
    assert.throws(() => installer.install(next,directory,true),/Simulated/);
  } finally { fs.copyFileSync = copy; }
  assert.deepEqual(JSON.parse(fs.readFileSync(path.join(directory,"world.json"),"utf8")),world,"partial install rolls back");
  assert.equal(JSON.parse(fs.readFileSync(path.join(directory,"bridge-revision.json"),"utf8")).revision,1,"rollback preserves revision");
  console.log("ToolkitInstallerTest PASS");
} finally { fs.rmSync(directory,{recursive:true,force:true}); }
