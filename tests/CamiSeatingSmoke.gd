extends SceneTree
# Godot 4.7.1: --headless --path . --script res://tests/CamiSeatingSmoke.gd
class FakeRoom:
 extends RefCounted
 const ENTRY := Vector2(640,565)
 var furniture: Array[Dictionary] = []
 var guest_routes: Dictionary = {}
 var editing := false
 func building_kind() -> String: return "mescit"
 func _item_rect(item: Dictionary) -> Rect2:
  return Rect2(Vector2(float(item.x),float(item.y))-Vector2(float(item.width),float(item.height))*0.5,Vector2(float(item.width),float(item.height)))
 func walkable(point: Vector2) -> bool:
  return point.x>180 and point.x<1100 and point.y>180 and point.y<604
 func guest_route(origin: Vector2, destination: Vector2) -> PackedVector2Array:
  return PackedVector2Array([origin,destination])

func _initialize() -> void:
 var room := FakeRoom.new()
 room.furniture.append({"id":"carpet_1","type":7,"x":640.0,"y":400.0,"width":300.0,"height":150.0,"layer":"floor","solid":false,"seatable":true,"seat_count":4})
 var seats = preload("res://scripts/life/FurnitureSeats.gd").new()
 seats.reset(room)
 var slots: Dictionary = seats.available()
 if slots.size()!=4:
  push_error("FAIL: expected four exclusive spots on one rug, got "+str(slots.size()))
  quit(1)
  return
 var party: Array = [{"id":0,"x":400.0,"y":360.0},{"id":2,"x":480.0,"y":360.0},{"id":4,"x":560.0,"y":360.0}]
 var assigned: Array = seats.assign(party)
 var occupied: Dictionary = {}
 for guest in assigned:
  if not guest.get("seated",false) or str(guest.get("seat_id","")).is_empty():
   push_error("FAIL: worshipper not seated on carpet")
   quit(1)
   return
  occupied[guest.seat_id]=true
 if occupied.size()!=3:
  push_error("FAIL: worshippers share the same seat")
  quit(1)
  return
 seats.assign([])
 if not seats.occupants.is_empty():
  push_error("FAIL: seats must release after gathering")
  quit(1)
  return
 print("CAMI SEATING SMOKE PASS: four carpet seats, exclusive assignment, release")
 quit(0)
