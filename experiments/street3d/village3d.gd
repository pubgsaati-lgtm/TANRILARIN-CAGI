extends Node
## 3D köy denemesi: engebeli arazi, araziye oyulmuş nehir, kodla üretilen low-poly evler,
## hacimli buğday tarlaları, çalı çitleri, ağaçlar, gerçek güneş gölgeleri ve pixel filtresi.
## Çalıştırma: scenes/village3d.tscn'yi aç, F6.
## Kontroller: WASD / sağ tık sürükle = kaydır, tekerlek = zoom, T = +1 saat, Y = zaman aksın,
## K = kar aç/kapat, R = yağmur (ıslaklık) aç/kapat, P = pixel filtresi aç/kapat.

const SHRINK := 3
const AREA := 70.0
const STEP := 0.7
const ZOOMS := [14.0, 22.0, 32.0, 48.0, 70.0, 100.0]
const CAM_PITCH := -30.0
const CAM_YAW := 45.0

const ROADS := [
	[Vector2(-72, 30), Vector2(-30, 18), Vector2(0, 8), Vector2(25, 4), Vector2(72, -6)],
	[Vector2(0, 8), Vector2(4, -12), Vector2(8, -30), Vector2(10, -72)],
]
const RIVER := [Vector2(-72, -22), Vector2(-35, -28), Vector2(0, -25), Vector2(30, -32), Vector2(72, -26)]
const FIELDS := [
	{"poly": [Vector2(-46, 26), Vector2(-16, 22), Vector2(-13, 46), Vector2(-43, 50)], "state": "ripe"},
	{"poly": [Vector2(-8, 22), Vector2(18, 18), Vector2(22, 41), Vector2(-5, 45)], "state": "ripe"},
	{"poly": [Vector2(29, 14), Vector2(56, 8), Vector2(61, 31), Vector2(33, 37)], "state": "green"},
	{"poly": [Vector2(-56, 1), Vector2(-31, -4), Vector2(-29, -17), Vector2(-53, -13)], "state": "plowed"},
	{"poly": [Vector2(34, -6), Vector2(58, -11), Vector2(60, -21), Vector2(36, -16)], "state": "stubble"},
]

const GRASS_A := Color(0.36, 0.5, 0.25)
const GRASS_B := Color(0.46, 0.58, 0.3)
const DIRT := Color(0.47, 0.38, 0.27)
const SOIL := Color(0.4, 0.3, 0.2)
const BANK := Color(0.42, 0.4, 0.3)

var base_mat: ShaderMaterial
var win_mat: ShaderMaterial
var noise := FastNoiseLite.new()
var color_noise := FastNoiseLite.new()
var forest_noise := FastNoiseLite.new()
var rng := RandomNumberGenerator.new()
var svc: SubViewportContainer
var sub: SubViewport
var world: Node3D
var cam: Camera3D
var sun: DirectionalLight3D
var env: Environment
var target := Vector3(0, 0, 8)
var zoom_i := 2
var hour := 15.0
var auto_time := false
var snow := 0.0
var snow_target := 0.0
var wet := 0.0
var wet_target := 0.0
var camera_controls_enabled := true
var dragging := false
var houses: Array = []       # [Vector2 merkez, yarıçap]
var help: Label


func _ready() -> void:
	rng.seed = 1066
	noise.seed = 4
	noise.frequency = 0.025
	noise.fractal_octaves = 3
	color_noise.seed = 8
	color_noise.frequency = 0.08
	forest_noise.seed = 15
	forest_noise.frequency = 0.035
	_setup_view()
	_setup_materials()
	_plan_houses()
	_build_terrain()
	_build_water()
	_build_fields()
	_build_houses()
	_build_trees()
	_build_props()
	_update_sun()
	_update_cam(true)


# ---------- Kurulum ----------

