extends Node3D

const BLOCK := 44.0
const ROAD := 14.0
const GRID := 6
const CELL := BLOCK + ROAD
const HALF := GRID * CELL * 0.5
const SIDEWALK_H := 0.18

const SHOP_NAMES := [
	"كشري التحرير", "كافيه النيل", "صيدلية العزبي", "شاورما الشام",
	"سوبر ماركت", "مخبز الفجر", "موبايلات", "حلاق الأسطى",
	"ملابس رجالي", "عصير فريش", "جيم الأبطال", "مطعم بحري"
]

const WALLS := [
	Color(0.82, 0.72, 0.58), Color(0.76, 0.66, 0.52), Color(0.88, 0.80, 0.66),
	Color(0.70, 0.62, 0.52), Color(0.86, 0.78, 0.70), Color(0.62, 0.58, 0.55)
]

const SIGN_COLORS := [
	Color(0.78, 0.22, 0.14), Color(0.12, 0.24, 0.36), Color(0.10, 0.32, 0.20),
	Color(0.45, 0.16, 0.10), Color(0.22, 0.22, 0.24), Color(0.55, 0.40, 0.10)
]

var rng := RandomNumberGenerator.new()
var building_shader: Shader
var water_shader: Shader
var font: Font
var mat_cache := {}

const CAR_SCENES := [
	preload("res://assets/kenney/cars/sedan.glb"),
	preload("res://assets/kenney/cars/suv.glb"),
	preload("res://assets/kenney/cars/taxi.glb"),
	preload("res://assets/kenney/cars/hatchback-sports.glb"),
	preload("res://assets/kenney/cars/sedan-sports.glb")
]
const TREE_SCENES := [
	preload("res://assets/kenney/nature/tree_cone.glb"),
	preload("res://assets/kenney/nature/tree_blocks.glb")
]

func build() -> void:
	rng.seed = 20261211
	building_shader = load("res://shaders/building.gdshader")
	water_shader = load("res://shaders/water.gdshader")
	font = load("res://fonts/Cairo.ttf")
	_build_ground()
	_build_markings()
	for i in range(GRID):
		for j in range(GRID):
			_build_block(i, j)
	_build_nile()
	_build_palms()
	_build_lamps()
	_scatter_props()

# ---------------------------------------------------------------- helpers

func _plain(color: Color, roughness := 0.9) -> StandardMaterial3D:
	var key := "p_%s_%.2f" % [color.to_html(), roughness]
	if mat_cache.has(key):
		return mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	mat_cache[key] = m
	return m

func _textured(path_base: String, tint := Color(1, 1, 1), uv_scale := 40.0) -> StandardMaterial3D:
	var key := "t_%s_%.0f" % [path_base, uv_scale]
	if mat_cache.has(key):
		return mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.albedo_texture = load("res://assets/textures/%s_color.jpg" % path_base)
	m.normal_enabled = true
	m.normal_texture = load("res://assets/textures/%s_normal.jpg" % path_base)
	m.normal_scale = 0.35
	m.roughness_texture = load("res://assets/textures/%s_rough.jpg" % path_base)
	m.uv1_scale = Vector3(uv_scale, uv_scale, 1)
	mat_cache[key] = m
	return m

func _wall_material(color: Color) -> ShaderMaterial:
	var key := "w_%s" % color.to_html()
	if mat_cache.has(key):
		return mat_cache[key]
	var m := ShaderMaterial.new()
	m.shader = building_shader
	m.set_shader_parameter("wall_color", color)
	m.set_shader_parameter("glass_color", Color(0.10, 0.13, 0.16))
	m.set_shader_parameter("window_emission", 0.0)
	m.set_shader_parameter("wall_tex", load("res://assets/textures/Concrete049_color.jpg"))
	mat_cache[key] = m
	return m

func _flat_transform(pos: Vector3, yaw: float) -> Transform3D:
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -PI / 2.0)
	return Transform3D(b, pos)

func _add_box(pos: Vector3, size: Vector3, color: Color, collide := true, roughness := 0.9) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _plain(color, roughness)
	body.add_child(mi)
	if collide:
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		body.add_child(cs)
	add_child(body)
	return body

# ---------------------------------------------------------------- world

func _build_ground() -> void:
	var body := StaticBody3D.new()
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1200, 1200)
	mi.mesh = pm
	mi.material_override = _textured("Road012A", Color(0.42, 0.42, 0.45), 220.0)
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1200, 1.0, 1200)
	cs.shape = shape
	cs.position.y = -0.5
	body.add_child(cs)
	add_child(body)

