extends Node3D
## A realistic Egyptian street, built to real dimensions in metres.
##
## Everything here is procedural geometry driven by photographic PBR textures
## (ambientCG, CC0), so the whole street keeps one coherent look and one texel
## density instead of mixing unrelated model packs.
##
## Street axis: X. Road centred on z = 0, pavements at |z| = 5.5 .. 9.5,
## building fronts at |z| = 9.5.

const FLOOR_H := 3.1          # storey height, metres
const SHOP_H := 4.2           # ground floor with shops
const PAVE_W := 4.0           # pavement width
const ROAD_HALF := 5.5        # road half width
const KERB_H := 0.15
const STREET_HALF := 84.0     # street runs from -84 to +84 in X

# Cairo wall colours: painted plaster over concrete, sun faded.
const WALLS := [
	Color(0.87, 0.82, 0.71), Color(0.84, 0.74, 0.57), Color(0.86, 0.78, 0.70),
	Color(0.80, 0.82, 0.75), Color(0.85, 0.85, 0.82), Color(0.78, 0.82, 0.85),
	Color(0.88, 0.77, 0.66),
]

const SHOP_NAMES := [
	"كشري التحرير", "كافيه النيل", "صيدلية العزبي", "شاورما الشام",
	"سوبر ماركت", "مخبز الفجر", "موبايلات النور", "حلاق الأسطى",
	"ملابس رجالي", "عصير فريش", "جيم الأبطال", "مطعم بحري",
	"بقالة الحاج سيد", "مكتبة الأمل", "فرن التونسي", "ورشة نجارة",
]

var rng := RandomNumberGenerator.new()
var font: Font
var _mat_cache := {}

# per-street instance lists, flushed into MultiMeshes at the end
var _glass: Array[Transform3D] = []
var _frames: Array[Transform3D] = []
var _win_frames: Array[Transform3D] = []
var _sills: Array[Transform3D] = []
var _slabs: Array[Transform3D] = []
var _parapets: Array[Transform3D] = []
var _acs: Array[Transform3D] = []
var _tanks: Array[Transform3D] = []
var _dishes: Array[Transform3D] = []
var _bars: Array[Transform3D] = []
var _shop_glass: Array[Transform3D] = []
var _shutters: Array[Transform3D] = []
var _interiors: Array[Transform3D] = []
var _awnings: Array[Transform3D] = []
var _awning_cols: Array[Color] = []

func build() -> void:
	rng.seed = 20261211
	font = load("res://fonts/Cairo.ttf")
	_build_ground()
	_build_kerbs()
	_build_markings()
	_build_row(-1.0)
	_build_row(1.0)
	_flush_multimeshes()
	_build_street_furniture()

# ------------------------------------------------------------------ materials

func _tex(base: String, tile_m: float, tint := Color(1, 1, 1), triplanar := true) -> StandardMaterial3D:
	var key := "t_%s_%.1f_%s_%s" % [base, tile_m, tint.to_html(), triplanar]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.albedo_texture = load(_tex_path(base, "color"))
	m.normal_enabled = true
	m.normal_texture = load(_tex_path(base, "normal"))
	m.normal_scale = 0.18
	var rough_path := _tex_path(base, "rough")
	if rough_path != "":
		m.roughness_texture = load(rough_path)
	m.roughness = 0.92
	if triplanar:
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
	var s := 1.0 / tile_m
	m.uv1_scale = Vector3(s, s, s)
	_mat_cache[key] = m
	return m

func _tex_path(base: String, kind: String) -> String:
	for folder in ["res://assets/textures", "res://assets/textures_real"]:
		var p := "%s/%s_%s.jpg" % [folder, base, kind]
		if ResourceLoader.exists(p):
			return p
	return ""

func _plain(c: Color, rough := 0.9) -> StandardMaterial3D:
	var key := "p_%s_%.2f" % [c.to_html(), rough]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	_mat_cache[key] = m
	return m