func _setup_view() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	svc = SubViewportContainer.new()
	svc.stretch = true
	svc.stretch_shrink = SHRINK
	svc.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	var post := ShaderMaterial.new()
	post.shader = preload("pixel_post.gdshader")
	svc.material = post
	layer.add_child(svc)
	sub = SubViewport.new()
	sub.msaa_3d = Viewport.MSAA_DISABLED
	svc.add_child(sub)
	world = Node3D.new()
	sub.add_child(world)

	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.2, 0.26, 0.18)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.66, 0.72)
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.ssao_radius = 1.6
	env.ssao_intensity = 2.2

	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = ZOOMS[zoom_i]
	cam.near = 0.5
	cam.far = 400.0
	cam.environment = env
	world.add_child(cam)
	cam.current = true

	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 260.0
	sun.light_angular_distance = 1.2
	world.add_child(sun)

	var ui := CanvasLayer.new()
	add_child(ui)
	help = Label.new()
	help.position = Vector2(12, 10)
	help.add_theme_color_override("font_outline_color", Color.BLACK)
	help.add_theme_constant_override("outline_size", 5)
	ui.add_child(help)


func _setup_materials() -> void:
	var sh: Shader = preload("world3d.gdshader")
	base_mat = ShaderMaterial.new()
	base_mat.shader = sh
	win_mat = ShaderMaterial.new()
	win_mat.shader = sh


# ---------- Yardımcılar ----------

static func dist_to_polyline(p: Vector2, pts: Array) -> float:
	var best := INF
	for i in pts.size() - 1:
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1])))
	return best


func road_dist(p: Vector2) -> float:
	var d := INF
	for r in ROADS:
		d = minf(d, dist_to_polyline(p, r))
	return d


func height(x: float, z: float) -> float:
	var h := maxf(0.0, 0.25 + noise.get_noise_2d(x, z) * 0.9)
	var dr := dist_to_polyline(Vector2(x, z), RIVER)
	if dr < 7.0:
		h = lerpf(h, -1.4, smoothstep(7.0, 2.2, dr))
	return h


func in_field(p: Vector2) -> int:
	for i in FIELDS.size():
		if Geometry2D.is_point_in_polygon(p, PackedVector2Array(FIELDS[i]["poly"])):
			return i
	return -1


func near_field_edge(p: Vector2, margin: float) -> bool:
	for f in FIELDS:
		var poly: Array = f["poly"]
		if dist_to_polyline(p, poly + [poly[0]]) < margin:
			return true
	return false


func tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, col: Color) -> void:
	## Sarım yönü normale göre kendiliğinden düzeltilir (Godot ön yüzde saat yönü bekler).
	var verts := [a, b, c] if (b - a).cross(c - a).dot(n) < 0.0 else [a, c, b]
	for v in verts:
		st.set_color(col)
		st.set_normal(n)
		st.add_vertex(v)


func quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color) -> void:
	tri(st, a, b, c, n, col)
	tri(st, a, c, d, n, col)


func box(st: SurfaceTool, c: Vector3, s: Vector3, col: Color) -> void:
	var h := s / 2.0
	var p := [
		c + Vector3(-h.x, -h.y, -h.z), c + Vector3(h.x, -h.y, -h.z), c + Vector3(h.x, -h.y, h.z), c + Vector3(-h.x, -h.y, h.z),
		c + Vector3(-h.x, h.y, -h.z), c + Vector3(h.x, h.y, -h.z), c + Vector3(h.x, h.y, h.z), c + Vector3(-h.x, h.y, h.z),
	]
	quad(st, p[4], p[5], p[6], p[7], Vector3.UP, col)
	quad(st, p[0], p[1], p[2], p[3], Vector3.DOWN, col.darkened(0.3))
	quad(st, p[3], p[2], p[6], p[7], Vector3.BACK, col)
	quad(st, p[0], p[1], p[5], p[4], Vector3.FORWARD, col)
	quad(st, p[1], p[2], p[6], p[5], Vector3.RIGHT, col)
	quad(st, p[0], p[3], p[7], p[4], Vector3.LEFT, col)


