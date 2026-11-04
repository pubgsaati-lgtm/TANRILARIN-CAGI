extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
 var studio=load("res://scripts/visual/ActionStudioRuntime.gd")
 studio.settings_path="user://variants.json"
 var config={"schema_version":1,"actors":{"founder":{"bindings":{},"props":{},"variants":{"chair_idle":[{"clip":"chair_idle","speed":1,"duration":50,"mode":"loop"},{"clip":"floor_idle","speed":2,"duration":50,"mode":"hold"}]}}},"rooms":{}}
 var file=FileAccess.open(studio.settings_path,FileAccess.WRITE)
 file.store_string(JSON.stringify(config));file.close();studio.next_read=0
 var a=load("res://scripts/visual/SharedCharacterAnimation.gd").new()
 a.actor="founder";a.selection_seed=1;a.play("chair_idle")
 assert(a.clip=="floor_idle")
 a.elapsed=10;a.play("chair_idle");assert(a.elapsed==10,"same eylem must not reset")
 assert(studio.variant_duration(a.selected_variant,{"duration":2})==50)
 assert(studio.variant_frame({"speed":1,"mode":"loop"},{"duration":2,"frames":20},3)==10)
 assert(studio.variant_frame({"speed":2,"mode":"hold"},{"duration":2,"frames":20},3)==19)
 assert(studio.resolve("founder","tea_carry")=="carry_walk")
 var b=load("res://scripts/visual/FounderAnimation.gd").new()
 b.selection_seed=0;b.sit(false);assert(b.clip=="chair_idle")
 b.step(0.5,false);assert(b.selected_variant.duration==50)
 a.play("idle");assert(a.selected_variant.is_empty())
 print("AnimationVariantRuntimeTest PASS")
 quit()