func _glass_mat() -> StandardMaterial3D:
	if _mat_cache.has("glass"):
		return _mat_cache["glass"]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.07, 0.09, 0.11)
	m.roughness = 0.12
	m.metallic = 0.35
	m.metallic_specular = 0.7
	_mat_cache["glass"] = m
	return m

# ------------------------------------------------------------------ street base

func _build_ground() -> void:
	# road
	var road := MeshInstance3D.new()
	var rp := PlaneMesh.new()
	rp.size = Vector2(STREET_HALF * 2.0, ROAD_HALF * 2.0)
	road.mesh = rp
	var rm := _tex("Road012A", 3.0, Color(0.34, 0.33, 0.32), false)
	rm.uv1_scale = Vector3(STREET_HALF * 2.0 / 3.0, ROAD_HALF * 2.0 / 3.0, 1)
	road.material_override = rm
	add_child(road)

	# pavements both sides
	for side in [-1.0, 1.0]:
		var pav := MeshInstance3D.new()
		var pp := PlaneMesh.new()
		pp.size = Vector2(STREET_HALF * 2.0, PAVE_W)
		pav.mesh = pp
		var pm := _tex("Concrete034", 1.6, Color(0.74, 0.72, 0.68), false)
		pm.uv1_scale = Vector3(STREET_HALF * 2.0 / 1.6, PAVE_W / 1.6, 1)
		pav.material_override = pm
		pav.position = Vector3(0, KERB_H, side * (ROAD_HALF + PAVE_W * 0.5))
		add_child(pav)

	# ground behind the buildings so there is no void
	var back := MeshInstance3D.new()
	var bp := PlaneMesh.new()
	bp.size = Vector2(STREET_HALF * 2.0 + 200.0, 400.0)
	back.mesh = bp
	var bm := _tex("Ground054", 4.0, Color(0.55, 0.50, 0.42), false)
	bm.uv1_scale = Vector3(bp.size.x / 4.0, bp.size.y / 4.0, 1)
	back.material_override = bm
	back.position = Vector3(0, -0.02, 0)
	add_child(back)

	# one collision slab under the whole street so the player can walk on it
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(STREET_HALF * 2.0 + 200.0, 1.0, 400.0)
	cs.shape = shape
	body.add_child(cs)
	body.position = Vector3(0, -0.5 + KERB_H, 0)
	add_child(body)

func _build_kerbs() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var bm := BoxMesh.new()
	bm.size = Vector3(1.0, 1.0, 1.0)
	mm.mesh = bm
	var list: Array[Transform3D] = []
	for side in [-1.0, 1.0]:
		list.append(Transform3D(Basis().scaled(Vector3(STREET_HALF * 2.0, KERB_H, 0.28)),
			Vector3(0, KERB_H * 0.5, side * (ROAD_HALF + 0.14))))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mm.instance_count = list.size()
	for i in range(list.size()):
		mm.set_instance_transform(i, list[i])
	mmi.material_override = _tex("Concrete034", 1.2, Color(0.70, 0.68, 0.63), true)
	add_child(mmi)