func mesh_node(st: SurfaceTool, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	return mi


# ---------- Arazi ve su ----------

func _plan_houses() -> void:
	## Evler ana yol boyunca, yola paralel dizilir.
	var r: Array = ROADS[0]
	var x := -34.0
	while x < 40.0:
		x += rng.randf_range(8.5, 12.0)
		for side in [-1.0, 1.0]:
			if rng.randf() < 0.2:
				continue
			# yol üzerinde x'e karşılık gelen nokta ve yön
			var seg := 0
			for i in r.size() - 1:
				if x >= r[i].x and x <= r[i + 1].x:
					seg = i
			var a: Vector2 = r[seg]
			var b: Vector2 = r[seg + 1]
			var t := clampf((x - a.x) / (b.x - a.x), 0.0, 1.0)
			var p := a.lerp(b, t)
			var tan := (b - a).normalized()
			var nrm: Vector2 = Vector2(-tan.y, tan.x) * side
			var c := p + nrm * rng.randf_range(7.0, 9.0) + tan * rng.randf_range(-1.5, 1.5)
			if in_field(c) >= 0 or near_field_edge(c, 5.0) or dist_to_polyline(c, RIVER) < 9.0 or road_dist(c) < 5.5:
				continue
			var ok := true
			for hh in houses:
				if c.distance_to(hh["c"]) < 9.0:
					ok = false
			if ok:
				houses.append({"c": c, "tan": tan, "church": false})
	# kilise: meydanın kuzeyinde
	houses.append({"c": Vector2(-12, 0), "tan": (ROADS[0][2] - ROADS[0][1]).normalized(), "church": true})


func _build_terrain() -> void:
	var n := int(AREA * 2.0 / STEP)
	var hs := PackedFloat32Array()
	hs.resize((n + 1) * (n + 1))
	for j in n + 1:
		for i in n + 1:
			hs[j * (n + 1) + i] = height(-AREA + i * STEP, -AREA + j * STEP)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in n + 1:
		for i in n + 1:
			var x := -AREA + i * STEP
			var z := -AREA + j * STEP
			var hl := hs[j * (n + 1) + maxi(i - 1, 0)]
			var hr := hs[j * (n + 1) + mini(i + 1, n)]
			var hd := hs[maxi(j - 1, 0) * (n + 1) + i]
			var hu := hs[mini(j + 1, n) * (n + 1) + i]
			var nrm := Vector3(hl - hr, 2.0 * STEP, hd - hu).normalized()
			st.set_color(_ground_color(Vector2(x, z), hs[j * (n + 1) + i]))
			st.set_normal(nrm)
			st.add_vertex(Vector3(x, hs[j * (n + 1) + i], z))
	for j in n:
		for i in n:
			var v00 := j * (n + 1) + i
			var v10 := v00 + 1
			var v01 := v00 + (n + 1)
			var v11 := v01 + 1
			# yukarıdan bakınca saat yönü: (v00, v10, v11), (v00, v11, v01)
			for k in [v00, v10, v11, v00, v11, v01]:
				st.add_index(k)
	world.add_child(mesh_node(st, base_mat))


func _ground_color(p: Vector2, h: float) -> Color:
	var g := color_noise.get_noise_2dv(p) * 0.5 + 0.5
	var col := GRASS_A.lerp(GRASS_B, g)
	var fi := in_field(p)
	if fi >= 0:
		var poly: Array = FIELDS[fi]["poly"]
		var dir: Vector2 = (poly[1] - poly[0]).normalized()
		var across := p.dot(Vector2(-dir.y, dir.x))
		var furrow := 0.5 + 0.5 * sin(across * 4.0)
		col = SOIL.lerp(SOIL.darkened(0.25), furrow)
		if FIELDS[fi]["state"] == "stubble":
			col = col.lerp(Color(0.66, 0.58, 0.38), 0.6)
	var dr := road_dist(p)
	if dr < 2.4:
		col = col.lerp(DIRT.lerp(DIRT.darkened(0.15), g), smoothstep(2.4, 1.1, dr))
	for hh in houses:
		var dh: float = p.distance_to(hh["c"])
		if dh < 7.5:
			col = col.lerp(DIRT.lightened(0.05), smoothstep(7.5, 5.0, dh) * 0.55)
	var rv := dist_to_polyline(p, RIVER)
	if rv < 5.0:
		col = col.lerp(BANK, smoothstep(5.0, 3.0, rv))
	if h < -0.6:
		col = col.darkened(0.35)
	return col


func _build_water() -> void:
	var water := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(AREA * 2.0, AREA * 2.0)
	water.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.26, 0.42, 0.47)
	m.roughness = 0.15
	m.metallic_specular = 0.6
	water.material_override = m
	water.position = Vector3(0, -0.55, 0)
	world.add_child(water)


