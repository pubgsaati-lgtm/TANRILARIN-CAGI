const assert=require('node:assert/strict'),fs=require('node:fs'),vm=require('node:vm');
const source=fs.readFileSync('toolkit/interiors.js','utf8');
const handler=source.slice(source.indexOf('get("collision-tool").onchange='),source.indexOf('get("collision-view").onchange=draw;'));
for(const preview of [null,[]]){
 const nodes={'collision-tool':{value:'draw'},'collision-view':{},'warp-mode':{}};
 const state={get:id=>nodes[id],seatMode:'draw',warpMode:true,lightPlacement:true,seatDrag:{},lightDrag:{},preview,room:'house.floor_1',draw(){},notice(text){state.message=text;}};
 state.seatTool=()=>{state.seatMode='off';nodes['collision-tool'].value='off';};
 vm.createContext(state);vm.runInContext(handler,state);nodes['collision-tool'].onchange();
 assert.equal(nodes['collision-tool'].value,'draw');assert.equal(state.seatMode,'off');assert.equal(state.lightPlacement,false);assert.equal(state.warpMode,false);assert.equal(nodes['collision-view'].checked,true);
 assert(state.message.includes(preview?'Önizleme':'house.floor_1'));
}
console.log('CollisionToolModeTest PASS: seat/light/warp released; requested drawing retained; preview explained');