func _build_markings() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := BoxMesh.new()
	q.size = Vector3(1.0, 0.01, 0.12)
	mm.mesh = q
	var list: Array[Transform3D] = []
	var x := -STREET_HALF + 2.0
	while x < STREET_HALF:
		list.append(Transform3D(Basis().scaled(Vector3(3.0, 1.0, 1.0)), Vector3(x, 0.012, 0)))
		x += 8.0
	mm.instance_count = list.size()
	for i in range(list.size()):
		mm.set_instance_transform(i, list[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _plain(Color(0.80, 0.78, 0.70), 0.85)
	add_child(mmi)

# ------------------------------------------------------------------ buildings

func _build_row(side: float) -> void:
	var x := -STREET_HALF + 1.0
	while x < STREET_HALF - 6.0:
		var w := rng.randf_range(12.0, 20.0)
		if x + w > STREET_HALF:
			w = STREET_HALF - x
		var floors := rng.randi_range(4, 7)
		var depth := rng.randf_range(12.0, 16.0)
		var colour: Color = WALLS[rng.randi() % WALLS.size()]
		_building(Vector3(x + w * 0.5, 0.0, side * (PAVE_W + ROAD_HALF + depth * 0.5)), w, depth, floors, side, colour)
		x += w + rng.randf_range(0.0, 1.2)

func _building(centre: Vector3, w: float, depth: float, floors: int, side: float, colour: Color) -> void:
	var total_h := SHOP_H + float(floors) * FLOOR_H
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(w, total_h, depth)
	body.mesh = bm
	body.material_override = _tex("Plaster006", 1.2, colour, true)
	body.position = centre + Vector3(0, total_h * 0.5, 0)
	add_child(body)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = bm.size
	var sb := StaticBody3D.new()
	sb.position = body.position
	sb.add_child(cs)
	cs.shape = shape
	add_child(sb)

	# the facade that faces the street
	var face_z := centre.z - side * depth * 0.5      # front plane
	var outward := -side                              # direction the facade faces
	_facade(centre.x, face_z, w, floors, outward)

	# roof furniture: parapet, water tanks, dishes
	var roof_y := total_h
	_parapet(centre.x, face_z, w, depth, roof_y, outward)
	var tank_count := rng.randi_range(1, 3)
	for i in range(tank_count):
		var tx := centre.x + rng.randf_range(-w * 0.4, w * 0.4)
		var tz := centre.z + rng.randf_range(-depth * 0.3, depth * 0.3)
		_tanks.append(Transform3D(Basis(), Vector3(tx, roof_y + 0.7, tz)))
	for i in range(rng.randi_range(1, 4)):
		var dx := centre.x + rng.randf_range(-w * 0.45, w * 0.45)
		var dz := centre.z + rng.randf_range(-depth * 0.35, depth * 0.35)
		_dishes.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3(0.55, 0.55, 0.55)),
			Vector3(dx, roof_y + 0.9, dz)))

