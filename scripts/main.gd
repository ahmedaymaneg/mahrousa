extends Node3D

const CityScript = preload("res://scripts/city.gd")
const PlayerScript = preload("res://scripts/player.gd")
const CarScript = preload("res://scripts/car.gd")
const RealStreetScript = preload("res://scripts/real_street.gd")

var city: Node3D
var player: CharacterBody3D
var sun: DirectionalLight3D
var env: Environment
var sky_mat: ProceduralSkyMaterial
var time_of_day := 16.5
var car: VehicleBody3D
var driving := false
var _e_was_down := false
var clock_label: Label
var hint_label: Label
var _frames := 0
var _shot_path := ""
var _spawn := Vector3(-58, 1.4, -58)
var _spawn_yaw := 0.0
var _drive_test := false
var _lamps: Array[OmniLight3D] = []
var _wall_mats: Array[ShaderMaterial] = []
var _real := false
var _spawn_given := false
var _pano_sky: PanoramaSkyMaterial

const DAY_TOP := Color(0.13, 0.32, 0.62)
const DAY_HORIZON := Color(0.70, 0.79, 0.88)
const NIGHT_TOP := Color(0.02, 0.03, 0.07)
const NIGHT_HORIZON := Color(0.06, 0.09, 0.15)

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			_shot_path = a.substr(7)
		if a.begins_with("--time="):
			time_of_day = float(a.substr(7))
		if a.begins_with("--spawn="):
			_spawn_given = true
			var parts := a.substr(8).split(",")
			_spawn = Vector3(float(parts[0]), 1.4, float(parts[1]))
		if a == "--drive":
			_drive_test = true
		if a == "--real":
			_real = true
		if a.begins_with("--yaw="):
			_spawn_yaw = float(a.substr(6))
	_build_environment()
	if _real:
		city = RealStreetScript.new()
		city.name = "RealStreet"
		add_child(city)
		city.build()
		if not _spawn_given:
			_spawn = Vector3(-46.0, 1.4, -7.2)
			_spawn_yaw = -PI * 0.5
	else:
		city = CityScript.new()
		city.name = "City"
		add_child(city)
		city.build()
		_collect_city_nodes()
	player = PlayerScript.new()
	player.name = "Player"
	add_child(player)
	player.global_position = _spawn
	player.yaw = _spawn_yaw
	player.cam_pivot.rotation.y = _spawn_yaw
	car = CarScript.new()
	car.name = "Car"
	add_child(car)
	car.global_position = Vector3(-58, 0.4, -76)
	car.rotation.y = PI

	_build_hud()
	_update_time()

func _collect_city_nodes() -> void:
	for child in city.get_children():
		if child is OmniLight3D:
			_lamps.append(child)
	for key in city.mat_cache.keys():
		if str(key).begins_with("w_"):
			_wall_mats.append(city.mat_cache[key])

func _build_environment() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sun_angle_max = 18.0
	sky_mat.sun_curve = 0.12
	sky_mat.sky_top_color = DAY_TOP
	sky_mat.sky_horizon_color = DAY_HORIZON
	sky_mat.ground_bottom_color = Color(0.16, 0.15, 0.13)
	sky_mat.ground_horizon_color = Color(0.70, 0.72, 0.72)
	if _real:
		_pano_sky = PanoramaSkyMaterial.new()
		_pano_sky.panorama = load("res://assets/hdri/cairo_sky_2k.hdr")
		_pano_sky.energy_multiplier = 1.0
		sky.sky_material = _pano_sky
	else:
		sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.9
	env.fog_enabled = true
	env.fog_density = 0.0022
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.fog_light_color = Color(0.78, 0.76, 0.70) if _real else Color(0.72, 0.78, 0.86)
	if _real:
		env.fog_density = 0.0032
		env.fog_sky_affect = 0.12
		env.fog_light_color = Color(0.84, 0.79, 0.70)
		env.tonemap_exposure = 0.70
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.60, 0.58, 0.54)
		env.ambient_light_energy = 1.15
	we.environment = env
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 180.0
	sun.shadow_bias = 0.04
	add_child(sun)

	if _real:
		# weak bounce fill so the shadow side of the street is not black
		var fill := DirectionalLight3D.new()
		fill.rotation = Vector3(deg_to_rad(-20.0), deg_to_rad(62.0), 0.0)
		fill.light_energy = 0.35
		fill.light_color = Color(0.85, 0.87, 0.95)
		fill.shadow_enabled = false
		add_child(fill)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	clock_label = Label.new()
	clock_label.position = Vector2(20, 16)
	clock_label.add_theme_font_size_override("font_size", 22)
	layer.add_child(clock_label)
	hint_label = Label.new()
	hint_label.position = Vector2(20, 620)
	hint_label.text = "WASD للحركة  |  Shift للجري  |  الماوس للكاميرا  |  Esc لتحرير الماوس"
	hint_label.add_theme_font_size_override("font_size", 18)
	layer.add_child(hint_label)

	var credits := Label.new()
	credits.text = "3D: Kenney (CC0)  |  Textures: ambientCG (CC0)  |  Font: Cairo (OFL)"
	credits.add_theme_font_size_override("font_size", 14)
	credits.modulate = Color(1, 1, 1, 0.55)
	credits.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	credits.position = Vector2(760, 690)
	layer.add_child(credits)

