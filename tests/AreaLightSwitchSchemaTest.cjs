const assert=require('node:assert/strict');
const schema=require('../toolkit/interior-schema.js');
const item={id:'switch',asset:'res://assets/switch.png',behavior:'light_switch',x:400,y:200,width:30,height:30,angle:0,z:0,flip_x:false,flip_y:false,solid:false,collision:{width:20,height:20},switch_area:{x:100,y:100,width:200,height:200}};
const doc={schema_version:1,rooms:{home:[item]}};
assert.deepEqual(schema.validate(doc),[]);
item.switch_area.width=-1;assert(schema.validate(doc).length);
item.switch_area.width=200;item.switchable='yes';assert(schema.validate(doc).length);
console.log('AreaLightSwitchSchemaTest PASS');
