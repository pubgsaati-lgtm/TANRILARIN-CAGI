const assert=require("node:assert/strict");
const fs=require("node:fs"),path=require("node:path");
const root=path.resolve(__dirname,"..");
const read=file=>fs.readFileSync(path.join(root,file),"utf8");
const schema=require("../toolkit/interior-schema.js");
const rug={
 id:"rugcami_01",asset:"res://assets/custom/cami_ic_mekan/objects/halimiz.png",
 x:640,y:420,width:300,height:130,angle:0,z:0,behavior:"decor",
 flip_x:false,flip_y:false,solid:false,layer:"floor",
 collision:{width:90,height:40},seatable:true,seat_count:4
};
const doc=item=>({schema_version:1,rooms:{"karakuyu.toolkit_cami":[item]}});
assert.deepEqual(schema.validate(doc(rug)),[],"four seat rug is valid");
const legacy={...rug};delete legacy.seat_count;
assert.deepEqual(schema.validate(doc(legacy)),[],"old carpets retain single seat behavior");
assert.ok(schema.validate(doc({...rug,seat_count:7})).length>0,"reject out-of-range capacity");
assert.ok(schema.validate(doc({...rug,seat_count:1.5})).length>0,"reject fractional capacity");
const seats=read("scripts/life/FurnitureSeats.gd"),gather=read("scripts/life/Gatherings.gd"),renderer=read("scripts/V07Home.gd"),editor=read("toolkit/interiors.js");
assert.match(seats,/for index in range\(count\)/,"more than one spot on carpet");
assert.match(seats,/if not occupants\.has\(key\) and key!=player_seat/,"exclusive seating");
assert.match(seats,/if overlaps: continue/,"no rug seat overlap");
assert.match(gather,/seat\.can_sit = true/,"worship guest seat selection");
assert.match(gather,/if not meeting\.has\("worship"\) and record\.get\("employment"/,"prayer breaks independent of cult status");
assert.match(renderer,/not guest\.get\("worship_seated",false\)/,"no fake chair on rugs");
assert.match(editor,/get\("auto-seats"\)\.onclick/,"one-click carpet setup in toolkit");
assert.match(editor,/get\("seat-count"\)\.onchange/,"editable per-carpet spots");
console.log("CamiSeatingSchemaTest PASS");
