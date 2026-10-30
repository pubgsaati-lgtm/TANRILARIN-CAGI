const assert=require('node:assert/strict'),vm=require('node:vm'),fs=require('node:fs');
const elements=new Map();let room='karakuyu.a',saved=[],draws=0;
class Element{
 constructor(){this.value='';this.children=[];this.style={};this.parentElement=this;}
 set id(id){elements.set(id,this);}set innerHTML(text){for(const [,id] of text.matchAll(/id="([^"]+)"/g)){const el=new Element();el.id=id;}}
 append(...args){this.children.push(...args);}insertBefore(){}replaceChildren(...args){this.children=args;}add(option){this.children.push(option);}
}
const get=id=>elements.get(id);const canvas=new Element();canvas.id='canvas';
const entry={maps:{color:{path:'res://assets/test/Color.png'}}};
const context={window:{addEventListener(){}},document:{getElementById:get,createElement:()=>new Element()},Option:class{constructor(text,value){this.value=value;this.text=text;}},structuredClone,Image:class{},StudioSave:{load:async()=>({schema_version:1,library:{wood:entry},rooms:{}}),scanMaterials:async()=>({entries:[],errors:[]}),save:async(kind,doc,id)=>saved.push({kind,doc:structuredClone(doc),id})}};
vm.runInNewContext(fs.readFileSync(require.resolve('../toolkit/room-materials.js'),'utf8'),context);
(async()=>{
 const ui=context.window.RoomMaterials;ui.init(()=>room,()=>draws++);await new Promise(r=>setImmediate(r));
 get('surface-floor').value='wood';get('floor-tile').value=96;get('floor-tint').value='#ddaa88';get('surface-floor').onchange();
 assert.equal(saved.length,0,'selection is preview only');assert.ok(draws>0);
 await ui.save(room);assert.equal(saved[0].doc.rooms[room].floor.tint,'#ddaa88');assert.equal(saved[0].doc.rooms[room].floor.tile,96);
 room='karakuyu.b';ui.draw({});get('surface-wall').value='wood';get('wall-tile').value=128;get('wall-tint').value='#ffffff';get('surface-wall').onchange();
 room='karakuyu.a';await ui.save(room);assert.equal(saved.length,1,'saving another room does not discard pending surface edits');
 room='karakuyu.b';await ui.save(room);assert.equal(saved[1].id,room);assert.deepEqual(Object.keys(saved[1].doc.rooms),[room]);
 console.log('RoomMaterialUiTest PASS: preview only, tint/scale, isolated room drafts and save');
})().catch(e=>{console.error(e);process.exitCode=1;});