# ---------- Tarlalar ve çalılar ----------

func _poly_area(poly: Array) -> float:
	var s := 0.0
	for i in poly.size():
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % poly.size()]
		s += a.x * b.y - b.x * a.y
	return absf(s) * 0.5


func _multimesh(mesh: Mesh, items: Array) -> void:
	## items: [Transform3D, Color]
	if items.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = items.size()
	for i in items.size():
		mm.set_instance_transform(i, items[i][0])
		mm.set_instance_color(i, items[i][1])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	world.add_child(mmi)


func _build_fields() -> void:
	var stalk := BoxMesh.new()
	stalk.size = Vector3(0.16, 0.7, 0.16)
	stalk.material = base_mat
	var hedge := SphereMesh.new()
	hedge.radius = 0.6
	hedge.height = 1.0
	hedge.radial_segments = 6
	hedge.rings = 3
	hedge.material = base_mat
	var stalks: Array = []
	var hedges: Array = []
	for f in FIELDS:
		var poly: Array = f["poly"]
		var pv := PackedVector2Array(poly)
		var state: String = f["state"]
		if state == "ripe" or state == "green" or state == "stubble":
			var base_col := Color(0.86, 0.72, 0.4) if state == "ripe" else (Color(0.42, 0.62, 0.28) if state == "green" else Color(0.72, 0.64, 0.42))
			var tall := 1.0 if state == "ripe" else (0.6 if state == "green" else 0.18)
			var bb := Rect2(poly[0], Vector2.ZERO)
			for q in poly:
				bb = bb.expand(q)
			var count := int(_poly_area(poly) * (11.0 if state != "stubble" else 6.0))
			for k in count:
				var p := Vector2(rng.randf_range(bb.position.x, bb.end.x), rng.randf_range(bb.position.y, bb.end.y))
				if not Geometry2D.is_point_in_polygon(p, pv):
					continue
				var s := tall * rng.randf_range(0.8, 1.2)
				var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1.0, s, 1.0))
				b = Basis(Vector3.RIGHT, rng.randf_range(-0.12, 0.12)) * b
				var y := height(p.x, p.y) + 0.35 * s
				var col := base_col.darkened(rng.randf() * 0.18).lightened(rng.randf() * 0.08)
				stalks.append([Transform3D(b, Vector3(p.x, y, p.y)), col])
		# tarla kenarı boyunca çalı çit
		var cen := Vector2.ZERO
		for q in poly:
			cen += q
		cen /= poly.size()
		for i in poly.size():
			var a: Vector2 = poly[i]
			var b2: Vector2 = poly[(i + 1) % poly.size()]
			var steps := int(a.distance_to(b2) / 1.0)
			for k in steps:
				if rng.randf() < 0.3:
					continue
				var q := a.lerp(b2, (k + 0.5) / steps)
				q += (q - cen).normalized() * 0.9
				if road_dist(q) < 2.0:
					continue
				var s2 := rng.randf_range(0.7, 1.3)
				var col2 := Color(0.24, 0.38, 0.18).lightened(rng.randf() * 0.12)
				hedges.append([Transform3D(Basis().scaled(Vector3(s2, s2 * 0.9, s2)), Vector3(q.x, height(q.x, q.y) + 0.35 * s2, q.y)), col2])
	_multimesh(stalk, stalks)
	_multimesh(hedge, hedges)


