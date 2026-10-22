const assert=require("node:assert/strict");
const schema=require("../toolkit/interior-schema.js");
const sofa={id:"sofa",asset:"res://assets/test/couch.png",x:600,y:400,width:160,height:90,z:0,angle:0,
  layer:"object",behavior:"seat",flip_x:false,flip_y:false,solid:true,seatable:true,
  collision:{width:140,height:55}};
const doc=obj=>({schema_version:1,rooms:{"karakuyu.test_room":[obj]}});
assert.deepEqual(schema.validate(doc(sofa)),[],"legacy sofas must remain valid");
const seat={x:17,y:-9,width:28,height:18};
assert.deepEqual(schema.validate(doc({...sofa,seat_boxes:[seat]})),[],"precise box must validate");
assert.deepEqual(schema.validate(doc({...sofa,seat_boxes:[]})),[],"empty manual box list must be valid (no seats)");
assert.deepEqual(schema.validate(doc({...sofa,seat_boxes:Array.from({length:6},()=>({...seat}))})),[],"six boxes allowed");
for(const boxes of [
 Array.from({length:7},()=>({...seat})),
 [{...seat,x:78,width:20}],
 [{...seat,y:-43,height:12}],
 [{...seat,width:2}],
 [{...seat,height:NaN}],
 [{...seat,x:"17"}],
 [null],
 {one:seat}
]) assert.ok(schema.validate(doc({...sofa,seat_boxes:boxes})).length>0,"invalid box must be rejected");
console.log("ManualSeatBoxSchemaTest PASS: 6 boxes, local bounds, old records, invalid input rejected");
