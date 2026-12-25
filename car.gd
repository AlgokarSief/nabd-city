class_name Car
extends VehicleBody3D
## Drivable car: VehicleBody3D with four wheels, arcade-friendly tuning.

const MAX_ENGINE_FORCE := 5400.0
const MAX_BRAKE := 14.0
const HANDBRAKE := 26.0
const STEER_LOW := 0.62
const STEER_HIGH := 0.16

var sfx: Sfx
var paint_color := Color(0.74, 0.13, 0.12)
var driver_in := false
var speed_kph := 0.0

var _wheels: Array[VehicleWheel3D] = []
var _wheel_spin: Array[Node3D] = []
var _brake_mat: StandardMaterial3D
var _head_mat: StandardMaterial3D
var _steer := 0.0

func _ready() -> void:
	mass = 1150.0
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, 0.32, 0.05)
	_build_collision()
	_build_wheels()
	_build_body()

func _build_collision() -> void:
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.88, 0.86, 4.28)
	col.shape = shape
	col.position = Vector3(0, 0.55, 0)
	add_child(col)

func _build_wheels() -> void:
	var positions := [
		Vector3(-0.86, 0.36, 1.34), Vector3(0.86, 0.36, 1.34),
		Vector3(-0.86, 0.36, -1.34), Vector3(0.86, 0.36, -1.34),
	]
	for i in positions.size():
		var w := VehicleWheel3D.new()
		w.position = positions[i]
		w.use_as_traction = i >= 2
		w.use_as_steering = i < 2
		w.wheel_radius = 0.36
		w.wheel_rest_length = 0.16
		w.suspension_travel = 0.24
		w.suspension_stiffness = 34.0
		w.damping_compression = 2.2
		w.damping_relaxation = 2.9
		w.wheel_friction_slip = 3.4
		w.suspension_max_force = 14000.0
		add_child(w)
		_wheels.append(w)

		var spin := Node3D.new()
		w.add_child(spin)
		_wheel_spin.append(spin)

		var mi := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.36
		cyl.bottom_radius = 0.36
		cyl.height = 0.26
		mi.mesh = cyl
		var rubber := StandardMaterial3D.new()
		rubber.albedo_color = Color(0.07, 0.07, 0.08)
		rubber.roughness = 0.92
		mi.material_override = rubber
		mi.rotation.z = PI * 0.5
		spin.add_child(mi)

		var rim := MeshInstance3D.new()
		var rcyl := CylinderMesh.new()
		rcyl.top_radius = 0.19
		rcyl.bottom_radius = 0.19
		rcyl.height = 0.28
		rim.mesh = rcyl
		var chrome := StandardMaterial3D.new()
		chrome.albedo_color = Color(0.72, 0.74, 0.78)
		chrome.metallic = 0.9
		chrome.roughness = 0.25
		rim.material_override = chrome
		rim.rotation.z = PI * 0.5
		spin.add_child(rim)

