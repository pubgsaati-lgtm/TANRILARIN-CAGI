const assert=require("node:assert/strict");
const fs=require("node:fs"),path=require("node:path");
const root=path.resolve(__dirname,"..");
const scripts=["scripts/life/WorldEditor.gd","scripts/life/Worship.gd","tests/WorshipScheduleGodotSmoke.gd"];
for(const script of scripts){
 const text=fs.readFileSync(path.join(root,script),"utf8");
 const lines=text.split(/\r?\n/);
 const bad=lines.map((line,i)=>/^ +\S/.test(line)?i+1:0).filter(Boolean);
 assert.deepEqual(bad,[],script+" must use consistent tab indentation; bad lines "+bad.join(", "));
 const mixed=lines.map((line,i)=>/^[ \t]*\t +\S/.test(line)?i+1:0).filter(Boolean);
 assert.deepEqual(mixed,[],script+" contains mixed tabs and spaces");
}
const bat=fs.readFileSync(path.join(root,"OYNA.bat"),"utf8");
assert.match(bat,/--headless --editor --path "%GAME_DIR%" --quit/);
assert.match(bat,/GODOT_DERLEME_KONTROL\.log/);
assert.match(bat,/:CODE_FAILED/);
assert.match(bat,/Get-Content -LiteralPath/,"Compiler failure must display actual error lines");
const editor=fs.readFileSync(path.join(root,"scripts/life/WorldEditor.gd"),"utf8");
assert.match(editor,/var identifier: String = str\(region\)\+"\.native_han"/,"Native Han property ID must be explicitly typed for Godot");
assert.doesNotMatch(editor,/var identifier := region\+"\.native_han"/,"Untyped dynamic inferred identifiers must not regress");
console.log("GodotBootParseAudit PASS: indentation and OYNA.bat preflight");
