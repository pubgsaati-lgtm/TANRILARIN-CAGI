const assert=require("node:assert/strict"),fs=require("node:fs"),path=require("node:path");
const read=f=>fs.readFileSync(path.join(__dirname,"..",f),"utf8");
const game=read("scripts/Game.gd"),regions=read("scripts/life/Regions.gd"),population=read("scripts/life/Population.gd"),
 gathering=read("scripts/life/Gatherings.gd"),villager=read("scripts/Villager.gd");
assert.match(game,/const PRAYER_STRESS_VILLAGERS := 10/,"only the original villagers spawn");
assert.match(regions,/var desired_population: int = 10 if region=="karakuyu"/);
assert.doesNotMatch(regions,/for index in range\(10,mini\(30,templates\.size\(\)\)\)/,"no more synthetic citizens");
assert.match(regions,/static func is_stress_only\(record: Dictionary, region: String\)/);
assert.match(regions,/saved\.stress_test_archive = archive/,"archive full former stress records");
assert.match(regions,/if person is Dictionary and int\(person\.get\("id",-1\)\)>=10 and not is_stress_only\(person,region\):/,"real migrants cannot be removed when sequential save IDs are required");
assert.match(regions,/archive_stress_region\(region\)/);
assert.match(game,/life\.regions\.archive_stress_region\(str\(life_state\.data\.region_id\)\)/,"archive after second restore");
assert.match(game,/archived_v03_residents\.append\(d\.duplicate\(true\)\)/,"standalone saves preserve removed NPCs");
assert.match(regions,/old_region\.get\("stress_test_archive",\[\]\)\.duplicate\(true\)/,"archive survives region recapture");
assert.match(regions,/old_region\.get\("stress_property_links",\{\}\)\.duplicate\(true\)/,"archived house membership snapshots survive saves");
assert.match(regions,/old_region\.get\("stress_household_links",\{\}\)\.duplicate\(true\)/,"archived household snapshots survive saves");
assert.match(regions,/property\.residents = updated/,"former test inhabitants no longer occupy live beds");
assert.match(regions,/not property\.get\("owners",\[\]\)\.has\(int\(identifier\)\)/,"do not remove property owners");
assert.match(gathering,/func retire_archived_worship_ids\(meeting: Dictionary\)/,"saved worship queues must drop archived test guests");
assert.match(gathering,/meeting\.stress_guest_archive = backup/,"old worship attendance remains reversible");

assert.match(population,/const MIGRATION_PAUSED := false/,"controlled migration trial is enabled by the user");
assert.match(population,/func _find_residential_plot\(region: String\)/,"migration still requires authored Living plots");
assert.match(population,/func invite\([\s\S]*?if MIGRATION_PAUSED: return result\(false/);
assert.match(population,/func admit\([\s\S]*?if MIGRATION_PAUSED: return result\(false/);
assert.match(population,/func advance\(now: float\) -> void:\s+# Do not expire, settle or generate migrants during the pause\.\s+if MIGRATION_PAUSED: return/);

assert.match(gathering,/func worship_meeting_destination\(region: String, ordinal: int\) -> Vector2/);
assert.match(gathering,/life\.zones\.bounds\(region,"meeting"\)/,"actual authored meeting area");
assert.match(gathering,/func worship_send_to_meeting\(person, region: String, ordinal: int\)/);
assert.match(gathering,/person\.data\.worship_final_mode = "work" if to_work else "home"/);
assert.match(gathering,/person\.go_to\(worship_meeting_destination\(region,ordinal\),"worship_to_meeting"\)/,"one real on-foot waypoint before returning");
assert.match(gathering,/actor\.position = doorway/,"outdoor handoff starts at E");
assert.match(gathering,/worship_send_to_meeting\(actor,str\(meeting\.region\),ordinal\)/);
assert.match(villager,/if move_mode == "worship_to_meeting":[\s\S]*?go_to\(onward,onward_mode if onward_mode in \["home","work"\] else "home"\)/,"only on meeting arrival follow home/work");
assert.match(game,/if npc\.move_mode=="worship_to_meeting": continue/,"hourly routines cannot override intermediate leg");
assert.match(gathering,/if meeting\.has\("worship"\) and now>=starts and not meeting\.get\("entry_closed",false\):/);
assert.match(gathering,/meeting\.entry_closed = true/);
assert.match(gathering,/meeting\.decisions\[key\] = "İbadet başladı; geç kaldım\."/);
assert.match(gathering,/worship_cooldown_until = state\.now\(\)\+10\.0/);

function stressOnly(r,region="karakuyu"){
 const id=r.id,home=id%10;
 return region==="karakuyu"&&id>=10&&id<30&&(r.uid===undefined||r.uid===""||r.uid==="karakuyu:"+id)
 &&r.residence==="karakuyu.home_"+home&&r.household_id==="karakuyu.family_"+Math.floor(home/2)&&r.home_id===home;
}
const original={id:2,uid:"karakuyu:2",residence:"karakuyu.home_2",household_id:"karakuyu.family_1",home_id:2};
const stress={...original,id:12,uid:"karakuyu:12"};
const settler={...stress,household_id:"karakuyu.family_new_12"};
assert.equal(stressOnly(stress),true);
const noUid={...stress};delete noUid.uid;
assert.equal(stressOnly(noUid),true,"the first 30-NPC stress version did not assign uid");
assert.equal(stressOnly(original),false);
assert.equal(stressOnly(settler),false,"legitimate migrants cannot be classified as stress NPCs");
assert.equal(stressOnly(stress,"sile"),false);
const chooseReturn=(hour,employment)=>hour>=8&&hour<17&&employment==="employed"?"work":"home";
assert.deepEqual([[5,"employed"],[12,"employed"],[17,"employed"],[20,"unemployed"]].map(v=>chooseReturn(...v)),["home","work","home","home"]);
console.log("VillageReturnAfterWorshipRegressionTest PASS: original 10, reversible archive, migration pause, meeting-to-work/home, closed late entry");