func _build_markings() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	q.size = Vector2(0.22, 3.4)
	mm.mesh = q
	var transforms: Array[Transform3D] = []
	for i in range(GRID + 1):
		var p := -HALF + i * CELL
		var s := -HALF + 4.0
		while s < HALF:
			transforms.append(_flat_transform(Vector3(p, 0.02, s), 0.0))
			transforms.append(_flat_transform(Vector3(s, 0.02, p), PI * 0.5))
			s += 9.0
	for i in range(GRID + 1):
		for j in range(GRID + 1):
			var px := -HALF + i * CELL
			var pz := -HALF + j * CELL
			for k in range(8):
				var off := -ROAD * 0.5 + 1.2 + k * 1.6
				transforms.append(_flat_transform(Vector3(px + off, 0.021, pz + ROAD * 0.5 + 2.0), PI * 0.5))
				transforms.append(_flat_transform(Vector3(px + off, 0.021, pz - ROAD * 0.5 - 2.0), PI * 0.5))
	mm.instance_count = transforms.size()
	for k in range(transforms.size()):
		mm.set_instance_transform(k, transforms[k])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _plain(Color(0.88, 0.87, 0.84), 0.7)
	add_child(mmi)

func _build_block(i: int, j: int) -> void:
	var x0 := -HALF + i * CELL + ROAD * 0.5
	var z0 := -HALF + j * CELL + ROAD * 0.5
	var cx := x0 + BLOCK * 0.5
	var cz := z0 + BLOCK * 0.5
	var slab := _add_box(Vector3(cx, SIDEWALK_H * 0.5, cz), Vector3(BLOCK, SIDEWALK_H, BLOCK), Color(0.80, 0.78, 0.74), true)
	slab.get_child(0).material_override = _textured("Concrete049", Color(0.92, 0.90, 0.86), 10.0)

	var lots := 2
	var lot_w := (BLOCK - 7.0) / lots
	for a in range(lots):
		for b in range(lots):
			if rng.randf() < 0.08:
				continue
			var lx := x0 + 3.5 + lot_w * (a + 0.5)
			var lz := z0 + 3.5 + lot_w * (b + 0.5)
			var w := lot_w * rng.randf_range(0.80, 0.94)
			var d := lot_w * rng.randf_range(0.80, 0.94)
			var h := rng.randf_range(8.0, 26.0)
			if rng.randf() < 0.18:
				h = rng.randf_range(5.0, 9.0)
			_add_building(Vector3(lx, SIDEWALK_H + h * 0.5, lz), Vector3(w, h, d), x0, z0)

func _add_building(pos: Vector3, size: Vector3, bx0: float, bz0: float) -> void:
	var wall: Color = WALLS[rng.randi() % WALLS.size()]
	var body := StaticBody3D.new()
	body.position = pos
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _wall_material(wall)
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	add_child(body)

	var par_h := 0.7
	_add_box(
		Vector3(pos.x, pos.y + size.y * 0.5 + par_h * 0.5, pos.z),
		Vector3(size.x + 0.3, par_h, size.z + 0.3),
		wall.darkened(0.08), false
	)

	var tank := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.7
	cyl.bottom_radius = 0.7
	cyl.height = 1.6
	tank.mesh = cyl
	tank.material_override = _plain(Color(0.72, 0.70, 0.64), 0.8)
	tank.position = Vector3(pos.x + rng.randf_range(-2, 2), pos.y + size.y * 0.5 + 1.1, pos.z + rng.randf_range(-2, 2))
	add_child(tank)

	var ac := MeshInstance3D.new()
	var acm := BoxMesh.new()
	acm.size = Vector3(1.2, 0.7, 0.9)
	ac.mesh = acm
	ac.material_override = _plain(Color(0.78, 0.78, 0.76), 0.7)
	ac.position = Vector3(pos.x + rng.randf_range(-3, 3), pos.y + size.y * 0.5 + 0.6, pos.z + rng.randf_range(-3, 3))
	add_child(ac)

	var left_d := pos.x - size.x * 0.5 - bx0
	var right_d := bx0 + BLOCK - (pos.x + size.x * 0.5)
	var back_d := pos.z - size.z * 0.5 - bz0
	var front_d := bz0 + BLOCK - (pos.z + size.z * 0.5)
	var m: float = min(min(left_d, right_d), min(back_d, front_d))
	var sign_pos := Vector3.ZERO
	var yaw := 0.0
	if m == left_d:
		sign_pos = Vector3(pos.x - size.x * 0.5 - 0.06, SIDEWALK_H + 3.4, pos.z)
		yaw = -PI * 0.5
	elif m == right_d:
		sign_pos = Vector3(pos.x + size.x * 0.5 + 0.06, SIDEWALK_H + 3.4, pos.z)
		yaw = PI * 0.5
	elif m == back_d:
		sign_pos = Vector3(pos.x, SIDEWALK_H + 3.4, pos.z - size.z * 0.5 - 0.06)
		yaw = PI
	else:
		sign_pos = Vector3(pos.x, SIDEWALK_H + 3.4, pos.z + size.z * 0.5 + 0.06)
		yaw = 0.0

	var sign_w: float = min(size.x, size.z) * 0.7
	var board := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(sign_w, 1.5)
	board.mesh = q
	var bmat := StandardMaterial3D.new()
	var sc: Color = SIGN_COLORS[rng.randi() % SIGN_COLORS.size()]
	bmat.albedo_color = sc
	bmat.emission_enabled = true
	bmat.emission = sc
	bmat.emission_energy_multiplier = 0.35
	board.material_override = bmat
	board.position = sign_pos
	board.rotation.y = yaw
	add_child(board)

	var label := Label3D.new()
	label.text = SHOP_NAMES[rng.randi() % SHOP_NAMES.size()]
	label.font = font
	label.font_size = 72
	label.pixel_size = 0.0075
	label.outline_size = 10
	label.outline_modulate = Color(0.05, 0.05, 0.05)
	label.position = sign_pos + Vector3(sin(yaw), 0, cos(yaw)) * 0.05
	label.rotation.y = yaw
	add_child(label)

