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
	var doc: Dictionary={"schema_version":1,"regions":{"karakuyu":[item,{"id":"shop_new_door","kind":"door","building_id":"shop_new","x":1840.0,"y":1140.0,"width":36.0,"height":32.0,"angle":0.0,"solid":false}],"sile":[]}}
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
	if Vector2(business.definition.x,business.definition.y)!=Vector2(1840,1140) or item.x!=1800.0 or item.y!=1050.0:
		push_error("SHOP MUST USE LINKED DOOR WITHOUT MOVING BUILDING")
		quit(1);return
	life.settlement.advance(float(business.due))
	game.minute=600
	owner.data.inside=false
	owner.data.life_statuses.clear()
	owner.move_mode="work"
	owner.position=Vector2(1840,1140)
	game.player.position=owner.position
	life.visits.register_managed_shops()
	if not life.visits.enter("karakuyu.business_0").ok:
		push_error("LINKED TOOLKIT SHOP DOOR MUST ENTER REAL SHOP")
		quit(1);return
	life.visits.room.actor_position=life.visits.room.keeper_position+Vector2(0,90)
	game.coins=100
	var trade: Dictionary = life.economy.buy("karakuyu.business_0","food.cheese",1)
	if not trade.ok:
		push_error("LINKED TOOLKIT SHOP MUST TRADE INSIDE WITH REAL OWNER: "+str(trade))
		quit(1);return
	life.visits.close()
	doc.regions.karakuyu[1].x=1850.0
	life.settlement.ensure_authored_shops(doc)
	life.visits.register_managed_shops()
	if life.visits.door_point(life.visits.doors["karakuyu.business_0"])!=Vector2(1850,1140):
		push_error("EDITED LINKED DOOR MUST UPDATE EXISTING SHOP")
		quit(1);return
	game.queue_free()
	await process_frame
	print("ToolkitEconomicShopTest PASS")
	quit(0)
