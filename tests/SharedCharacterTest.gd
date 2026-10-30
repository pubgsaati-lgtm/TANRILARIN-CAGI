extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	if not FileAccess.file_exists("res://scripts/visual/SharedCharacterAnimation.gd"):
		push_error("Shared character animation library missing"); quit(1); return
	var animation = load("res://scripts/visual/SharedCharacterAnimation.gd")
	assert(animation.actor_for({"age":64,"gender":"male"})=="elder")
	assert(animation.actor_for({"age":64,"gender":"female"})=="","do not replace female identities with old man")
	assert(animation.choose({"age":64},true,false)=="elder_walk")
	assert(animation.choose({"age":64,"life_statuses":{"wound":{}}},true,false)=="injured_walk")
	assert(animation.choose({"life_statuses":{"grief":{}}},true,false)=="sad_walk")
	assert(animation.choose({"age":30},true,false)=="walk")
	var actor = animation.new()
	actor.actor="elder"
	actor.update({"age":64},0.2,Vector2(4,-4),false)
	assert(actor.facing==6 and actor.clip=="elder_walk")
	actor.update({"age":64},0.2,Vector2.ZERO,false,true,true)
	assert(actor.clip=="floor_idle")
	actor.update({},0.1,Vector2.ZERO,false,false)
	actor.react("shove")
	actor.update({},0.1,Vector2.ZERO,false)
	assert(actor.clip=="shove")
	for model in ["elder","founder"]:
		for key in ["elder_walk","injured_walk","sad_walk","shove","chair_idle","floor_idle"]:
			var info: Dictionary = animation.info(model,key)
			assert(not info.is_empty(),model+":"+key)
			var texture: Texture2D = animation.texture(model,key)
			assert(texture!=null and texture.get_width()==128*int(info.frames) and texture.get_height()==1024)
	print("SharedCharacterTest PASS")
	quit()