# ---------- Evler ----------

func _build_houses() -> void:
	var walls := [Color(0.86, 0.84, 0.78), Color(0.84, 0.79, 0.66), Color(0.55, 0.3, 0.22), Color(0.6, 0.58, 0.54), Color(0.36, 0.26, 0.18)]
	var roofs := [Color(0.62, 0.52, 0.32), Color(0.48, 0.4, 0.27), Color(0.3, 0.3, 0.32), Color(0.4, 0.31, 0.23)]
	for hh in houses:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var sw := SurfaceTool.new()
		sw.begin(Mesh.PRIMITIVE_TRIANGLES)
		if hh["church"]:
			_church(st, sw)
		else:
			var w := rng.randf_range(6.0, 9.0)
			var d := rng.randf_range(4.0, 5.2)
			var h := rng.randf_range(2.6, 3.4)
			var wall: Color = walls[rng.randi() % walls.size()]
			var roof: Color = roofs[rng.randi() % roofs.size()]
			var timber: bool = wall == walls[1] or (wall == walls[0] and rng.randf() < 0.4)
			_house(st, sw, w, d, h, wall, roof, timber, rng.randf() < 0.6)
		var c: Vector2 = hh["c"]
		var tan: Vector2 = hh["tan"]
		var yaw := atan2(-tan.y, tan.x)
		for m in [mesh_node(st, base_mat), mesh_node(sw, win_mat)]:
			m.position = Vector3(c.x, height(c.x, c.y), c.y)
			m.rotation.y = yaw
			world.add_child(m)


func _house(st: SurfaceTool, sw: SurfaceTool, w: float, d: float, h: float, wall: Color, roof: Color, timber: bool, chimney: bool) -> void:
	box(st, Vector3(0, (h - 0.8) / 2.0, 0), Vector3(w, h + 0.8, d), wall)
	var rise := d * rng.randf_range(0.55, 0.75)
	_gable_roof(st, w, d, h, rise, roof, wall)
	var beam := Color(0.3, 0.18, 0.12)
	if timber:
		var cnt := maxi(2, int(w / 1.3))
		for k in cnt + 1:
			var x := -w / 2.0 + w * k / cnt
			for zz in [d / 2.0 + 0.02, -d / 2.0 - 0.02]:
				box(st, Vector3(x, h / 2.0, zz), Vector3(0.14, h, 0.05), beam)
		for zz in [d / 2.0 + 0.02, -d / 2.0 - 0.02]:
			box(st, Vector3(0, h * 0.5, zz), Vector3(w, 0.12, 0.05), beam)
			box(st, Vector3(0, h - 0.06, zz), Vector3(w, 0.12, 0.05), beam)
		for xx in [w / 2.0 + 0.02, -w / 2.0 - 0.02]:
			for zk in [-d / 2.0, 0.0, d / 2.0]:
				box(st, Vector3(xx, h / 2.0, zk), Vector3(0.05, h, 0.14), beam)
	# kapı ve pencereler (pencereler gece yanar)
	box(st, Vector3(-w * 0.2, 0.9, d / 2.0 + 0.04), Vector3(0.85, 1.8, 0.06), Color(0.24, 0.16, 0.1))
	var glass := Color(0.12, 0.1, 0.09)
	box(sw, Vector3(w * 0.22, h * 0.55, d / 2.0 + 0.04), Vector3(0.6, 0.55, 0.06), glass)
	box(sw, Vector3(-w * 0.25, h * 0.55, -d / 2.0 - 0.04), Vector3(0.6, 0.55, 0.06), glass)
	box(sw, Vector3(w / 2.0 + 0.04, h * 0.55, 0), Vector3(0.06, 0.55, 0.6), glass)
	if chimney:
		box(st, Vector3(w * 0.28, h + rise * 0.7, -d * 0.12), Vector3(0.55, 1.6, 0.55), Color(0.5, 0.47, 0.43))


