extends SceneTree
## Render the production GraveVisual/ZoneVisual paths, retaining their dependencies.
const GRAVES = preload("res://scripts/life/GraveVisual.gd")
const ZONE = preload("res://scripts/life/ZoneVisual.gd")
const WALL = preload("res://assets/visual/village/cemetery_perimeter.png")
const STONE = preload("res://assets/visual/village/gravestone.png")
const SHEEP = preload("res://assets/visual/village/sheep.png")

class ZoneFixture extends RefCounted:
	var cemetery := Rect2(30,65,420,250)
	func bounds(_region: String, kind: String) -> Rect2:
		return cemetery if kind == "cemetery" else Rect2(35,350,300,200)
	func remaining(_region: String, _kind: String) -> int:
		return 8

class PowerFixture extends RefCounted:
	var deaths: Dictionary = {}
	func data() -> Dictionary:
		return {"deaths":deaths}

class BurialFixture extends RefCounted:
	func position_for(record: Dictionary) -> Vector2:
		return Vector2(record.grave_x,record.grave_y)

class LifeFixture extends RefCounted:
	var zones := ZoneFixture.new()
	var powers := PowerFixture.new()
	var burials := BurialFixture.new()
	var state := {"data":{"region_id":"karakuyu"}}
	var game := {"player":{"position":Vector2(-1000,-1000)}}

class Backdrop extends Node2D:
	func _draw() -> void:
		draw_rect(Rect2(0,0,960,620),Color("505a35"))
		draw_string(ThemeDB.fallback_font,Vector2(35,30),"Production GraveVisual: empty / three burials",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("f1dfb3"))
		draw_string(ThemeDB.fallback_font,Vector2(35,355),"Production ZoneVisual: sheep at gameplay scale",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("f1dfb3"))

func _initialize() -> void:
	root.size = Vector2i(960,620)
	root.add_child(Backdrop.new())
	var empty := LifeFixture.new()
	var occupied := LifeFixture.new()
	occupied.zones.cemetery.position.x = 500
	for index in 3:
		occupied.powers.deaths[str(index)] = {"region":"karakuyu","buried":true,"name":"Villager","grave_x":540+index*48,"grave_y":120}
	# A living/unburied record and a different-region record must stay invisible.
	occupied.powers.deaths["unburied"] = {"region":"karakuyu","buried":false,"grave_x":700,"grave_y":170}
	occupied.powers.deaths["elsewhere"] = {"region":"sile","buried":true,"grave_x":750,"grave_y":170}
	for fixture in [empty,occupied]:
		var graves := GRAVES.new()
		graves.life = fixture
		root.add_child(graves)
	var animals := ZONE.new()
	animals.life = empty
	animals.kind = "hunting"
	root.add_child(animals)
	await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://work/proofs")
	var capture := root.get_texture().get_image()
	capture.save_png("res://work/proofs/world-assets.png")
	# White fallback quads cover this transparent interior point if a texture RID dies.
	var interior := capture.get_pixel(250,200)
	assert(interior.r<0.5 and interior.g<0.5 and interior.b<0.5,"Transparent interior must expose grass, not a white fallback quad")
	print("WORLD_ASSET_PROOF_SAVED: actual cemetery, graves and sheep render paths")
	quit()
