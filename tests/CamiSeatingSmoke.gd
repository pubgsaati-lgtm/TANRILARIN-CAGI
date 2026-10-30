extends SceneTree
# Godot 4.7.1: --headless --path . --script res://tests/CamiSeatingSmoke.gd
class FakeWorship:
	extends RefCounted
	func data() -> Dictionary:
		return {"venues":{"karakuyu":"karakuyu.toolkit_cami"}}

class FakeLife:
	extends RefCounted
	class Prayer:
		func position_reserved(_point: Vector2) -> bool: return false
	var personal_prayer = Prayer.new()
	var home_id: String = "karakuyu.toolkit_cami"
	var state: Dictionary = {"data":{"region_id":"karakuyu"}}
	var worship = FakeWorship.new()

class FakeRoom:
	extends RefCounted
	const ENTRY := Vector2(640,565)
	var furniture: Array[Dictionary] = []
	var guest_routes: Dictionary = {}
	var editing := false
	var life = FakeLife.new()
	func building_kind() -> String: return "mescit"
	func _item_rect(item: Dictionary) -> Rect2:
		return Rect2(Vector2(float(item.x),float(item.y))-Vector2(float(item.width),float(item.height))*0.5,Vector2(float(item.width),float(item.height)))
	func walkable(point: Vector2) -> bool:
		return point.x>180 and point.x<1100 and point.y>180 and point.y<604
	func guest_route(origin: Vector2, destination: Vector2) -> PackedVector2Array:
		return PackedVector2Array([origin,destination])

func _initialize() -> void:
	var room := FakeRoom.new()
	for index in range(3):
		room.furniture.append({"id":"seccade_"+str(index),"type":7,"x":400.0+float(index)*100.0,"y":400.0,"width":76.0,"height":110.0,"layer":"floor","solid":false,"seatable":true,"seat_count":4})
	# The second seccade deliberately faces left via Toolkit override.
	room.furniture[1].seat_facing = 1
	var seats = preload("res://scripts/life/FurnitureSeats.gd").new()
	seats.reset(room)
	var slots: Dictionary = seats.available()
	if slots.size()!=3:
		push_error("FAIL: one worshipper per authored seccade")
		quit(1)
		return
	for item in room.furniture:
		var point: Dictionary = slots.get(str(item.seat_id),{})
		if point.is_empty() or not is_equal_approx(float(point.x),float(item.x)) or not is_equal_approx(float(point.y),float(item.y)) or int(point.facing)!=(1 if str(item.id)=="seccade_1" else 3):
			push_error("FAIL: prayer facing or center mismatch")
			quit(1)
			return
	var party: Array = [{"id":0,"x":400.0,"y":400.0},{"id":2,"x":500.0,"y":400.0},{"id":4,"x":600.0,"y":400.0}]
	var assigned: Array = seats.assign(party)
	var occupied: Dictionary = {}
	for guest in assigned:
		if not guest.get("seated",false) or str(guest.get("seat_id","")).is_empty():
			push_error("FAIL: worshipper did not receive a seat")
			quit(1)
			return
		occupied[str(guest.seat_id)]=true
	if occupied.size()!=3:
		push_error("FAIL: two worshippers share one seccade")
		quit(1)
		return
	seats.assign([])
	if not seats.occupants.is_empty():
		push_error("FAIL: seats did not release")
		quit(1)
		return
	print("CAMI SEATING SMOKE PASS: 3 centered worshippers, default up and left override, released")
	quit(0)
