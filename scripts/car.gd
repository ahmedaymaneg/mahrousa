extends VehicleBody3D

const MODEL := preload("res://assets/kenney/cars/sedan.glb")

var driver: Node3D = null
var wheels: Array[VehicleWheel3D] = []
var max_engine_force := 220.0
var max_brake := 18.0
var test_throttle := 0.0
var test_steer := 0.0

func _ready() -> void:
	mass = 1250.0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.9, 1.2, 3.3)
	cs.shape = box
	cs.position.y = 0.62
	add_child(cs)

	var model := MODEL.instantiate()
	var bounds := _bounds(model)
	var s: float = 1.95 / max(bounds.x, 0.1)
	model.scale = Vector3(s, s, s)
	model.position.y = -bounds.y * s * 0.5 + 0.32
	add_child(model)

	var wheel_positions := [
		Vector3(0.72, 0.32, 1.05), Vector3(-0.72, 0.32, 1.05),
		Vector3(0.72, 0.32, -1.05), Vector3(-0.72, 0.32, -1.05)
	]
	for i in range(wheel_positions.size()):
		var w := VehicleWheel3D.new()
		w.position = wheel_positions[i]
		w.wheel_radius = 0.31
		w.wheel_rest_length = 0.18
		w.suspension_travel = 0.25
		w.suspension_stiffness = 40.0
		w.suspension_max_force = 12000.0
		w.damping_compression = 2.2
		w.damping_relaxation = 2.6
		w.use_as_traction = i < 2
		w.use_as_steering = i < 2
		add_child(w)
		wheels.append(w)

	var light := SpotLight3D.new()
	light.position = Vector3(0, 0.7, 1.9)
	light.rotation = Vector3(deg_to_rad(-8), 0, 0)
	light.spot_range = 30.0
	light.light_energy = 0.0
	light.spot_angle = 32.0
	add_child(light)

func _bounds(root: Node) -> Vector3:
	var mn := Vector3(1e9, 1e9, 1e9)
	var mx := Vector3(-1e9, -1e9, -1e9)
	var stack: Array[Node] = [root]
	while stack.size() > 0:
		var n: Node = stack.pop_back()
		if n is MeshInstance3D and n.mesh != null:
			var aabb: AABB = n.mesh.get_aabb()
			for i in range(8):
				var p: Vector3 = n.transform * aabb.get_endpoint(i)
				mn = Vector3(min(mn.x, p.x), min(mn.y, p.y), min(mn.z, p.z))
				mx = Vector3(max(mx.x, p.x), max(mx.y, p.y), max(mx.z, p.z))
		for c in n.get_children():
			stack.append(c)
	return mx - mn

func _physics_process(delta: float) -> void:
	if driver == null:
		engine_force = 0.0
		brake = 3.0
		steering = 0.0
		return
	var throttle := test_throttle
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		throttle += 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		throttle -= 1.0
	var steer := test_steer
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		steer += 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		steer -= 1.0

	steering = lerp(steering, steer * 0.45, delta * 4.0)
	if throttle > 0.1:
		engine_force = max_engine_force * throttle
		brake = 0.0
	elif throttle < -0.1:
		engine_force = 0.0
		brake = max_brake
	else:
		engine_force = 0.0
		brake = 2.0
	if Input.is_key_pressed(KEY_SPACE):
		brake = max_brake * 1.5
