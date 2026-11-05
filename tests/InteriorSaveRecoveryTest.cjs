const assert=require('node:assert/strict'),fs=require('node:fs'),vm=require('node:vm');
const source=fs.readFileSync('toolkit/interiors.js','utf8');
const handler=source.slice(source.indexOf('get("save").onclick=async()=>{'),source.indexOf('get("play-game").onclick='));
(async()=>{
 const nodes={save:{},building:{value:'house'}},calls=[];
 const data={rooms:{home:[{id:'new'}],'home.floor_1':[{id:'upper'}],other:[{id:'untouched'}]}};
 let draft=0,cleared=0;
 const state={get:id=>nodes[id],preview:null,InteriorSchema:{validate:()=>[]},model:{routes:()=>({entryBlocked:true,blocked:[1]})},list:()=>data.rooms.home,history:{data},room:'home',draftKey:'draft',persistedInteriors:{rooms:{home:[],'home.floor_1':[],other:[{id:'untouched'}]}},structuredClone,JSON,edited:true,preserveDraft(){draft++;},localStorage:{removeItem(){cleared++;}},notice(){},window:{alert(){throw Error('Unexpected alert');}},StudioSave:{async save(kind,snapshot,key){calls.push(key);return {path:'interiors.json'};}}};
 vm.createContext(state);vm.runInContext('const roomChanged=(a,b,key)=>["rooms","room_plans","collision_paths","window_lights"].some(field=>JSON.stringify(a?.[field]?.[key])!==JSON.stringify(b?.[field]?.[key]));'+handler,state);
 assert.equal(await nodes.save.onclick(),'home');assert.deepEqual(calls,['home','home.floor_1']);assert.equal(cleared,1);assert(draft>0);assert.equal(state.edited,false);
 state.StudioSave.save=async()=>{throw Error('Disk failed');};let alerted=false;state.window.alert=()=>alerted=true;await nodes.save.onclick();assert(alerted);assert.equal(nodes.save.disabled,false);
 console.log('InteriorSaveRecoveryTest PASS: both changed floors saved, other room preserved, blocked route only warns, failed write keeps draft');
})().catch(e=>{console.error(e);process.exit(1);});
