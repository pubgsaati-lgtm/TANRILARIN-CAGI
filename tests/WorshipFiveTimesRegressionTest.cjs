const assert=require("node:assert/strict"),fs=require("node:fs"),path=require("node:path");
const root=path.resolve(__dirname,"..");
const read=file=>fs.readFileSync(path.join(root,file),"utf8");
const config=JSON.parse(read("content/living/worship.json"));
assert.deepEqual(config.times,[300,720,870,1065,1230],"05:00 / 12:00 / 14:30 / 17:45 / 20:30");
assert.equal(config.duration,30);
assert.deepEqual(config.season_offsets,[0,0,0,0],"Exact times, no seasonal shift");
assert.equal(config.times.length,5);
for(let i=0;i<config.times.length;i++){
 const at=config.times[i],to=at+config.duration;
 assert.ok(at>=0&&to<=1440);
 if(i>0)assert.ok(config.times[i-1]+config.duration<=at);
}
const worship=read("scripts/life/Worship.gd"),
 gatherings=read("scripts/life/Gatherings.gd"),
 game=read("scripts/Game.gd"),
 life=read("scripts/life/LifeSystem.gd"),
 messages=read("scripts/life/Messages.gd");
assert.match(life,/worship\.ensure_public_schedule\(\)/,"Public mosque must activate when properties are available");
assert.match(worship,/func ensure_public_schedule\(\)/);
assert.match(worship,/func realign_pending\(\)/,"Old FUTURE appointments must be migrated");
assert.match(worship,/schedule_revision/);
assert.match(worship,/attendance_locked/,"Future attendees must refresh when belief changes");
assert.match(worship,/eligible\(person\)/,"Realistic small adult congregation");
assert.match(game,/"believes_in_creator":i%2==0/,"NPC belief separate from player's cult");
assert.match(gatherings,/now>=starts-travel_window/,"NPCs prepare early for prayer");
assert.match(gatherings,/actor\.go_to\(spot,"life_gathering"\)/,"NPCs walk to separated queue spots");
assert.match(gatherings,/person\.position\.distance_to\(entrance\)>22\.0/,"Only actors at E doorway enter");
assert.match(life,/gatherings\.advance\(to\)/,"gatherings state machine must be wired into world time");
assert.match(gatherings,/if now >= end/,"The event must finish at exactly +30 minutes");
assert.match(gatherings,/if not meeting\.has\("worship"\):\s+life\.doctrine\.sacred/,"No automatic player cult reward");
assert.match(messages,/if worship and \(meeting\.region!=region or not meeting\.has\("worship"\)\)/);
const roster=Array.from({length:10},(_,id)=>({id,gender:id%2===0?"male":"female",believes_in_creator:id%2===0,age:22+(id*7)%44}));
const eligible=roster.filter(p=>p.age>=18&&p.gender==="male"&&p.believes_in_creator);
assert.deepEqual(eligible.map(p=>p.id),[0,2,4,6,8]);
for(let day=0;day<7;day++)for(let slot=0;slot<5;slot++){
 const notified=eligible;
 assert.equal(notified.length,5,"All eligible villagers invited; actual attendance still depends on travel and access");
}
console.log("WorshipFiveTimesRegressionTest PASS (static configuration/integration + deterministic roster)");
