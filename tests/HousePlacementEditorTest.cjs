const assert=require('node:assert/strict'),fs=require('node:fs'),path=require('node:path'),vm=require('node:vm');
const root=path.resolve(__dirname,'..');
const model=require('../toolkit/map-model.js'),studio=require('../toolkit/studio-model.js'),paint=require('../toolkit/collision-paint.js');
const native=JSON.parse(fs.readFileSync(path.join(root,'content/living/native-world-buildings.json'),'utf8'));
const anchors=JSON.parse(fs.readFileSync(path.join(root,'assets/visual/buildings/anchors.json'),'utf8'));
const clone=x=>JSON.parse(JSON.stringify(x));
const empty={schema_version:1,regions:{karakuyu:[],sile:[]}},world={regions:{karakuyu:{homes:[],npcs:[]},sile:{homes:[],npcs:[]}}},zones={regions:{karakuyu:{},sile:{}}};
const nodes=new Map(),drawn=[];let saved=null;
const context=new Proxy({fillText:value=>drawn.push(String(value))},{get:(target,key)=>target[key]||(()=>{}),set:(target,key,value)=>(target[key]=value,true)});
class Element{
 constructor(id){this.id=id;this.value=({'map-region':'karakuyu','map-tool':'select','map-grid':'16','map-roads':'legacy','map-collision-tool':'off','map-collision-width':'4'})[id]||'';this.checked=false;this.options=[];this.style={};this.tagName='DIV';this.textContent='';this.hidden=false;}
 getContext(){return context;}getBoundingClientRect(){return {left:0,top:0,width:1248,height:832};}
 setPointerCapture(){}replaceChildren(...options){this.options=options;}add(x){this.options.push(x);}append(){}click(){this.onclick?.();}
}
const get=id=>{if(!nodes.has(id))nodes.set(id,new Element(id));return nodes.get(id)};
const document={getElementById:get,createElement:tag=>new Element(tag),createTextNode:text=>({textContent:text})};
const Option=function(text,value){this.text=text;this.value=value;};
class Image{constructor(){this.complete=true;this.naturalWidth=474;this.naturalHeight=459;}set src(value){this._src=value;}}
const warnings=[],handlers={};
const window={addEventListener:(name,callback)=>{handlers[name]=callback;},alert:message=>warnings.push(message)};
const fetch=async url=>({ok:true,json:async()=>url.includes('ready_buildings')?JSON.parse(fs.readFileSync(path.join(root,'content/living/ready_buildings.json'),'utf8')):url.includes('native-world')?clone(native):url.includes('anchors.json')?clone(anchors):url.includes('world.json')?clone(world):url.includes('zones.json')?clone(zones):url.includes('asset-index')?[]:{}});
const StudioSave={load:async()=>clone(empty),save:async(kind,value)=>{saved=clone(value);return {path:'content/living/maplayout.json'}}};
const ToolkitEditor={setDocuments(){},getDocuments(){return clone({maplayout:empty,world,zones})}};
const code=fs.readFileSync(path.join(root,'toolkit/map-ui.js'),'utf8');
vm.runInNewContext(code,{BuildingPresets:require("../toolkit/building-presets.js"),document,window,Image,Option,StudioSave,StudioModel:studio,MapModel:model,CollisionPaint:paint,ToolkitEditor,LivingSchema:{defaults:{zones}},crypto:{randomUUID:()=>String(Date.now())},structuredClone:clone,fetch,console,Date,Math});
(async()=>{
 await new Promise(resolve=>setImmediate(resolve));
 const choose=id=>{get('map-selection').value=id;get('map-selection').onchange();};
 get('map-ready-preset').value='dergah';get('map-ready-preset').onchange();
 assert.equal(get('map-ready-owner').disabled,true);
 assert.equal(get('map-ready-owner').options[0].text,'Oyuncu / Kurucu');
 get('map-ready-preset').value='tailor';get('map-ready-preset').onchange();
 assert.equal(get('map-ready-owner').disabled,false);
 assert.equal(get('map-all-rooms').options.length,18,'all original and NPC house rooms must be selectable');
 choose('native.legacy_0');
 assert.equal(get('map-open-room').href,'interiors.html?room=karakuyu.native_legacy_0');
 get('map-x').value='680';get('map-x').onchange();
 assert.deepEqual(window.ToolkitMapSnapshot().maplayout.native_positions.karakuyu.legacy_0,[688,512],'grid rounds native house placement');
 choose('native.legacy_2');
 assert.equal(get('map-x').disabled,true,'quest-linked Han must not move without full integration');
 choose('home.0');
 get('map-x').value='620';get('map-x').onchange();
 assert.deepEqual(window.ToolkitMapSnapshot().maplayout.home_positions.karakuyu['0'],[624,720]);
 get('map-save').click();await new Promise(resolve=>setImmediate(resolve));
 assert.deepEqual(model.validate(saved),[],'saved layout retains schema');
 assert.deepEqual(saved.native_positions.karakuyu.legacy_0,[688,512]);
 assert.deepEqual(saved.home_positions.karakuyu['0'],[624,720]);
 get('map-reset-building').click();
 assert.equal(window.ToolkitMapSnapshot().maplayout.home_positions.karakuyu['0'],undefined,'reset does not delete home or its owner');
 get('map-undo').click();
 assert.deepEqual(window.ToolkitMapSnapshot().maplayout.home_positions.karakuyu['0'],[624,720]);
 assert.equal(saved.regions.karakuyu.length,0,'moves never clone properties/buildings');
 choose('decor.bench.0');
 get('map-delete').click();
 assert.equal(window.ToolkitMapSnapshot().maplayout.visual_overrides.karakuyu['decor.bench.0'].hidden,true,'Delete removes built-in bench');
 get('map-undo').click();
 assert.equal(window.ToolkitMapSnapshot().maplayout.visual_overrides?.karakuyu?.['decor.bench.0'],undefined,'undo restores bench');
 get('map-redo').click();
 choose('decor.market.1');get('map-delete').click();
 assert.equal(window.ToolkitMapSnapshot().maplayout.visual_overrides.karakuyu['decor.market.1'].hidden,true,'market display removable');
 const before=clone(window.ToolkitMapSnapshot());
 for(const id of ['home.0','native.legacy_2','decor.stage','decor.well','decor.watermill']){choose(id);get('map-delete').click();}
 assert.equal(warnings.length,5,'protected selections display explicit warnings');
 assert.deepEqual(window.ToolkitMapSnapshot(),before,'warnings do not alter document');
 choose('decor.lantern.0');
 handlers.keydown({key:'Delete',target:{tagName:'INPUT'},preventDefault(){}});
 assert.deepEqual(window.ToolkitMapSnapshot(),before,'typing Delete never edits map');
 handlers.keydown({key:'Delete',target:{tagName:'CANVAS'},preventDefault(){}});
 assert.equal(window.ToolkitMapSnapshot().maplayout.visual_overrides.karakuyu['decor.lantern.0'].hidden,true);
 get('map-save').click();await new Promise(resolve=>setImmediate(resolve));
 assert.deepEqual(model.validate(saved),[],'deleted decor persists in valid document');
 get('map-toggle-visibility').click();
 assert.equal(window.ToolkitMapSnapshot().maplayout.visual_overrides.karakuyu['decor.lantern.0'],undefined,'restore removes tombstone');
 get('map-preview').click();
 choose('decor.bench.1');get('map-delete').click();
 assert.equal(window.ToolkitMapSnapshot().maplayout.visual_overrides.karakuyu['decor.bench.1'],undefined,'preview cannot delete');
 get('map-preview').click();
 get('map-region').value='sile';get('map-region').onchange();
 assert.equal(get('map-selection').options.some(option=>option.value==='decor.bench.0'),false,'Karakuyu park bench absent in Sile');
 choose('decor.bench.2');get('map-delete').click();
 assert.equal(window.ToolkitMapSnapshot().maplayout.visual_overrides.sile['decor.bench.2'].hidden,true,'region-local removal');
 assert.equal(window.ToolkitMapSnapshot().maplayout.visual_overrides.karakuyu['decor.bench.2'],undefined,'other village unchanged');
 console.log('HousePlacementEditorTest PASS');
})().catch(err=>{console.error(err);process.exitCode=1});
