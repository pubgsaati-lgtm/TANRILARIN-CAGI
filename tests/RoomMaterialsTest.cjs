const assert=require('node:assert/strict'),fs=require('node:fs'),os=require('node:os'),path=require('node:path');
const {scan}=require('../tools/studio-materials.cjs'),store=require('../tools/studio-persist.cjs');
function zip(name,data){const n=Buffer.from(name),crc=require('../toolkit/material-zip.js').crc32(data),h=Buffer.alloc(30),c=Buffer.alloc(46),e=Buffer.alloc(22);h.writeUInt32LE(0x04034b50);h.writeUInt32LE(crc,14);h.writeUInt32LE(data.length,18);h.writeUInt32LE(data.length,22);h.writeUInt16LE(n.length,26);c.writeUInt32LE(0x02014b50);c.writeUInt32LE(crc,16);c.writeUInt32LE(data.length,20);c.writeUInt32LE(data.length,24);c.writeUInt16LE(n.length,28);e.writeUInt32LE(0x06054b50);e.writeUInt16LE(1,8);e.writeUInt16LE(1,10);e.writeUInt32LE(c.length+n.length,12);e.writeUInt32LE(h.length+n.length+data.length,16);return Buffer.concat([h,n,data,c,n,e]);}
(async()=>{const root=fs.mkdtempSync(path.join(os.tmpdir(),'room-materials-'));try{
 fs.mkdirSync(path.join(root,'assets'),{recursive:true});
 const png=fs.readFileSync(path.join(__dirname,'../assets/visual/materials/imported_wood/roughness.png'));
 fs.writeFileSync(path.join(root,'assets/Wood.zip'),zip('Wood_Color.png',png));
 fs.writeFileSync(path.join(root,'assets/bad.zip'),Buffer.from('bad'));
 const result=await scan(root);assert.equal(result.entries.length,1);assert.equal(result.errors.length,1);
 const entry=result.entries[0],slot={material:entry.id,tile:160,angle:0,wetness:0,parallax:0,tint:'#ddaa88'};
 assert.ok(fs.existsSync(path.join(root,entry.maps.color.path.slice(6))));
 const doc={schema_version:1,library:{[entry.id]:{maps:entry.maps}},rooms:{'karakuyu.a':{floor:slot}}};
 let saved=store.save(root,'materials',doc,store.get(root,'materials').sha,'karakuyu.a');
 doc.rooms={'karakuyu.b':{wall:slot}};saved=store.save(root,'materials',doc,saved.sha,'karakuyu.b');
 assert.ok(store.get(root,'materials').document.rooms['karakuyu.a'].floor);
 doc.rooms={'karakuyu.b':{}};store.save(root,'materials',doc,saved.sha,'karakuyu.b');
 assert.deepEqual(store.get(root,'materials').document.rooms['karakuyu.b'],{});
 assert.equal((await scan(root)).entries[0].id,entry.id);
 console.log('RoomMaterialsTest PASS: scan, malformed ZIP isolation, stable import, room merge, reset');
 }finally{if(!path.resolve(root).startsWith(path.join(os.tmpdir(),'room-materials-')))throw Error('Invalid test directory');fs.rmSync(root,{recursive:true,force:true});}})().catch(e=>{console.error(e);process.exitCode=1});
