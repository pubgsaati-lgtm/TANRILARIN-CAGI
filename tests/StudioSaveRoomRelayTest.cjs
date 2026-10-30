// Prevent regression: StudioSave.save passes the active room and the HTTP
// server must forward it to studio-persist.save's 5th argument.
const assert=require("node:assert/strict");
const fs=require("node:fs");
const path=require("node:path");
const server=fs.readFileSync(path.join(__dirname,"../tools/asset-studio.cjs"),"utf8");
const client=fs.readFileSync(path.join(__dirname,"../toolkit/studio-save.js"),"utf8");
const editor=fs.readFileSync(path.join(__dirname,"../toolkit/interiors.js"),"utf8");
const storage=fs.readFileSync(path.join(__dirname,"../tools/studio-persist.cjs"),"utf8");
assert.match(client,/body:JSON\.stringify\(\{kind,document,room,baseline:session\.baseline\}\)/);
assert.match(editor,/StudioSave\.save\("interiors",snapshot,savingRoom\)/);
assert.match(server,/persist\.save\(root,data\.kind,data\.document,data\.baseline,data\.room\)/);
assert.match(storage,/function save\(root,kind,doc,baseline,selectedRoom=""/);
console.log("StudioSaveRoomRelayTest PASS");
