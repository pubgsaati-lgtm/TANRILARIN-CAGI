extends SceneTree
## Shop from map layout must spend a real NPC's capital and open after time.
const GAME := preload("res://scripts/Game.gd")
const EDITOR := preload("res://scripts/life/WorldEditor.gd")
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var game = GAME.new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var life=game.life
	life.community.enable()
	var owner=game.villagers[0]
	owner.data.money=100
	owner.data.erase("business_id")
	var item: Dictionary={"id":"shop_new","kind":"building","service":"shop","shop_kind":"grocer","owner_id":0,"asset":"res://assets/objects/house_0.png","x":1800.0,"y":1050.0,"width":110.0,"height":100.0,"angle":0.0,"solid":true}
	var doc: Dictionary={"schema_version":1,"regions":{"karakuyu":[item],"sile":[]}}
	if not EDITOR.valid(doc):
		push_error("EDITOR SHOP INVALID")
		quit(1);return
	var before: int=owner.data.money
	var created: int=life.settlement.ensure_authored_shops(doc)
	if created!=1 or owner.data.money>=before:
		push_error("SHOP DID NOT USE REAL OWNER/CAPITAL")
		quit(1);return
	if life.settlement.ensure_authored_shops(doc)!=0:
		push_error("SHOP DUPLICATED")
		quit(1);return
	var business: Dictionary=life.state.data.businesses.get("karakuyu.business_0",{})
	if business.get("status","")!="construction":
		push_error("SHOP DID NOT ENTER TIMED CONSTRUCTION")
		quit(1);return
	game.queue_free()
	await process_frame
	print("ToolkitEconomicShopTest PASS")
	quit(0)
