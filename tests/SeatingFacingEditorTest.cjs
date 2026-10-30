const assert=require("node:assert/strict");
const fs=require("node:fs"),path=require("node:path");
const root=path.resolve(__dirname,"..");
const read=file=>fs.readFileSync(path.join(root,file),"utf8");
const schema=require("../toolkit/interior-schema.js");
const rug={
 id:"rug0",asset:"res://assets/test/rug.png",x:600,y:380,width:70,height:90,angle:0,z:0,
 flip_x:false,flip_y:false,solid:false,seatable:true,seat_count:1,
 behavior:"decor",layer:"floor",collision:{width:70,height:90}
};
const doc=item=>({schema_version:1,rooms:{"karakuyu.toolkit_cami":[item]}});
assert.deepEqual(schema.validate(doc(rug)),[],"legacy rugs without direction must remain valid");
for(const face of [0,1,2,3,4,5,6,7])assert.deepEqual(schema.validate(doc({...rug,seat_facing:face})),[],"all four sprite directions valid");
for(const face of [-1,8,"3",1.5,null])assert.ok(schema.validate(doc({...rug,seat_facing:face})).length,"invalid seat facing must be rejected");
const editor=read("toolkit/interiors.js");
const markup=read("toolkit/interiors.html");
const godot=read("scripts/life/FurnitureSeats.gd");
const imported=read("scripts/life/InteriorObjects.gd");
assert.match(markup,/id="seat-facing"/);
assert.match(markup,/id="all-prayer-facing"/);
assert.match(editor,/get\("seat-facing"\)\.onchange/,"single seat direction wired");
assert.match(editor,/delete item\.seat_facing/,"auto keeps old default");
assert.match(editor,/get\("all-prayer-facing"\)\.onclick/,"bulk qibla direction wired");
assert.match(editor,/const arrows=\["↓","←","→","↑","↘","↙","↗","↖"\]/,"preview points show direction");
assert.match(godot,/var default_facing: int = 3 if cushion and prayer_room/);
assert.match(godot,/item\.get\("seat_facing",default_facing\)/);
assert.match(imported,/item\.has\("seat_facing"\)/,"Godot saves validated directions");
console.log("SeatingFacingEditorTest PASS: old rooms, eight directions, invalid values, preview, Godot wiring");
