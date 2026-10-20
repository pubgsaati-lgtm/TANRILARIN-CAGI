extends Node2D
## VIS-003: Deterministic surface details drawn above the existing ground
## texture but below props and characters. No navigation / collision changes.
var previous_size := Vector2.ZERO

func _process(_delta: float) -> void:
	var parent := get_parent()
	if parent == null: return
	var value: Variant = parent.get("world_size")
	if not value is Vector2: return
	var current: Vector2 = value
	if current != previous_size:
		previous_size = current
		queue_redraw()

func _draw() -> void:
	var bounds := previous_size if previous_size.x>0.0 else Vector2(2496,1664)
	_village_square()
	_surface_scatter(bounds)
	if bounds.x > 2496.0: _eastern_road(bounds)

func _village_square() -> void:
	# Gentle plaza edge vignette and repaired cobblestones, not a new road collider.
	draw_rect(Rect2(1050,822,410,170),Color("45352a2b"))
	for side in [-1.0,1.0]:
		draw_line(Vector2(1260+side*227,800),Vector2(1260+side*227,1018),Color("d1b17a6b"),3.0)
	for row in range(9):
		for column in range(18):
			var x := 1064.0+float(column)*21.5+float(row%2)*11.0
			var y := 837.0+float(row)*16.5
			var tint := Color("d5b78734") if (row*7+column)%3==0 else Color("252b295c")
			draw_line(Vector2(x,y),Vector2(x+15.0,y),tint,1.0)
			if (row+column)%5==0:
				draw_rect(Rect2(x+7.0,y+3.0,4.0,3.0),Color("302d254d"))
	# Patches of small moss at the stone seams.
	for i in range(23):
		var at := Vector2(1074.0+float((i*41)%376),857.0+float((i*37)%139))
		draw_circle(at,1.8,Color("5868498c"))

func _surface_scatter(bounds: Vector2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 719054
	for i in range(280):
		var x := rng.randf_range(62.0,bounds.x-62.0)
		var y := rng.randf_range(72.0,bounds.y-52.0)
		var loc := Vector2(x,y)
		if loc.distance_to(Vector2(1260,870)) < 350: continue
		if x>2496.0 and y>870 and y<1085: continue
		if x<2496.0 and x>1000 and x<1530 and y>690 and y<1120: continue
		var scale := rng.randf_range(2.2,5.8)
		var soil := Color("1c292550") if i%4==0 else Color("b9a67d35")
		draw_circle(loc,scale*0.6,soil)
		if i%2==0:
			var grass := Color("8ba46b73") if i%4==0 else Color("405d417e")
			draw_line(loc,loc+Vector2(-scale,-scale*1.3),grass,1.4)
			draw_line(loc,loc+Vector2(scale*0.5,-scale*1.7),grass,1.1)
		elif i%3==0:
			draw_rect(Rect2(loc+Vector2(3,-1),Vector2(5,2)),Color("dbc19b3a"))

func _eastern_road(bounds: Vector2) -> void:
	# Painterly stone road laid over the existing rectangular district fill.
	var road := Rect2(2496,950,bounds.x-2496,75)
	draw_rect(road,Color("473e346e"))
	draw_line(road.position+Vector2(0,5),Vector2(road.end.x,road.position.y+5),Color("d1b17b9a"),4.0)
	draw_line(Vector2(road.position.x,road.end.y-5),Vector2(road.end.x,road.end.y-5),Color("241d1a9a"),5.0)
	for row in range(4):
		for col in range(33):
			var x := 2500.0+float(col)*25.0+float(row%2)*12.0
			if x>road.end.x-15.0: continue
			var y := 957.0+float(row)*16.0
			draw_line(Vector2(x,y),Vector2(x+18,y),Color("d5b98b61") if (col+row)%4==0 else Color("1c24245c"),2.0)
			if col%5==0:
				draw_rect(Rect2(x+8,y+6,3,3),Color("7380675c"))
	# House plots gain unobtrusive earth-and-stone borders.
	for index in range(3):
		var xx := 2618.0+float(index)*230.0
		if xx+174.0>bounds.x: continue
		for row in range(2):
			var yy := 555.0+float(row)*550.0
			draw_rect(Rect2(xx,yy,170,184),Color("241f1b6b"),false,4.0)
			draw_line(Vector2(xx+8,yy+8),Vector2(xx+162,yy+8),Color("c6a97870"),2.0)