func _facade(cx: float, face_z: float, w: float, floors: int, outward: float) -> void:
	# ground floor: shop front, sign band, awning
	var shop_h := 2.9
	var bays := maxi(1, int(w / 4.6))
	var bay_w := w / float(bays)
	for b in range(bays):
		var bx := cx - w * 0.5 + bay_w * (float(b) + 0.5)
		var opening := bay_w - 1.0
		# dark shop interior behind glass
		_shop_glass.append(Transform3D(
			Basis(Vector3.UP, PI if outward < 0 else 0.0).scaled(Vector3(opening, shop_h, 1.0)),
			Vector3(bx, KERB_H + shop_h * 0.5, face_z + outward * 0.06)))
		# some shops are shuttered (Cairo midday)
		if rng.randf() < 0.35:
			_shutters.append(Transform3D(
				Basis(Vector3.UP, PI if outward < 0 else 0.0).scaled(Vector3(opening, shop_h, 1.0)),
				Vector3(bx, KERB_H + shop_h * 0.5, face_z + outward * 0.12)))
		# lit shop interior set back from the opening
		_interiors.append(Transform3D(
			Basis(Vector3.UP, PI if outward < 0 else 0.0).scaled(Vector3(opening - 0.25, shop_h - 0.35, 1.0)),
			Vector3(bx, KERB_H + shop_h * 0.5 - 0.05, face_z - outward * 0.45)))
		# fabric awning over most shop fronts
		if rng.randf() < 0.6:
			var tilt := Basis(Vector3.RIGHT, deg_to_rad(-10.0))
			var aw := Basis(Vector3.UP, PI if outward < 0 else 0.0) * tilt
			_awnings.append(Transform3D(aw.scaled(Vector3(opening + 0.6, 0.10, 1.15)),
				Vector3(bx, KERB_H + shop_h - 0.12, face_z + outward * 0.52)))
			var cols := [Color(0.72, 0.16, 0.13), Color(0.14, 0.42, 0.28), Color(0.90, 0.88, 0.82), Color(0.18, 0.30, 0.50)]
			_awning_cols.append(cols[rng.randi() % cols.size()])
		# sign band above the shop
		var sign := Label3D.new()
		sign.text = SHOP_NAMES[rng.randi() % SHOP_NAMES.size()]
		sign.font = font
		sign.font_size = 128
		sign.pixel_size = 0.0028
		sign.modulate = Color(0.98, 0.96, 0.90)
		sign.outline_size = 0
		sign.position = Vector3(bx, KERB_H + shop_h + 0.55, face_z + outward * 0.22)
		sign.rotation.y = PI if outward < 0 else 0.0
		sign.no_depth_test = false
		add_child(sign)
		# sign board behind the text
		var board := MeshInstance3D.new()
		var bq := QuadMesh.new()
		bq.size = Vector2(opening + 0.6, 0.9)
		board.mesh = bq
		board.material_override = _plain(_sign_colour(), 0.8)
		board.position = Vector3(bx, KERB_H + shop_h + 0.55, face_z + outward * 0.18)
		board.rotation.y = PI if outward < 0 else 0.0
		add_child(board)

	# upper floors: window grid
	var win_w := 1.15
	var win_h := 1.45
	var cols := maxi(2, int(w / 2.7))
	var col_w := w / float(cols)
	for f in range(floors):
		var floor_y := SHOP_H + float(f) * FLOOR_H
		for c in range(cols):
			var wx := cx - w * 0.5 + col_w * (float(c) + 0.5)
			var wy := floor_y + 1.35
			var balc := rng.randf() < 0.55
			_window(wx, wy, face_z, outward, win_w, win_h, balc)
			if rng.randf() < 0.28:
				_acs.append(Transform3D(Basis(Vector3.UP, PI if outward < 0 else 0.0).scaled(Vector3(0.78, 0.55, 0.32)),
					Vector3(wx + col_w * 0.34, wy - 0.75, face_z + outward * 0.22)))

func _window(wx: float, wy: float, face_z: float, outward: float, w: float, h: float, balcony: bool) -> void:
	var yaw := PI if outward < 0 else 0.0
	var basis := Basis(Vector3.UP, yaw)
	# recessed glass
	_glass.append(Transform3D(basis.scaled(Vector3(w, h, 1.0)), Vector3(wx, wy, face_z + outward * 0.04)))
	# frame: four thin bars around the opening
	var t := 0.09
	var zf := face_z + outward * 0.10
	_win_frames.append(Transform3D(basis.scaled(Vector3(w + 2.0 * t, t, 0.14)), Vector3(wx, wy + h * 0.5 + t * 0.5, zf)))
	_win_frames.append(Transform3D(basis.scaled(Vector3(w + 2.0 * t, t, 0.14)), Vector3(wx, wy - h * 0.5 - t * 0.5, zf)))
	_win_frames.append(Transform3D(basis.scaled(Vector3(t, h, 0.14)), Vector3(wx - w * 0.5 - t * 0.5, wy, zf)))
	_win_frames.append(Transform3D(basis.scaled(Vector3(t, h, 0.14)), Vector3(wx + w * 0.5 + t * 0.5, wy, zf)))
	_win_frames.append(Transform3D(basis.scaled(Vector3(0.05, h, 0.12)), Vector3(wx, wy, zf)))
	# sill
	_sills.append(Transform3D(basis.scaled(Vector3(w + 0.3, 0.07, 0.20)), Vector3(wx, wy - h * 0.5 - 0.06, face_z + outward * 0.08)))
	if balcony:
		# slab, parapet and a couple of railings
		_slabs.append(Transform3D(basis.scaled(Vector3(w + 0.9, 0.14, 1.1)), Vector3(wx, wy - h * 0.5 - 0.20, face_z + outward * 0.55)))
		_parapets.append(Transform3D(basis.scaled(Vector3(w + 0.9, 0.85, 0.10)), Vector3(wx, wy - h * 0.5 + 0.24, face_z + outward * 1.06)))
		# metal railing on top of the parapet, plus side returns
		var rail_y := wy - h * 0.5 + 0.66
		var rail_z := face_z + outward * 1.06
		_bars.append(Transform3D(basis.scaled(Vector3(w + 0.9, 0.05, 0.06)), Vector3(wx, rail_y + 0.42, rail_z)))
		var nb := int((w + 0.9) / 0.16)
		for bi in range(nb + 1):
			var bx := wx - (w + 0.9) * 0.5 + float(bi) * 0.16
			_bars.append(Transform3D(basis.scaled(Vector3(0.03, 0.42, 0.03)), Vector3(bx, rail_y + 0.21, rail_z)))
		_bars.append(Transform3D(basis.scaled(Vector3(0.03, 0.42, 1.0)), Vector3(wx - (w + 0.9) * 0.5 + 0.02, rail_y + 0.21, face_z + outward * 0.55)))
		_bars.append(Transform3D(basis.scaled(Vector3(0.03, 0.42, 1.0)), Vector3(wx + (w + 0.9) * 0.5 - 0.02, rail_y + 0.21, face_z + outward * 0.55)))

