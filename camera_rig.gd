class_name CameraRig
extends Camera3D
## One camera for both modes: orbit on foot, chase behind the car.

enum Mode { FOOT, CAR }

var player
var car
var city
var mode: int = Mode.FOOT
var yaw := 0.0
var pitch := -0.22
var orbit := 0.0

var _car_heading := Vector3.FORWARD

var _pos := Vector3.ZERO
var _look := Vector3.ZERO
var _inited := false

func setup(p, c, city_ref) -> void:
	player = p
	car = c
	city = city_ref
	player.cam = self
	fov = 72.0
	near = 0.08
	far = 1500.0
	current = true

func enter_foot(snap := false) -> void:
	mode = Mode.FOOT
	orbit = 0.0
	if snap:
		_inited = false

func enter_car() -> void:
	mode = Mode.CAR
	orbit = 0.0
	# start already behind the car: no swing round from wherever the camera was
	if car:
		var f: Vector3 = -car.global_transform.basis.z
		f.y = 0.0
		if f.length() > 0.05:
			_car_heading = f.normalized()
	_inited = false

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * 0.0032
		pitch = clampf(pitch - event.relative.y * 0.0028, -1.05, 0.5)
		if mode == Mode.CAR:
			orbit -= event.relative.x * 0.0032

func _process(delta: float) -> void:
	var pivot: Vector3
	var desired: Vector3
	var look: Vector3
	var stiff := 9.0

	if mode == Mode.FOOT:
		pivot = player.global_position + Vector3.UP * 1.62
		var rot := Basis.from_euler(Vector3(pitch, yaw, 0.0))
		desired = pivot + rot * Vector3(0.0, 0.0, 4.4)
		look = pivot + rot * Vector3(0.0, 0.0, -3.0)
		stiff = 9.0
		fov = lerpf(fov, 72.0, 1.0 - exp(-4.0 * delta))
	else:
		var fwd: Vector3 = -car.global_transform.basis.z
		fwd.y = 0.0
		if fwd.length() < 0.05:
			fwd = Vector3.FORWARD
		fwd = fwd.normalized()
		_car_heading = _car_heading.lerp(fwd, 1.0 - exp(-7.0 * delta))
		if _car_heading.length() < 0.05:
			_car_heading = fwd
		_car_heading = _car_heading.normalized()
		var spd := clampf(absf(car.speed_kph), 0.0, 170.0)
		orbit = lerpf(orbit, 0.0, 1.0 - exp(-1.6 * delta))
		var dist := 8.6 + spd * 0.016
		var height := 3.6 + spd * 0.007
		pivot = car.global_position + Vector3.UP * 1.25
		var offset: Vector3 = -_car_heading * dist + Vector3.UP * height
		offset = Basis(Vector3.UP, orbit) * offset
		desired = car.global_position + offset
		look = car.global_position + Vector3.UP * 1.5 + _car_heading * 7.5
		stiff = 7.5
		fov = lerpf(fov, 72.0 + clampf(spd * 0.12, 0.0, 12.0), 1.0 - exp(-3.0 * delta))

	var excl: Array[RID] = []
	if mode == Mode.FOOT and player:
		excl.append(player.get_rid())
	elif car:
		excl.append(car.get_rid())
	var clipped := _clip_against_world(pivot, desired, excl)
	var cam_dist := pivot.distance_to(clipped)
	if cam_dist < 3.2:
		# squeezed by a wall: rise over it instead of sitting inside geometry
		clipped.y += (3.2 - cam_dist) * 0.9
	desired = clipped
	if mode == Mode.CAR and car and desired.y < car.global_position.y + 2.4:
		desired.y = car.global_position.y + 2.4

	if not _inited:
		_pos = desired
		_look = look
		_inited = true
	else:
		_pos = _pos.lerp(desired, 1.0 - exp(-stiff * delta))
		_look = _look.lerp(look, 1.0 - exp(-stiff * 1.3 * delta))

	global_position = _pos
	if _pos.distance_to(_look) > 0.05:
		look_at(_look, Vector3.UP)

func _clip_against_world(from: Vector3, to: Vector3, excl: Array[RID]) -> Vector3:
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.exclude = excl
	q.collision_mask = 3  # world + camera occluders (trees)
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return to
	var p: Vector3 = hit.position + (from - to).normalized() * 0.35
	return p