func _scatter_props() -> void:
	# parked cars along the corniche and a few side streets
	var x := -HALF + 6.0
	while x < HALF:
		var car: PackedScene = CAR_SCENES[rng.randi() % CAR_SCENES.size()]
		var inst := car.instantiate()
		inst.position = Vector3(x, SIDEWALK_H, HALF + 1.5)
		inst.rotation.y = PI * 0.5 * (1 if rng.randf() < 0.5 else -1)
		add_child(inst)
		x += 11.0
	# a few cars parked right by the spawn so the street feels lived in
	for k in range(6):
		var car0: PackedScene = CAR_SCENES[k % CAR_SCENES.size()]
		var inst0 := car0.instantiate()
		inst0.position = Vector3(-31.5, 0.0, -70.0 + k * 11.0)
		inst0.rotation.y = 0.0
		add_child(inst0)
	for k in range(4):
		var car1: PackedScene = CAR_SCENES[(k + 2) % CAR_SCENES.size()]
		var inst1 := car1.instantiate()
		inst1.position = Vector3(-42.5, 0.0, -52.0 + k * 12.0)
		inst1.rotation.y = PI
		add_child(inst1)

	for i in range(26):
		var car: PackedScene = CAR_SCENES[rng.randi() % CAR_SCENES.size()]
		var inst := car.instantiate()
		var px := -HALF + rng.randf_range(0.0, HALF * 2.0)
		var pz := -HALF + rng.randf_range(0.0, HALF * 2.0)
		inst.position = Vector3(px, 0.0, pz)
		inst.rotation.y = rng.randf_range(0.0, TAU)
		add_child(inst)
	# trees on the pavements
	for i in range(60):
		var tree: PackedScene = TREE_SCENES[rng.randi() % TREE_SCENES.size()]
		var inst := tree.instantiate()
		var bx := -HALF + rng.randf_range(0.0, HALF * 2.0)
		var bz := -HALF + rng.randf_range(0.0, HALF * 2.0)
		inst.position = Vector3(bx, SIDEWALK_H, bz)
		inst.rotation.y = rng.randf_range(0.0, TAU)
		add_child(inst)

func _build_nile() -> void:
	var water := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(420, 190)
	pm.subdivide_width = 80
	pm.subdivide_depth = 40
	water.mesh = pm
	var wm := ShaderMaterial.new()
	wm.shader = water_shader
	water.material_override = wm
	water.position = Vector3(0, 0.05, HALF + 96.0)
	add_child(water)

	var cz := HALF + 6.0
	_add_box(Vector3(0, SIDEWALK_H * 0.5, cz), Vector3(HALF * 2 + 40, SIDEWALK_H, 12), Color(0.70, 0.68, 0.62), true)

	var rail := MultiMesh.new()
	rail.transform_format = MultiMesh.TRANSFORM_3D
	var post := BoxMesh.new()
	post.size = Vector3(0.12, 1.0, 0.12)
	rail.mesh = post
	var x := -HALF - 20.0
	var posts: Array[Transform3D] = []
	while x < HALF + 20.0:
		posts.append(Transform3D(Basis(), Vector3(x, SIDEWALK_H + 0.5, cz + 5.6)))
		x += 3.0
	rail.instance_count = posts.size()
	for k in range(posts.size()):
		rail.set_instance_transform(k, posts[k])
	var rmi := MultiMeshInstance3D.new()
	rmi.multimesh = rail
	rmi.material_override = _plain(Color(0.55, 0.56, 0.58), 0.5)
	add_child(rmi)
	_add_box(Vector3(0, SIDEWALK_H + 1.0, cz + 5.6), Vector3(HALF * 2 + 40, 0.08, 0.08), Color(0.55, 0.56, 0.58), false)

