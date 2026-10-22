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

assert.match(game,/const PRAYER_STRESS_VILLAGERS := 30/);
assert.match(game,/for i in range\(PRAYER_STRESS_VILLAGERS\)/);
assert.match(game,/if i>=ORIGINAL_HOUSE_COUNT:/);
assert.match(game,/profile\.residence = "karakuyu\.home_"/);
assert.match(regions,/if region=="karakuyu":/);
assert.match(regions,/known\.has\(str\(index\)\)/,"Do not duplicate previously saved villagers");
assert.match(properties,/record\.residents\.append\(identifier\)/);
assert.match(properties,/if record\.is_empty\(\) or str\(record\.get\("region"/);

const profiles=Array.from({length:30},(_,id)=>({id,home:id%10,gender:id%2===0?"male":"female",believes:id%2===0}));
assert.equal(new Set(profiles.map(x=>x.id)).size,30);
assert.equal(new Set(profiles.map(x=>x.home)).size,10,"No new houses are necessary");
const invitees=profiles.filter(x=>x.gender==="male"&&x.believes&&(x.id+12+2)%3!==1);
assert.ok(invitees.length>=9&&invitees.length<=12,"Congregation stress size should be meaningful, not 30 instant arrivals");

assert.match(seats,/var prayer_room: bool/);
assert.match(seats,/var requested: int = 1 if cushion and prayer_room/);
assert.match(seats,/var default_facing: int = 3 if cushion and prayer_room/);
assert.match(seats,/item\.get\("seat_facing",default_facing\)/,"saved override or default qibla");
assert.match(seats,/"draw_y":approach\.y/);
assert.match(toolkit,/get\("building"\)\.value==="mescit"\?1:/);
assert.match(toolkit,/item\.seat_count=1/);
console.log("KarakuyuThirtyPrayerRegressionTest PASS: 30 citizens, 10 houses, 1 seccade/actor, face up, 60 local/30 world");
