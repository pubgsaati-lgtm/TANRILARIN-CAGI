extends SceneTree
const Visual = preload("res://scripts/life/ActionVisual.gd")

func _initialize() -> void:
	for facing in range(4):
		var first: Dictionary = Visual.work_tool("Oduncu",0.1,facing)
		var next: Dictionary = Visual.work_tool("Oduncu",0.5,facing)
		assert(first.grip==next.grip,"The tool pivots in the hand; the hand must not orbit the chest")
		assert(first.angle!=next.angle,"The held tool must perform a work stroke")
		assert(first.grip.y < -15 and first.grip.y > -35)
	assert(Visual.work_tool("Çiftçi",0,0).kind=="hoe")
	assert(Visual.work_tool("Madenci",0,0).kind=="pick")
	assert(Visual.work_tool("Demirci",0,0).kind=="hammer")
	assert(Visual.work_tool("Balıkçı",0,0).kind=="rod")
	assert(Visual.work_tool("Tüccar",0,0).is_empty(),"Do not give every profession a hammer and table")
	for kind in ["axe","hoe","hammer","pick","rod","bow"]:
		var asset: Dictionary = preload("res://scripts/HeldWorkTool.gd").asset(kind)
		assert(asset.texture.get_width()>0 and asset.texture.get_height()>0)
		assert(Rect2(Vector2.ZERO,asset.size).has_point(asset.grip),"Grip must stay inside the actual painted tool")
		assert(asset.size.y<=40,"Fallback tools must fit the character scale")
	print("WORK_OVERLAY_REGRESSION_PASS: fixed grips and profession tools")
	quit()
