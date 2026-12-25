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
var _char: MeshCharacter
var _sprinting := false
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
	_char = MeshCharacter.new()
	_char.name = "Model"
	add_child(_char)
	_model = _char

func set_sfx(sfx: Sfx) -> void:
	_sfx = sfx

## animated version: crouch and swing in, then hide the body
var _enter_t := 0.0
var _enter_seat := Vector3.ZERO
var _enter_from := Vector3.ZERO
var _exit_from := Vector3.ZERO
var _enter_dur := 0.75
var _exit_t := 0.0
var _exit_spot := Vector3.ZERO
var _exit_dur := 0.55

func begin_enter(seat: Vector3) -> void:
	in_car = true
	active = false
	velocity = Vector3.ZERO
	_enter_seat = seat
	_enter_from = global_position
	_enter_t = 0.0001
	_model.visible = true
	set_collision_layer_value(1, false)
	set_collision_mask_value(1, false)
	_char.animate_action(0.0, "get_in")

func begin_exit(spot: Vector3, forward: Vector3) -> void:
	in_car = false
	active = false
	velocity = Vector3.ZERO
	_exit_spot = spot
	_exit_from = global_position
	_exit_t = 0.0001
	_model.visible = true
	set_collision_layer_value(1, false)
	set_collision_mask_value(1, false)
	var f := Vector3(forward.x, 0, forward.z).normalized()
	if f.length() > 0.1:
		_face_yaw = atan2(f.x, f.z)
		_model.rotation.y = _face_yaw
	_char.animate_action(0.0, "get_out")

func _run_car_anim(delta: float) -> void:
	if _enter_t > 0.0:
		_enter_t = minf(1.0, _enter_t + delta / _enter_dur)
		_char.animate_action(_enter_t, "get_in")
		# stay at the door while the leg swings in, then slide into the seat
		if _enter_t > 0.34:
			var k := smoothstep(0.34, 1.0, _enter_t)
			global_position = _enter_from.lerp(_enter_seat, k)
		if _enter_t > 0.82:
			# hide before the pose ends standing inside the cabin
			_model.visible = false
		if _enter_t >= 1.0:
			_enter_t = 0.0
	elif _exit_t > 0.0:
		_exit_t = minf(1.0, _exit_t + delta / _exit_dur)
		_model.visible = _exit_t > 0.30
		_char.animate_action(_exit_t, "get_out")
		var k2 := smoothstep(0.0, 0.62, _exit_t)
		global_position = _exit_from.lerp(_exit_spot, k2)
		if _exit_t >= 1.0:
			_exit_t = 0.0
			active = true
			set_collision_layer_value(1, true)
			set_collision_mask_value(1, true)
			_char.animate(0.0, 0.0, false)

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
	_run_car_anim(delta)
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
	_sprinting = sprinting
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
	if _char:
		_char.animate(delta, speed, _sprinting)
	if is_on_floor() and speed > 0.3:
		var s := sin(_char._phase if _char else 0.0)
		if signf(s) != signf(_step_prev) and _sfx and speed > 1.2:
			_sfx.play_thud(global_position, 0.18 + clampf(speed / RUN_SPEED, 0.0, 1.0) * 0.25)
		_step_prev = s
