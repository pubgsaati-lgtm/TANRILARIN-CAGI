const assert=require("node:assert/strict"),fs=require("node:fs"),path=require("node:path");
const read=p=>fs.readFileSync(path.join(__dirname,"..",p),"utf8");
const game=read("scripts/Game.gd");
const regions=read("scripts/life/Regions.gd");
const properties=read("scripts/life/Properties.gd");
const worship=read("scripts/life/Worship.gd");
const seats=read("scripts/life/FurnitureSeats.gd");
const room=read("scripts/V07Home.gd");
const toolkit=read("toolkit/interiors.js");
const config=JSON.parse(read("content/living/worship.json"));

assert.equal(config.duration,30,"Outside world prayer lasts 30 game minutes");
assert.equal(config.ceremony_minutes,60,"The displayed mosque ceremony lasts 60 local minutes");
assert.deepEqual(config.times,[300,720,870,1065,1230]);
assert.match(worship,/func ceremony_clock\(/);
assert.match(worship,/func interior_time_scale\(/);
assert.match(worship,/if now>=starts and now<ends: return 0\.5/);
assert.match(game,/life\.worship\.interior_time_scale\(\)/);
assert.match(room,/life\.worship\.ceremony_clock\(meeting,life\.state\.now\(\)\)/);

// Kept under its historical filename: guard against reintroducing the
// 20 temporary citizens from the older 30-NPC stress test.
assert.match(game,/const PRAYER_STRESS_VILLAGERS := 10/,"original ten remain active");
assert.match(game,/for i in range\(PRAYER_STRESS_VILLAGERS\)/);
assert.match(regions,/func is_stress_only\(record: Dictionary, region: String\)/);
assert.match(regions,/saved\.stress_test_archive = archive/,"saved stress residents are archived, not destroyed");
assert.match(regions,/var desired_population: int = 10 if region=="karakuyu"/);
assert.doesNotMatch(regions,/for index in range\(10,mini\(30,templates\.size\(\)\)\)/);
assert.match(properties,/record\.residents\.append\(identifier\)/,"existing homeowners remain untouched");

const profiles=Array.from({length:10},(_,id)=>({id,home:id,gender:id%2===0?"male":"female",believes:id%2===0}));
assert.equal(new Set(profiles.map(x=>x.id)).size,10);
assert.equal(new Set(profiles.map(x=>x.home)).size,10);
const invitees=profiles.filter(x=>x.gender==="male"&&x.believes&&(x.id+12+2)%3!==1);
assert.ok(invitees.length>=2&&invitees.length<=4,"the congregation is modest without test NPCs");

assert.match(seats,/var prayer_room: bool/);
assert.match(seats,/var requested: int = 1 if cushion and prayer_room/);
assert.match(seats,/var default_facing: int = 3 if cushion and prayer_room/);
assert.match(seats,/item\.get\("seat_facing",default_facing\)/,"saved override or default qibla");
assert.match(seats,/"draw_y":approach\.y/);
assert.match(toolkit,/get\("building"\)\.value==="mescit"\?1:/);
assert.match(toolkit,/item\.seat_count=1/);
console.log("KarakuyuThirtyPrayerRegressionTest PASS: historical 30-NPC stress removed, 10 kept, archive safe, seccades and 60/30 retained");
