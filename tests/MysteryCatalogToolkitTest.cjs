'use strict';
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const schema = require('../toolkit/mystery-catalog-schema.js');
const project = path.join(__dirname,'..');
const read = file => fs.readFileSync(path.join(project,file),'utf8');
const source = schema.parse(read('content/living/mystery_chapter.json'));
assert.deepEqual(schema.validate(source),[]);
assert.deepEqual(Object.fromEntries(Object.keys(schema.sections).map(k=>[k,source[k].length])),{dreams:6,regions:4,encounters:8,rituals:8});
const copy = () => JSON.parse(JSON.stringify(source));
function rejects(mutate, name) { const candidate=copy(); mutate(candidate); assert.ok(schema.validate(candidate).length,name); }
for (const value of [null,[],{},true,'text']) assert.ok(schema.validate(value).length);
for (const key of Object.keys(schema.sections)) {
  rejects(x=>x[key].pop(),key+' missing');
  rejects(x=>x[key].push(x[key][0]),key+' extra');
  rejects(x=>x[key][1].id=x[key][0].id,key+' duplicate ID');
  rejects(x=>x[key][0].id='changed',key+' unknown ID');
  rejects(x=>x[key][0].name='',key+' empty label');
}
rejects(x=>x.extra=true,'unknown root field');
rejects(x=>x.dreams[0].extra=true,'unknown record field');
rejects(x=>x.dreams[0].reward=1.5,'fractional reward');
rejects(x=>x.dreams[0].branch='unknown','invalid branch');
rejects(x=>x.regions[0].site='fairy','wrong exploration link');
rejects(x=>x.regions[0].clue='angel_mark','wrong clue link');
rejects(x=>x.regions[0].color='javascript:alert(1)','color');
rejects(x=>x.regions[0].rooms.pop(),'room count');
rejects(x=>x.regions[0].rooms[0].symbol='unknown','unknown symbol');
for (const obstacle of [[400,80,20,20],[40,100,20,20],[700,150,10,10],[100,100,-20,20],[100,100,NaN,20],[100,100,20,20,20],['100',100,20,20],[100,100,700,20]]) {
  rejects(x=>x.regions[0].rooms[0].obstacles=[obstacle],'invalid/blocked obstacle '+JSON.stringify(obstacle));
}
rejects(x=>x.encounters[0].region='barrow','encounter save location');
rejects(x=>x.encounters[0].room=1,'encounter save room');
rejects(x=>x.encounters[0].kind='script','unknown encounter kind');
rejects(x=>x.encounters[0].item='money','unsupported cost resource');
rejects(x=>x.rituals[0].region='spring','ritual save location');
for (const [key,min,max] of [['amount',1,10],['start',0,23],['end',0,23],['minutes',5,120],['max_fear',0,100],['knowledge',1,10]]) {
  for (const bad of [min-1,max+1,1.25,null,'5',NaN,Infinity]) rejects(x=>x.rituals[0][key]=bad,key+' invalid '+String(bad));
  for (const good of [min,max]) { const c=copy(); c.rituals[0][key]=good; assert.deepEqual(schema.validate(c),[],key+' inclusive bound'); }
}
const allDay=copy();allDay.rituals[0].start=0;allDay.rituals[0].end=0;
assert.deepEqual(schema.validate(allDay),[],'equal hours means all day');
const editor=schema.createEditor();
assert.throws(()=>editor.export(),'uninitialized export');
editor.import('\uFEFF'+JSON.stringify(source));
const original=editor.export();
assert.throws(()=>editor.import('{bad JSON'));
assert.equal(editor.export(),original,'invalid import is atomic');
assert.throws(()=>editor.import(JSON.stringify({...source,unexpected:1})));
assert.equal(editor.export(),original,'schema failure preserves catalog');
assert.throws(()=>editor.import(' '.repeat(schema.maxBytes+1)));
const exposed=editor.current; exposed.dreams[0].name='mutated';
assert.equal(editor.export(),original,'current getter cannot mutate draft');
const rows=editor.rows('dreams');rows[0].name='Changed dream';
editor.update('dreams',0,JSON.stringify(rows[0]));
assert.equal(editor.current.dreams[0].name,'Changed dream');
assert.deepEqual(editor.current.regions,source.regions,'record editing preserves other sections');
const changed=editor.export();rows[0].id='bad';
assert.throws(()=>editor.update('dreams',0,JSON.stringify(rows[0])));
assert.equal(editor.export(),changed,'bad record update is atomic');
assert.throws(()=>editor.update('__proto__',0,'{}'));
assert.deepEqual(schema.parse(changed),editor.current,'export imports losslessly');
assert.ok(read('toolkit/index.html').includes('mystery-catalog.html'),'main navigation link');
assert.ok(read('toolkit/mystery.html').includes('mystery-catalog.html'),'scalar settings link');
// Exercise the browser controller with shipped data, including unsaved navigation.
const nodes=new Map();
class Node {
  constructor(){this.value='';this.disabled=false;this.children=[];this.events={};this.textContent='';}
  addEventListener(name,fn){this.events[name]=fn;}
  append(child){this.children.push(child);if(!this.value&&child.value)this.value=child.value;}
  replaceChildren(){this.children=[];this.value='';}
  click(){this.clicked=true;}
}
const document={getElementById(id){if(!nodes.has(id))nodes.set(id,new Node());return nodes.get(id);},createElement(){return new Node();}};
let downloaded='';
const context=vm.createContext({document,MysteryCatalog:schema,TextEncoder,Blob,fetch:async()=>({ok:true,text:async()=>JSON.stringify(source)}),URL:{createObjectURL(){downloaded='yes';return 'blob:test';},revokeObjectURL(){}},setTimeout:fn=>fn()});
vm.runInContext(read('toolkit/mystery-catalog.js'),context);
(async()=>{
  await new Promise(resolve=>setImmediate(resolve));
  assert.equal(nodes.get('catalog-export').disabled,false,'valid auto load enables export');
  const record=nodes.get('record');const before=record.value;
  record.value='{broken';nodes.get('record').events.input();
  assert.equal(nodes.get('catalog-export').disabled,true,'unsaved text cannot be exported');
  nodes.get('category').value='rituals';nodes.get('category').events.change();
  assert.equal(nodes.get('category').value,'dreams','dirty navigation stays put');
  assert.equal(record.value,'{broken','dirty text preserved');
  nodes.get('catalog-apply').events.click();
  assert.match(nodes.get('notice').textContent,/korundu/,'failed edit clearly reported');
  nodes.get('catalog-revert').events.click();assert.equal(record.value,before);
  nodes.get('catalog-export').events.click();assert.equal(downloaded,'yes');
  console.log('MysteryCatalogToolkitTest PASS: catalog shape, stable identities, references, costs, obstacles, atomic edits, import/export and browser dirty-state protection');
})().catch(error=>{console.error(error);process.exitCode=1;});