func _parapet(cx: float, face_z: float, w: float, depth: float, roof_y: float, outward: float) -> void:
	var back_z := face_z - outward * depth
	_parapets.append(Transform3D(Basis().scaled(Vector3(w, 0.95, 0.25)), Vector3(cx, roof_y + 0.47, face_z + outward * 0.1)))
	_parapets.append(Transform3D(Basis().scaled(Vector3(w, 0.95, 0.25)), Vector3(cx, roof_y + 0.47, back_z)))
	_parapets.append(Transform3D(Basis().scaled(Vector3(0.25, 0.95, depth)), Vector3(cx - w * 0.5, roof_y + 0.47, (face_z + back_z) * 0.5)))
	_parapets.append(Transform3D(Basis().scaled(Vector3(0.25, 0.95, depth)), Vector3(cx + w * 0.5, roof_y + 0.47, (face_z + back_z) * 0.5)))

func _sign_colour() -> Color:
	var palette := [
		Color(0.72, 0.20, 0.13), Color(0.10, 0.28, 0.42), Color(0.10, 0.34, 0.22),
		Color(0.52, 0.16, 0.12), Color(0.20, 0.20, 0.22), Color(0.62, 0.46, 0.10),
		Color(0.86, 0.84, 0.78),
	]
	return palette[rng.randi() % palette.size()]

# ------------------------------------------------------------------ batching

func _flush_multimeshes() -> void:
	_quad_batch("Glass", _glass, _glass_mat())
	_box_batch("WinFrames", _win_frames, _plain(Color(0.93, 0.92, 0.88), 0.55))
	_quad_batch("ShopGlass", _shop_glass, _glass_mat())
	_quad_batch("Shutters", _shutters, _tex("Metal032", 1.4, Color(0.55, 0.55, 0.56), true))
	_box_batch("Sills", _sills, _plain(Color(0.86, 0.85, 0.80), 0.85))
	_box_batch("Slabs", _slabs, _plain(Color(0.80, 0.79, 0.74), 0.9))
	_box_batch("Parapets", _parapets, _plain(Color(0.82, 0.80, 0.74), 0.9))
	_box_batch("ACs", _acs, _plain(Color(0.86, 0.86, 0.84), 0.7))
	_box_batch("Bars", _bars, _plain(Color(0.30, 0.31, 0.33), 0.55))
	_interior_batch()
	_awning_batch()
	_tank_batch()
	_dish_batch()

