const fs = require("node:fs");
const path = require("node:path");
const bridge = require("../toolkit/bridge.js");
function install(packet, directory, apply = false) {
  const root = fs.realpathSync(directory);
  const manifest = path.join(root,"bridge-revision.json");
  const current = fs.existsSync(manifest) ? JSON.parse(fs.readFileSync(manifest,"utf8")).revision : 0;
  const errors = bridge.validate(packet,current);
  if (errors.length) throw Error(errors.join("\n"));
  for (const name of [...Object.keys(packet.documents).map(kind => `${kind}.json`),"bridge-revision.json"]) {
    const target = path.join(root,name);
    if (fs.existsSync(target) && fs.lstatSync(target).isSymbolicLink()) throw Error("Sembolik dosya hedefi reddedildi.");
  }
  if (!apply) return {revision:packet.revision,checked:true};
  const backup = path.join(root,`bridge-backup-${packet.revision}-${Date.now()}`);
  fs.mkdirSync(backup);
  const staging = path.join(backup,"incoming");
  fs.mkdirSync(staging);
  const originals = new Map();
  const documents = {...packet.documents,"bridge-revision":{revision:packet.revision}};
  try {
    for (const [kind,document] of Object.entries(documents)) {
      const target = path.join(root,`${kind}.json`);
      const previous = fs.existsSync(target) ? fs.readFileSync(target) : null;
      originals.set(target,previous);
      if (previous) fs.writeFileSync(path.join(backup,`${kind}.json`),previous,{flag:"wx"});
      fs.writeFileSync(path.join(staging,`${kind}.json`),JSON.stringify(document,null,2)+"\n",{flag:"wx"});
    }
    for (const kind of Object.keys(documents)) fs.copyFileSync(path.join(staging,`${kind}.json`),path.join(root,`${kind}.json`));
  } catch(error) {
    for (const [target,previous] of originals) {
      if (previous) fs.writeFileSync(target,previous);
      else if (fs.existsSync(target)) fs.unlinkSync(target);
    }
    throw error;
  }
  return {revision:packet.revision,backup};
}
if (require.main===module) {
  try {
    const source = process.argv[2];
    if (!source) throw Error("Kullanım: node tools/install-bridge.cjs paket.json [--apply]. Önce oyunu kapat.");
    if (fs.statSync(source).size>48000000) throw Error("Paket en fazla 48 MB olabilir.");
    const packet = JSON.parse(fs.readFileSync(source,"utf8"));
    console.log(install(packet,path.join(__dirname,"../content/living"),process.argv.includes("--apply")));
  } catch(error) { console.error(error.message); process.exitCode = 1; }
}
module.exports = {install};
