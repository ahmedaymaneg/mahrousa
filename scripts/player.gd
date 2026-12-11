extends CharacterBody3D

const WALK_SPEED := 3.4
const RUN_SPEED := 7.0
const JUMP_VELOCITY := 5.4
const GRAVITY := 22.0

var cam_pivot: Node3D
var spring: SpringArm3D
var camera: Camera3D
var yaw := 0.0
var pitch := -0.12
var mouse_sens := 0.0028
var body_root: Node3D
var leg_l: Node3D
var leg_r: Node3D
var arm_l: Node3D
var arm_r: Node3D
var phase := 0.0

func _ready() -> void:
	_build_collision()
	_build_body()
	_build_camera()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _build_collision() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.75
	col.shape = cap
	col.position.y = 0.9
	add_child(col)

func _mat(color: Color, rough := 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	return m

func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(color)
	mi.position = pos
	parent.add_child(mi)
	return mi

func _capsule(parent: Node3D, radius: float, height: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = radius
	cm.height = height
	mi.mesh = cm
	mi.material_override = _mat(color)
	mi.position = pos
	parent.add_child(mi)
	return mi

func _build_body() -> void:
	body_root = Node3D.new()
	add_child(body_root)
	var skin := Color(0.78, 0.58, 0.40)
	var shirt := Color(0.24, 0.29, 0.36)
	var pants := Color(0.16, 0.17, 0.20)
	var shoes := Color(0.08, 0.08, 0.09)

	var torso := Node3D.new()
	torso.position.y = 1.02
	body_root.add_child(torso)
	_capsule(torso, 0.19, 0.72, Vector3(0, 0.18, 0), shirt)
	var head := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.115
	sm.height = 0.26
	head.mesh = sm
	head.material_override = _mat(skin, 0.6)
	head.position = Vector3(0, 0.62, 0)
	torso.add_child(head)
	_box(torso, Vector3(0.2, 0.07, 0.2), Vector3(0, 0.70, 0), Color(0.09, 0.07, 0.06))

	arm_l = Node3D.new()
	arm_l.position = Vector3(0.24, 0.50, 0)
	torso.add_child(arm_l)
	_capsule(arm_l, 0.055, 0.58, Vector3(0, -0.28, 0), shirt)
	arm_r = Node3D.new()
	arm_r.position = Vector3(-0.24, 0.50, 0)
	torso.add_child(arm_r)
	_capsule(arm_r, 0.055, 0.58, Vector3(0, -0.28, 0), shirt)

	leg_l = Node3D.new()
	leg_l.position = Vector3(0.10, 0.95, 0)
	body_root.add_child(leg_l)
	_capsule(leg_l, 0.08, 0.86, Vector3(0, -0.45, 0), pants)
	_box(leg_l, Vector3(0.12, 0.08, 0.26), Vector3(0, -0.88, 0.05), shoes)
	leg_r = Node3D.new()
	leg_r.position = Vector3(-0.10, 0.95, 0)
	body_root.add_child(leg_r)
	_capsule(leg_r, 0.08, 0.86, Vector3(0, -0.45, 0), pants)
	_box(leg_r, Vector3(0.12, 0.08, 0.26), Vector3(0, -0.88, 0.05), shoes)

func _build_camera() -> void:
	cam_pivot = Node3D.new()
	cam_pivot.position.y = 1.5
	add_child(cam_pivot)
	spring = SpringArm3D.new()
	spring.spring_length = 4.6
	spring.margin = 0.25
	var shape := SphereShape3D.new()
	shape.radius = 0.28
	spring.shape = shape
	spring.rotation.x = pitch
	cam_pivot.add_child(spring)
	camera = Camera3D.new()
	camera.fov = 72.0
	camera.current = true
	spring.add_child(camera)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * mouse_sens
		pitch = clamp(pitch - event.relative.y * mouse_sens, -1.15, 0.55)
		cam_pivot.rotation.y = yaw
		spring.rotation.x = pitch
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	if Input.is_key_pressed(KEY_SPACE) and is_on_floor():
		velocity.y = JUMP_VELOCITY

	var input_dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		input_dir.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		input_dir.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		input_dir.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		input_dir.x += 1.0
	input_dir = input_dir.normalized()

	var basis := cam_pivot.global_transform.basis
	var dir := (basis.x * input_dir.x + basis.z * input_dir.y)
	dir.y = 0.0
	dir = dir.normalized()

	var running := Input.is_key_pressed(KEY_SHIFT)
	var speed := RUN_SPEED if running else WALK_SPEED
	var target := dir * speed
	velocity.x = move_toward(velocity.x, target.x, 30.0 * delta)
	velocity.z = move_toward(velocity.z, target.z, 30.0 * delta)

	move_and_slide()

	var flat_speed := Vector2(velocity.x, velocity.z).length()
	if flat_speed > 0.15:
		var target_yaw := atan2(dir.x, dir.z)
		body_root.rotation.y = lerp_angle(body_root.rotation.y, target_yaw, delta * 10.0)
	phase += flat_speed * delta * 2.6
	var amp: float = clamp(flat_speed / RUN_SPEED, 0.0, 1.0)
	var swing := sin(phase)
	leg_l.rotation.x = -swing * 0.7 * amp
	leg_r.rotation.x = swing * 0.7 * amp
	arm_l.rotation.x = swing * 0.6 * amp
	arm_r.rotation.x = -swing * 0.6 * amp
	body_root.position.y = abs(sin(phase * 2.0)) * 0.02 * amp