func _quad_batch(name_: String, list: Array[Transform3D], mat: Material) -> void:
	if list.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 1.0)
	mm.mesh = q
	mm.instance_count = list.size()
	for i in range(list.size()):
		mm.set_instance_transform(i, list[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = name_
	mmi.multimesh = mm
	mmi.material_override = mat
	add_child(mmi)

func _box_batch(name_: String, list: Array[Transform3D], mat: Material) -> void:
	if list.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var b := BoxMesh.new()
	b.size = Vector3(1.0, 1.0, 1.0)
	mm.mesh = b
	mm.instance_count = list.size()
	for i in range(list.size()):
		mm.set_instance_transform(i, list[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = name_
	mmi.multimesh = mm
	mmi.material_override = mat
	add_child(mmi)

func _interior_batch() -> void:
	if _interiors.is_empty():
		return
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.35, 0.26, 0.16)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.78, 0.48)
	m.emission_energy_multiplier = 0.55
	m.roughness = 0.9
	_quad_batch("ShopInteriors", _interiors, m)

func _awning_batch() -> void:
	if _awnings.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var b := BoxMesh.new()
	b.size = Vector3(1.0, 1.0, 1.0)
	mm.mesh = b
	mm.instance_count = _awnings.size()
	for i in range(_awnings.size()):
		mm.set_instance_transform(i, _awnings[i])
		mm.set_instance_color(i, _awning_cols[i])
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.85
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Awnings"
	mmi.multimesh = mm
	mmi.material_override = m
	add_child(mmi)

func _tank_batch() -> void:
	if _tanks.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.55
	cyl.bottom_radius = 0.55
	cyl.height = 1.4
	cyl.radial_segments = 12
	mm.mesh = cyl
	mm.instance_count = _tanks.size()
	for i in range(_tanks.size()):
		mm.set_instance_transform(i, _tanks[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Tanks"
	mmi.multimesh = mm
	mmi.material_override = _plain(Color(0.10, 0.11, 0.12), 0.55)
	add_child(mmi)

func _dish_batch() -> void:
	if _dishes.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.0
	cyl.bottom_radius = 0.7
	cyl.height = 0.22
	cyl.radial_segments = 14
	mm.mesh = cyl
	mm.instance_count = _dishes.size()
	for i in range(_dishes.size()):
		mm.set_instance_transform(i, _dishes[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Dishes"
	mmi.multimesh = mm
	mmi.material_override = _plain(Color(0.78, 0.77, 0.74), 0.6)
	add_child(mmi)

# ------------------------------------------------------------------ furniture

func _build_street_furniture() -> void:
	# lamp posts along both pavements, Cairo style: tall pole with a single arm
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var pole := CylinderMesh.new()
	pole.top_radius = 0.07
	pole.bottom_radius = 0.10
	pole.height = 7.0
	pole.radial_segments = 10
	mm.mesh = pole
	var list: Array[Transform3D] = []
	var x := -STREET_HALF + 8.0
	while x < STREET_HALF:
		for side in [-1.0, 1.0]:
			list.append(Transform3D(Basis(), Vector3(x, KERB_H + 3.5, side * (ROAD_HALF + 0.6))))
		x += 22.0
	mm.instance_count = list.size()
	for i in range(list.size()):
		mm.set_instance_transform(i, list[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _plain(Color(0.28, 0.29, 0.30), 0.5)
	add_child(mmi)

	# kerbside bins and bollards for a lived-in feel
	for i in range(14):
		var bx := rng.randf_range(-STREET_HALF + 4.0, STREET_HALF - 4.0)
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var bin := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.30
		cm.bottom_radius = 0.26
		cm.height = 0.95
		bin.mesh = cm
		bin.material_override = _plain(Color(0.18, 0.26, 0.20), 0.8)
		bin.position = Vector3(bx, KERB_H + 0.48, side * (ROAD_HALF + 1.0))
		add_child(bin)