func _build_palms() -> void:
	var trunks := MultiMesh.new()
	trunks.transform_format = MultiMesh.TRANSFORM_3D
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.16
	cyl.bottom_radius = 0.28
	cyl.height = 5.5
	trunks.mesh = cyl

	var fronds := MultiMesh.new()
	fronds.transform_format = MultiMesh.TRANSFORM_3D
	var frond := CylinderMesh.new()
	frond.top_radius = 0.05
	frond.bottom_radius = 0.5
	frond.height = 2.4
	fronds.mesh = frond

	var tlist: Array[Transform3D] = []
	var flist: Array[Transform3D] = []
	for i in range(GRID):
		for j in range(GRID):
			var x0 := -HALF + i * CELL + ROAD * 0.5
			var z0 := -HALF + j * CELL + ROAD * 0.5
			for k in range(2):
				var px := x0 + (1.6 if k == 0 else BLOCK - 1.6)
				var pz := z0 + rng.randf_range(3.0, BLOCK - 3.0)
				var h := 5.5
				tlist.append(Transform3D(Basis(), Vector3(px, SIDEWALK_H + h * 0.5, pz)))
				for f in range(5):
					var ang := f * TAU / 5.0
					var b := Basis(Vector3.UP, ang) * Basis(Vector3.RIGHT, deg_to_rad(58.0))
					flist.append(Transform3D(b, Vector3(px + cos(ang) * 0.9, SIDEWALK_H + h - 0.1, pz - sin(ang) * 0.9)))
	trunks.instance_count = tlist.size()
	for k in range(tlist.size()):
		trunks.set_instance_transform(k, tlist[k])
	var tmi := MultiMeshInstance3D.new()
	tmi.multimesh = trunks
	tmi.material_override = _plain(Color(0.38, 0.30, 0.20), 0.95)
	add_child(tmi)

	fronds.instance_count = flist.size()
	for k in range(flist.size()):
		fronds.set_instance_transform(k, flist[k])
	var fmi := MultiMeshInstance3D.new()
	fmi.multimesh = fronds
	fmi.material_override = _plain(Color(0.24, 0.42, 0.20), 0.9)
	add_child(fmi)

func _build_lamps() -> void:
	var poles := MultiMesh.new()
	poles.transform_format = MultiMesh.TRANSFORM_3D
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.07
	cyl.bottom_radius = 0.1
	cyl.height = 6.5
	poles.mesh = cyl
	var list: Array[Transform3D] = []
	var light_spots: Array[Vector3] = []
	for i in range(GRID + 1):
		var p := -HALF + i * CELL
		var s := -HALF + 8.0
		while s < HALF:
			list.append(Transform3D(Basis(), Vector3(p + ROAD * 0.5 + 0.7, SIDEWALK_H + 3.25, s)))
			list.append(Transform3D(Basis(), Vector3(s, SIDEWALK_H + 3.25, p + ROAD * 0.5 + 0.7)))
			if abs(p) < HALF * 0.6 and abs(s) < HALF * 0.6 and light_spots.size() < 14:
				light_spots.append(Vector3(p + ROAD * 0.5 + 0.7, 6.2, s))
			s += 24.0
	poles.instance_count = list.size()
	for k in range(list.size()):
		poles.set_instance_transform(k, list[k])
	var pmi := MultiMeshInstance3D.new()
	pmi.multimesh = poles
	pmi.material_override = _plain(Color(0.30, 0.31, 0.33), 0.5)
	add_child(pmi)

	for sp in light_spots:
		var lamp := OmniLight3D.new()
		lamp.position = sp
		lamp.omni_range = 16.0
		lamp.light_energy = 0.0
		lamp.light_color = Color(1.0, 0.82, 0.55)
		add_child(lamp)
		lamp.set_meta("street_lamp", true)
