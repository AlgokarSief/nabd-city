class_name Player
extends CharacterBody3D
## Third-person character: acceleration, sprint, jump, procedural walk cycle.

const WALK_SPEED := 4.4
const RUN_SPEED := 8.8
const GROUND_ACCEL := 32.0
const AIR_ACCEL := 6.0
const JUMP_VELOCITY := 6.6
const GRAVITY := 22.0

var cam: CameraRig
var in_car := false
var active := true

var _model: Node3D
var _torso: Node3D
var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _phase := 0.0
var _step_prev := 0.0
var _sfx: Sfx
var _face_yaw := 0.0

func _ready() -> void:
	_build_collision()
	_build_model()

func _build_collision() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.78
	col.shape = cap
	col.position = Vector3(0, 0.89, 0)
	add_child(col)
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(50.0)

func _mat(c: Color, rough := 0.8, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m

func _box(size: Vector3, pos: Vector3, mat: Material, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func _build_model() -> void:
	_model = Node3D.new()
	_model.name = "Model"
	add_child(_model)

	var jacket := _mat(Color(0.16, 0.30, 0.38))
	var shirt := _mat(Color(0.78, 0.20, 0.18))
	var pants := _mat(Color(0.15, 0.16, 0.19))
	var skin := _mat(Color(0.72, 0.53, 0.40), 0.65)
	var shoe := _mat(Color(0.09, 0.09, 0.10), 0.6)
	var hair := _mat(Color(0.09, 0.07, 0.06), 0.9)

	_torso = Node3D.new()
	_torso.position = Vector3(0, 1.02, 0)
	_model.add_child(_torso)

	_box(Vector3(0.50, 0.60, 0.29), Vector3(0, 0.16, 0), jacket, _torso)
	_box(Vector3(0.30, 0.44, 0.30), Vector3(0, 0.20, -0.01), shirt, _torso)
	_box(Vector3(0.13, 0.13, 0.10), Vector3(0, 0.34, 0.16), skin, _torso)  # neck

	var head := Node3D.new()
	head.position = Vector3(0, 0.58, 0)
	_torso.add_child(head)
	_box(Vector3(0.26, 0.30, 0.26), Vector3.ZERO, skin, head)
	_box(Vector3(0.27, 0.10, 0.27), Vector3(0, 0.13, 0), hair, head)
	_box(Vector3(0.27, 0.06, 0.10), Vector3(0, 0.05, 0.12), hair, head)

	for s in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(0.31 * s, 0.40, 0)
		_torso.add_child(arm)
		_box(Vector3(0.13, 0.46, 0.15), Vector3(0, -0.21, 0), jacket, arm)
		_box(Vector3(0.11, 0.13, 0.13), Vector3(0, -0.50, 0), skin, arm)
		_arms.append(arm)

		var leg := Node3D.new()
		leg.position = Vector3(0.12 * s, 0.92, 0)
		_model.add_child(leg)
		_box(Vector3(0.16, 0.82, 0.18), Vector3(0, -0.41, 0), pants, leg)
		_box(Vector3(0.17, 0.11, 0.26), Vector3(0, -0.86, 0.03), shoe, leg)
		_legs.append(leg)

	# small backpack so the silhouette reads from behind
	_box(Vector3(0.30, 0.34, 0.14), Vector3(0, 0.18, -0.21), _mat(Color(0.20, 0.20, 0.22)), _torso)

func set_sfx(sfx: Sfx) -> void:
	_sfx = sfx

func enter_car() -> void:
	in_car = true
	active = false
	velocity = Vector3.ZERO
	_model.visible = false
	set_collision_layer_value(1, false)
	set_collision_mask_value(1, false)

func exit_car(pos: Vector3, forward: Vector3) -> void:
	in_car = false
	active = true
	global_position = pos
	_model.visible = true
	set_collision_layer_value(1, true)
	set_collision_mask_value(1, true)
	var f := Vector3(forward.x, 0, forward.z).normalized()
	if f.length() > 0.1:
		_face_yaw = atan2(f.x, f.z)
		_model.rotation.y = _face_yaw
	velocity = Vector3.ZERO

func _physics_process(delta: float) -> void:
	if in_car:
		return

	var input_dir := Vector2.ZERO
	if active:
		input_dir.x = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
		input_dir.y = Input.get_action_strength("move_forward") - Input.get_action_strength("move_back")
	var dir := Vector3.ZERO
	if input_dir.length() > 0.01 and cam != null:
		var basis_yaw := Basis(Vector3.UP, cam.yaw)
		dir = (basis_yaw * Vector3(input_dir.x, 0, -input_dir.y)).normalized()

	var sprinting := active and Input.is_action_pressed("sprint") and input_dir.y > 0.1
	var target_speed := (RUN_SPEED if sprinting else WALK_SPEED)
	var target := dir * target_speed * clampf(input_dir.length(), 0.0, 1.0)

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
		velocity.x = move_toward(velocity.x, target.x, AIR_ACCEL * delta)
		velocity.z = move_toward(velocity.z, target.z, AIR_ACCEL * delta)
	else:
		var accel := GROUND_ACCEL if dir.length() > 0.01 else GROUND_ACCEL * 1.4
		velocity.x = move_toward(velocity.x, target.x, accel * delta)
		velocity.z = move_toward(velocity.z, target.z, accel * delta)
		if active and Input.is_action_just_pressed("jump"):
			velocity.y = JUMP_VELOCITY
			if _sfx:
				_sfx.play_thud(global_position, 0.35)

	move_and_slide()
	_animate(delta)

func _animate(delta: float) -> void:
	var horiz := Vector2(velocity.x, velocity.z)
	var speed := horiz.length()
	if speed > 0.25:
		var want := atan2(velocity.x, velocity.z)
		_face_yaw = lerp_angle(_face_yaw, want, clampf(delta * 12.0, 0.0, 1.0))
	_model.rotation.y = _face_yaw

	if is_on_floor() and speed > 0.3:
		_phase += delta * (2.6 + speed * 0.9)
		var amp := clampf(speed / RUN_SPEED, 0.15, 1.0)
		var s := sin(_phase)
		_legs[0].rotation.x = s * 0.72 * amp
		_legs[1].rotation.x = -s * 0.72 * amp
		_arms[0].rotation.x = -s * 0.55 * amp
		_arms[1].rotation.x = s * 0.55 * amp
		_torso.position.y = 1.02 + absf(cos(_phase)) * 0.035 * amp
		_torso.rotation.x = -0.06 * amp
		# footstep on each half cycle
		if signf(s) != signf(_step_prev) and _sfx and speed > 1.2:
			_sfx.play_thud(global_position, 0.18 + amp * 0.25)
		_step_prev = s
	else:
		var t := Time.get_ticks_msec() * 0.001
		for i in 2:
			_legs[i].rotation.x = lerpf(_legs[i].rotation.x, 0.0, delta * 8.0)
			_arms[i].rotation.x = lerpf(_arms[i].rotation.x, 0.0, delta * 8.0)
		_torso.position.y = 1.02 + sin(t * 1.6) * 0.006
		_torso.rotation.x = lerpf(_torso.rotation.x, 0.0, delta * 6.0)