func _mat(c: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m

func _box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	_visual.add_child(mi)
	return mi

var _visual: Node3D

func _build_body() -> void:
	_visual = Node3D.new()
	_visual.rotation.y = PI
	add_child(_visual)
	var paint := _mat(paint_color, 0.22, 0.62)
	var glass := _mat(Color(0.06, 0.09, 0.12), 0.08, 0.5)
	var trim := _mat(Color(0.10, 0.10, 0.11), 0.55, 0.4)
	var chrome := _mat(Color(0.78, 0.79, 0.82), 0.2, 0.95)

	_box(Vector3(1.86, 0.52, 4.24), Vector3(0, 0.62, 0), paint)
	_box(Vector3(1.62, 0.46, 2.02), Vector3(0, 1.06, -0.12), glass)
	_box(Vector3(1.66, 0.14, 2.10), Vector3(0, 1.30, -0.12), paint)
	_box(Vector3(1.90, 0.16, 4.20), Vector3(0, 0.40, 0), trim)
	_box(Vector3(1.70, 0.12, 0.30), Vector3(0, 0.66, -2.14), chrome)
	_box(Vector3(1.70, 0.12, 0.30), Vector3(0, 0.66, 2.14), chrome)

	_head_mat = StandardMaterial3D.new()
	_head_mat.albedo_color = Color(1.0, 0.97, 0.88)
	_head_mat.emission_enabled = true
	_head_mat.emission = Color(1.0, 0.94, 0.78)
	_head_mat.emission_energy_multiplier = 1.6
	for s in [-1.0, 1.0]:
		_box(Vector3(0.42, 0.16, 0.10), Vector3(0.60 * s, 0.70, -2.13), _head_mat)

	_brake_mat = StandardMaterial3D.new()
	_brake_mat.albedo_color = Color(0.55, 0.05, 0.05)
	_brake_mat.emission_enabled = true
	_brake_mat.emission = Color(1.0, 0.12, 0.08)
	_brake_mat.emission_energy_multiplier = 0.25
	for s in [-1.0, 1.0]:
		_box(Vector3(0.40, 0.14, 0.10), Vector3(0.62 * s, 0.72, 2.13), _brake_mat)

	# headlight beams (off by default; on when driving)
	for s in [-1.0, 1.0]:
		var spot := SpotLight3D.new()
		spot.position = Vector3(0.60 * s, 0.70, -2.10)
		spot.rotation.y = PI
		spot.light_color = Color(1.0, 0.95, 0.82)
		spot.light_energy = 2.2
		spot.spot_range = 42.0
		spot.spot_angle = 32.0
		spot.shadow_enabled = false
		spot.visible = false
		_visual.add_child(spot)

func set_paint(c: Color) -> void:
	paint_color = c

func set_driver(v: bool) -> void:
	driver_in = v
	brake = 0.0
	engine_force = 0.0

func _physics_process(delta: float) -> void:
	speed_kph = linear_velocity.length() * 3.6
	# the body's nose is -Z (headlights sit at z=-2.13), so forward speed is
	# the component along -Z; positive engine_force pushes along +Z on this build
	var fs := 1.0 if OS.get_environment("OLD_CAM") != "" else -1.0
	var forward_speed := fs * linear_velocity.dot(global_transform.basis.z)
	var throttle := 0.0

	if driver_in:
		throttle = Input.get_action_strength("move_forward") - Input.get_action_strength("move_back")
		var steer_in := Input.get_action_strength("move_left") - Input.get_action_strength("move_right")
		var speed_factor := clampf(absf(forward_speed) / 38.0, 0.0, 1.0)
		var max_steer := lerpf(STEER_LOW, STEER_HIGH, speed_factor)
		_steer = lerpf(_steer, steer_in * max_steer, clampf(delta * 7.0, 0.0, 1.0))
		steering = _steer

		if throttle > 0.05:
			var falloff := clampf(1.0 - absf(forward_speed) / 46.0, 0.12, 1.0)
			engine_force = fs * MAX_ENGINE_FORCE * throttle * falloff
			brake = 0.0
		elif throttle < -0.05:
			if forward_speed > 1.0:
				engine_force = 0.0
				brake = MAX_BRAKE * absf(throttle)
			else:
				# reverse: throttle is negative, so this pushes backwards
				engine_force = fs * MAX_ENGINE_FORCE * 0.42 * throttle
				brake = 0.0
		else:
			engine_force = 0.0
			brake = 1.2

		if Input.is_action_pressed("handbrake"):
			brake = HANDBRAKE

		if Input.is_action_just_pressed("reset_vehicle"):
			reset_upright()

		if Input.is_action_just_pressed("horn") and sfx:
			sfx.play_horn(global_position)
	else:
		engine_force = 0.0
		brake = 6.0
		steering = lerpf(steering, 0.0, delta * 4.0)

	# keep the car planted at speed
	var spd := linear_velocity.length()
	if spd > 4.0:
		apply_central_force(-global_transform.basis.y * spd * spd * 2.2)

	for s in _wheel_spin:
		s.rotation.x -= forward_speed * delta / 0.36

	_brake_mat.emission_energy_multiplier = 2.4 if brake > 2.0 else 0.25
	if sfx:
		var rpm := clampf(absf(forward_speed) / 30.0, 0.0, 1.0)
		if throttle > 0.05:
			rpm = clampf(rpm + 0.18, 0.0, 1.0)
		sfx.set_engine(driver_in or absf(forward_speed) > 1.5, rpm)

func reset_upright() -> void:
	var t := global_transform
	var up := t.basis.y
	if up.dot(Vector3.UP) > 0.7:
		return
	var flat := Vector3(t.basis.z.x, 0.0, t.basis.z.z)
	if flat.length() < 0.1:
		flat = Vector3.FORWARD
	flat = flat.normalized()
	var new_basis := Basis(Vector3.UP, atan2(flat.x, flat.z))
	global_transform = Transform3D(new_basis, t.origin + Vector3.UP * 0.8)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