func _gable_roof(st: SurfaceTool, w: float, d: float, h: float, rise: float, roof: Color, wall: Color) -> void:
	var o := 0.4
	var e := h - 0.15
	var ry := h + rise
	var A := Vector3(-w / 2.0 - o, e, -d / 2.0 - o)
	var B := Vector3(w / 2.0 + o, e, -d / 2.0 - o)
	var C := Vector3(w / 2.0 + o, e, d / 2.0 + o)
	var D := Vector3(-w / 2.0 - o, e, d / 2.0 + o)
	var R0 := Vector3(-w / 2.0 - o, ry, 0)
	var R1 := Vector3(w / 2.0 + o, ry, 0)
	var nn := Vector3(0, d / 2.0 + o, -rise).normalized()
	var ns := Vector3(0, d / 2.0 + o, rise).normalized()
	quad(st, A, B, R1, R0, nn, roof)
	quad(st, D, C, R1, R0, ns, roof)
	quad(st, A, B, R1, R0, -nn, roof.darkened(0.4))   # saçak altı
	quad(st, D, C, R1, R0, -ns, roof.darkened(0.4))
	# alın üçgenleri (duvar rengi)
	for sx in [-1.0, 1.0]:
		var x: float = sx * w / 2.0
		tri(st, Vector3(x, h, -d / 2.0), Vector3(x, h, d / 2.0), Vector3(x, ry - 0.15, 0), Vector3(sx, 0, 0), wall)
	# sırt kirişi
	box(st, Vector3(0, ry + 0.02, 0), Vector3(w + o * 2.0, 0.12, 0.2), roof.darkened(0.25))


func _church(st: SurfaceTool, sw: SurfaceTool) -> void:
	var stone := Color(0.62, 0.6, 0.55)
	var slate := Color(0.3, 0.3, 0.33)
	var w := 11.0
	var d := 6.0
	var h := 5.0
	box(st, Vector3(0, (h - 0.8) / 2.0, 0), Vector3(w, h + 0.8, d), stone)
	_gable_roof(st, w, d, h, 3.6, slate, stone)
	var tx := -w / 2.0 - 1.6
	box(st, Vector3(tx, 4.5, 0), Vector3(3.2, 10.0, 3.2), stone)
	var ap := Vector3(tx, 13.5, 0)
	var t0 := Vector3(tx - 1.8, 9.5, -1.8)
	var t1 := Vector3(tx + 1.8, 9.5, -1.8)
	var t2 := Vector3(tx + 1.8, 9.5, 1.8)
	var t3 := Vector3(tx - 1.8, 9.5, 1.8)
	for pair in [[t0, t1], [t1, t2], [t2, t3], [t3, t0]]:
		var a: Vector3 = pair[0]
		var b: Vector3 = pair[1]
		var mid := (a + b) / 2.0
		var out := Vector3(mid.x - tx, 0, mid.z).normalized()
		tri(st, a, b, ap, (out + Vector3(0, 0.6, 0)).normalized(), slate)
	box(st, Vector3(tx + 1.62, 1.2, 0), Vector3(0.06, 2.4, 1.2), Color(0.24, 0.16, 0.1))
	var glass := Color(0.1, 0.09, 0.1)
	for k in 4:
		var x := -w / 2.0 + 1.8 + k * 2.6
		box(sw, Vector3(x, 2.6, d / 2.0 + 0.04), Vector3(0.5, 1.6, 0.06), glass)
	box(sw, Vector3(tx, 7.5, 1.64), Vector3(0.5, 0.9, 0.06), glass)


