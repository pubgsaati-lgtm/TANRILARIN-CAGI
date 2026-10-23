// Node source-level safety checks. Godot/Windows acceptance remains separate.
const assert=require("node:assert/strict"),fs=require("node:fs"),path=require("node:path");
const read=name=>fs.readFileSync(path.join(__dirname,"..",name),"utf8");
const game=read("scripts/Game.gd"),world=read("scripts/World.gd"),
 park=read("scripts/life/VillagePark.gd"),zones=read("scripts/life/WorldZones.gd"),
 quick=read("scripts/life/QuickInteraction.gd"),dialogue=read("scripts/life/DialogueDirector.gd"),
 gather=read("scripts/life/Gatherings.gd"),page=read("scripts/life/LifePanel.gd"),
 worship=JSON.parse(read("content/living/worship.json"));
assert.match(game,/_advance_time\(delta \* 1\.0 \* speed_multiplier \*/,"slow default game clock");
assert.doesNotMatch(game,/_advance_time\(delta \* 3\.0 \* speed_multiplier \*/);
assert.match(game,/var seats: Array\[Vector2\] = world\.public_seats\(\)/);
assert.match(game,/world\.park_standing_spot\(i\)/,"overflow villagers have distinct waiting spots");
assert.match(world,/const PARK_CENTER := Vector2\(950,1040\)/);
assert.match(world,/func park_standing_spot\(identifier: int\) -> Vector2/);
assert.match(world,/func public_seats\(\) -> Array\[Vector2\]/);
assert.match(world,/if region_id!="karakuyu" and PARK_SEATS\.has\(at\): continue/,"no park benches imported into Sile");
assert.match(park,/VillageConversationGarden/,"dedicated nonblocking garden node");
assert.doesNotMatch(park,/StaticBody2D|CollisionShape2D/,"public garden may not silently block map navigation");
assert.match(zones,/if region=="karakuyu" and Rect2\(808,936,284,208\)\.grow\(76\.0\)\.has_point\(position\): return false/,"no immigrant home over park");
assert.match(quick,/var focus_actor: Node2D = null/);
assert.match(quick,/get_global_transform_with_canvas\(\)\.origin/,"NPC-aware UI docking");
assert.match(quick,/candidate\.intersects\(actor_footprint\)/);
assert.match(dialogue,/life\.quick\.focus_actor = person/);
assert.equal(worship.door_timeout_minutes,30,"door approach gets a realistic window");
assert.deepEqual([worship.travel_lead_minutes,worship.early_entry_minutes,worship.entry_interval_minutes],[90,30,2],"previous schedule preserved");
assert.match(gather,/func worship_entry_approach\(door: Vector2\) -> Vector2/);
assert.match(gather,/var leads: Array\[int\] = \[28,25,22,19,16\]/);
assert.match(page,/Cami durumu · çağrılan %d · içeri giren %d · sırada\/yolda %d · gelmeyen %d/);
console.log("VillageParkClockDialogueRegressionTest PASS (static guards, not a Godot runtime PASS)");