func _update_time() -> void:
	if _real:
		sun.rotation = Vector3(deg_to_rad(-48.0), deg_to_rad(-118.0), 0.0)
		sun.light_energy = 1.55
		sun.light_color = Color(1.0, 0.94, 0.84)
		sun.shadow_blur = 1.2
		return
	var t: float = fmod(time_of_day, 24.0)
	var theta := (t - 6.0) / 12.0 * PI
	var elev := sin(theta)
	sun.rotation = Vector3(-theta, deg_to_rad(28.0), 0.0)
	var day: float = clamp(elev * 3.0, 0.0, 1.0)
	var golden: float = clamp(1.0 - abs(elev) * 6.0, 0.0, 1.0)
	sun.light_energy = lerp(0.02, 0.85, day)
	sun.light_color = Color(1.0, lerp(0.62, 0.97, day), lerp(0.42, 0.90, day))
	sky_mat.sky_top_color = NIGHT_TOP.lerp(DAY_TOP, day)
	sky_mat.sky_horizon_color = NIGHT_HORIZON.lerp(DAY_HORIZON, day).lerp(Color(0.98, 0.58, 0.30), golden * 0.85)
	env.ambient_light_energy = lerp(0.10, 0.38, day)
	env.fog_light_color = sky_mat.sky_horizon_color
	for lamp in _lamps:
		lamp.light_energy = (1.0 - day) * 2.4
	for m in _wall_mats:
		m.set_shader_parameter("window_emission", (1.0 - day) * 1.1)

func _handle_vehicle() -> void:
	var e_down := Input.is_key_pressed(KEY_E)
	if e_down and not _e_was_down:
		if driving:
			driving = false
			car.driver = null
			player.visible = true
			player.global_position = car.global_position + car.global_transform.basis.x * 2.6 + Vector3(0, 1.0, 0)
		elif player.global_position.distance_to(car.global_position) < 6.0:
			driving = true
			car.driver = player
			player.visible = false
	_e_was_down = e_down
	if driving:
		player.global_position = car.global_position + Vector3(0, 1.2, 0)
		player.cam_pivot.global_position = car.global_position + Vector3(0, 2.3, 0)

func _process(delta: float) -> void:
	_handle_vehicle()
	time_of_day = fmod(time_of_day + delta * (24.0 / (24.0 * 60.0)), 24.0)
	_update_time()
	var h := int(time_of_day)
	var mi := int((time_of_day - h) * 60.0)
	clock_label.text = "%02d:%02d" % [h, mi]
	_frames += 1
	if _drive_test and _frames == 8:
		driving = true
		car.driver = player
		car.test_throttle = 1.0
		car.test_steer = 0.12
		player.visible = false
	if _shot_path != "" and _frames == (55 if _drive_test else 45):
		var img := get_viewport().get_texture().get_image()
		img.save_png(_shot_path)
		print("SHOT ", _shot_path)
		print("DEBUG player=", player.global_position, " city_children=", city.get_child_count())
		var c3d: Camera3D = get_viewport().get_camera_3d()
		print("DEBUG cam=", c3d.global_position, " far=", c3d.far, " fov=", c3d.fov)
		get_tree().quit()