# ---------- Ağaçlar ve objeler ----------

func _blocked(p: Vector2) -> bool:
	if in_field(p) >= 0 or near_field_edge(p, 1.8) or road_dist(p) < 3.0 or dist_to_polyline(p, RIVER) < 5.5:
		return true
	for hh in houses:
		if p.distance_to(hh["c"]) < (12.0 if hh["church"] else 7.0):
			return true
	return false


func _build_trees() -> void:
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.14
	trunk.bottom_radius = 0.22
	trunk.height = 1.0
	trunk.radial_segments = 6
	trunk.material = base_mat
	var crown := SphereMesh.new()
	crown.radius = 1.0
	crown.height = 1.8
	crown.radial_segments = 8
	crown.rings = 5
	crown.material = base_mat
	var trunks: Array = []
	var crowns: Array = []
	for i in 2600:
		var p := Vector2(rng.randf_range(-AREA + 2, AREA - 2), rng.randf_range(-AREA + 2, AREA - 2))
		var dense := forest_noise.get_noise_2dv(p) > 0.2
		if not dense and rng.randf() > 0.07:
			continue
		if _blocked(p):
			continue
		var ok := true
		for t in trunks:
			if Vector2(t[0].origin.x, t[0].origin.z).distance_to(p) < 2.2:
				ok = false
				break
		if not ok:
			continue
		var gy := height(p.x, p.y)
		var th := rng.randf_range(1.4, 2.4)
		var r := rng.randf_range(1.3, 2.1)
		trunks.append([Transform3D(Basis().scaled(Vector3(1, th, 1)), Vector3(p.x, gy + th / 2.0, p.y)), Color(0.36, 0.26, 0.18)])
		var g := Color(0.24, 0.4, 0.18).lerp(Color(0.36, 0.5, 0.22), rng.randf())
		crowns.append([Transform3D(Basis().scaled(Vector3(r, r, r)), Vector3(p.x, gy + th + r * 0.6, p.y)), g])
		for k in 2:
			var off := Vector3(rng.randf_range(-0.8, 0.8), rng.randf_range(-0.3, 0.4), rng.randf_range(-0.8, 0.8)) * r
			var r2 := r * rng.randf_range(0.55, 0.75)
			crowns.append([Transform3D(Basis().scaled(Vector3(r2, r2, r2)), Vector3(p.x, gy + th + r * 0.6, p.y) + off), g.lightened(rng.randf() * 0.1)])
	_multimesh(trunk, trunks)
	_multimesh(crown, crowns)


func _build_props() -> void:
	# köprü: ikinci yolun nehri geçtiği yer
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r: Array = ROADS[1]
	var a: Vector2 = r[1]
	var b: Vector2 = r[2]
	var mid := a.lerp(b, 0.75)
	var tan := (b - a).normalized()
	box(st, Vector3(0, 0, 0), Vector3(3.2, 0.3, 11.0), Color(0.42, 0.3, 0.2))
	for sx in [-1.5, 1.5]:
		box(st, Vector3(sx, 0.55, 0), Vector3(0.15, 0.8, 11.0), Color(0.36, 0.25, 0.16))
	var br := mesh_node(st, base_mat)
	br.position = Vector3(mid.x, 0.05, mid.y)
	br.rotation.y = atan2(tan.x, tan.y)
	world.add_child(br)
	# saman yığınları evlerin yanında
	var hay := CylinderMesh.new()
	hay.top_radius = 0.05
	hay.bottom_radius = 1.0
	hay.height = 1.5
	hay.radial_segments = 8
	hay.material = base_mat
	var hays: Array = []
	for hh in houses:
		if hh["church"] or rng.randf() < 0.5:
			continue
		var c: Vector2 = hh["c"] + Vector2(rng.randf_range(-5, 5), rng.randf_range(4.0, 6.0))
		if road_dist(c) < 2.5 or in_field(c) >= 0:
			continue
		hays.append([Transform3D(Basis(), Vector3(c.x, height(c.x, c.y) + 0.7, c.y)), Color(0.78, 0.65, 0.38)])
	_multimesh(hay, hays)


