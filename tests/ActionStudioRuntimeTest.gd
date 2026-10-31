extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var script=load("res://scripts/visual/ActionStudioRuntime.gd")
	if script==null: push_error("Action runtime missing"); quit(1); return
	script.settings_path="user://action-test.json"
	var config={"schema_version":1,"actors":{"founder":{"bindings":{"give":"pickup"},"props":{"give":{"asset":"res://assets/packs/dergah-kit/rahle.png","width":18,"height":24,"angle":0,"front":true,"anchors":{"0":{"0":[60,70],"10":[80,70]}}}}}},"rooms":{}}
	var file=FileAccess.open(script.settings_path,FileAccess.WRITE)
	file.store_string(JSON.stringify(config)); file.close()
	script.next_read=0
	assert(script.resolve("founder","give")=="pickup")
	assert(script.hand(config.actors.founder.props.give,0,5)==Vector2(70,70))
	assert(script.hand(config.actors.founder.props.give,1,5)==Vector2.INF)
	var animation=load("res://scripts/visual/SharedCharacterAnimation.gd").new()
	animation.actor="founder"
	animation.play("give")
	assert(animation.clip=="pickup")
	var sprite=Sprite2D.new()
	root.add_child(sprite)
	animation.apply(sprite)
	assert(sprite.has_node("StudioHeldProp"))
	animation.play("idle");animation.apply(sprite)
	assert(not sprite.get_node("StudioHeldProp").visible)
	sprite.free()
	print("ActionStudioRuntimeTest PASS")
	quit()
