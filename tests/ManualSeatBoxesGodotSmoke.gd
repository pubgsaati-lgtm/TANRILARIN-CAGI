extends SceneTree
# Run with Godot 4.7.1: --headless --path . --script res://tests/ManualSeatBoxesGodotSmoke.gd
class FakeWorship:
	extends RefCounted
	func data() -> Dictionary: return {"venues":{"karakuyu":"karakuyu.test_room"}}

class FakePersonalPrayer:
	extends RefCounted
	func position_reserved(_at: Vector2) -> bool: return false

class FakeLife:
	extends RefCounted
	var home_id: String = "karakuyu.test_room"
	var state: Dictionary = {"data":{"region_id":"karakuyu"}}
	var worship = FakeWorship.new()
	var personal_prayer = FakePersonalPrayer.new()

class FakeRoom:
	extends RefCounted
	const ENTRY := Vector2(640,565)
	var furniture: Array[Dictionary] = []
	var guest_routes: Dictionary = {}
	var editing: bool = false
	var life = FakeLife.new()
	func building_kind() -> String: return "mescit"
	func _item_rect(item: Dictionary) -> Rect2:
		return Rect2(Vector2(float(item.x),float(item.y))-Vector2(float(item.width),float(item.height))/2.0,
			Vector2(float(item.width),float(item.height)))
	func walkable(at: Vector2) -> bool:
		# Solid couch prevents standing in its middle; walking around it is allowed.
		return at.x>180 and at.x<1100 and at.y>180 and at.y<605 and not Rect2(540,380,40,40).has_point(at)
	func guest_route(from: Vector2, to: Vector2) -> PackedVector2Array:
		return PackedVector2Array([from,to])

func _initialize() -> void:
	var room := FakeRoom.new()
	room.furniture.append({"id":"rug_1","type":7,"x":400.0,"y":400.0,"width":90.0,"height":110.0,
		"layer":"floor","solid":false,"seatable":true,"seat_boxes":[{"x":10.0,"y":-12.0,"width":18.0,"height":20.0}]})
	room.furniture.append({"id":"couch_1","type":1,"x":560.0,"y":400.0,"width":160.0,"height":80.0,
		"layer":"object","solid":true,"seatable":true,"seat_facing":1,
		"seat_boxes":[{"x":0.0,"y":0.0,"width":30.0,"height":24.0}]})
	room.furniture.append({"id":"mirror_1","type":7,"x":700.0,"y":420.0,"width":120.0,"height":80.0,
		"layer":"floor","solid":false,"seatable":true,"flip_x":true,"flip_y":false,"angle":90.0,
		"seat_boxes":[{"x":30.0,"y":0.0,"width":18.0,"height":18.0}]})
	room.furniture.append({"id":"disabled_1","type":7,"x":950.0,"y":400.0,"width":80.0,"height":80.0,
		"layer":"floor","solid":false,"seatable":true,"seat_boxes":[]})
	var seats = preload("res://scripts/life/FurnitureSeats.gd").new()
	seats.reset(room)
	var available: Dictionary = seats.available()
	if available.size()!=3:
		push_error("FAIL: three manual boxes expected, got "+str(available.size()))
		quit(1)
		return
	var rug: Dictionary = available[str(room.furniture[0].seat_id)]
	if Vector2(rug.draw_x,rug.draw_y).distance_to(Vector2(410,388))>0.01 or int(rug.facing)!=3:
		push_error("FAIL: offset rug box must preserve exact physical centre and default qibla")
		quit(1)
		return
	var couch: Dictionary = available[str(room.furniture[1].seat_id)]
	if Vector2(couch.draw_x,couch.draw_y).distance_to(Vector2(560,400))>0.01 or int(couch.facing)!=1:
		push_error("FAIL: couch final seated visual should follow exact box centre and left direction")
		quit(1)
		return
	if Vector2(couch.x,couch.y).distance_to(Vector2(560,400))<15:
		push_error("FAIL: couch should use reachable standing approach outside collision")
		quit(1)
		return
	var rotated: Dictionary = available[str(room.furniture[2].seat_id)]
	if Vector2(rotated.draw_x,rotated.draw_y).distance_to(Vector2(700,390))>0.01:
		push_error("FAIL: seat box must follow object rotation and mirroring")
		quit(1)
		return
	room.furniture[0].seat_facing = 7
	if int(seats.available()[str(room.furniture[0].seat_id)].facing)!=7:
		push_error("FAIL: diagonal seat direction must reach runtime unchanged")
		quit(1)
		return
	var guests: Array = [{"id":0},{"id":2},{"id":4}]
	var assigned: Array = seats.assign(guests)
	assert(assigned.size()==guests.size(),"Every manual-seat guest must be assigned")
	var used: Dictionary = {}
	for guest in assigned:
		if not guest.seated or used.has(str(guest.seat_id)):
			push_error("FAIL: manual boxes must be occupied exclusively")
			quit(1)
			return
		used[str(guest.seat_id)]=true
	seats.assign([])
	if not seats.occupants.is_empty():
		push_error("FAIL: ending event must release box reservations")
		quit(1)
		return
	print("MANUAL SEAT BOX GODOT SMOKE PASS: rug exact offset, solid couch sit, 90deg mirrored object, unique 3 seats, cleanup")
	quit(0)