# ---------- Akış ----------

func _update_cam(instant: bool = false) -> void:
	var want: float = ZOOMS[zoom_i]
	cam.size = want if instant else lerpf(cam.size, want, 0.18)
	var b := Basis.from_euler(Vector3(deg_to_rad(CAM_PITCH), deg_to_rad(CAM_YAW), 0))
	cam.transform = Transform3D(b, target + b.z * 120.0)


func _update_sun() -> void:
	var e := sin((hour - 6.0) / 12.0 * PI)
	var day := clampf(e * 3.0, 0.0, 1.0)
	var elev := maxf(4.0, clampf(e, 0.0, 1.0) * 52.0 + 6.0)
	sun.rotation_degrees = Vector3(-elev, -72.0, 0)
	sun.light_energy = day * 1.35
	sun.light_color = Color(1.0, 0.72, 0.52).lerp(Color(1.0, 0.97, 0.92), clampf(e * 1.6, 0.0, 1.0))
	env.ambient_light_color = Color(0.2, 0.25, 0.42).lerp(Color(0.62, 0.66, 0.72), day)
	env.ambient_light_energy = lerpf(0.35, 0.75, day)
	env.background_color = Color(0.05, 0.07, 0.1).lerp(Color(0.2, 0.26, 0.18), day)
	win_mat.set_shader_parameter("emission_energy", (1.0 - day) * 2.2)
	help.text = "Saat %02d:00   T: +1 saat  Y: zaman aksın  K: kar  R: yağmur  P: pixel  WASD/sağ tık: kaydır  tekerlek: zoom" % int(hour)


func _process(delta: float) -> void:
	var mv := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): mv.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): mv.x += 1
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): mv.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): mv.y += 1
	if camera_controls_enabled and mv != Vector2.ZERO:
		var b := cam.transform.basis
		var right := Vector3(b.x.x, 0, b.x.z).normalized()
		var fwd := Vector3(-b.z.x, 0, -b.z.z).normalized()
		target += (right * mv.x - fwd * mv.y) * cam.size * 0.8 * delta
	if auto_time:
		hour = fmod(hour + delta * 1.5, 24.0)
		_update_sun()
	if absf(snow - snow_target) > 0.001:
		snow = move_toward(snow, snow_target, delta * 0.5)
		base_mat.set_shader_parameter("snow", snow)
	if absf(wet - wet_target) > 0.001:
		wet = move_toward(wet, wet_target, delta * 0.7)
		base_mat.set_shader_parameter("wet", wet)
	_update_cam()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			zoom_i = maxi(0, zoom_i - 1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			zoom_i = mini(ZOOMS.size() - 1, zoom_i + 1)
		elif event.button_index == MOUSE_BUTTON_RIGHT or event.button_index == MOUSE_BUTTON_MIDDLE:
			dragging = event.pressed
	elif event is InputEventMouseMotion and dragging:
		var b := cam.transform.basis
		var right := Vector3(b.x.x, 0, b.x.z).normalized()
		var fwd := Vector3(-b.z.x, 0, -b.z.z).normalized()
		var m_per_px := cam.size / get_viewport().get_visible_rect().size.y
		target -= right * event.relative.x * m_per_px
		target += fwd * event.relative.y * m_per_px * 2.0


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_T:
				hour = fmod(hour + 1.0, 24.0)
				_update_sun()
			KEY_Y:
				auto_time = not auto_time
			KEY_K:
				snow_target = 0.0 if snow_target > 0.5 else 1.0
			KEY_R:
				wet_target = 0.0 if wet_target > 0.5 else 1.0
			KEY_P:
				var m: ShaderMaterial = svc.material
				if m != null: m.set_shader_parameter("enabled", not m.get_shader_parameter("enabled"))
