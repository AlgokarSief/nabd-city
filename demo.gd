class_name Demo
extends Node
## Scripted playthrough used to record the showcase video. Not used in normal play.

var player: Player
var car: Car
var cam: CameraRig
var mission: Mission
var main: Node

var t := 0.0
var _stage := 0
var _shot_times := [1.2, 4.0, 8.0, 11.2, 14.6]
var _shot_i := 0
var _shot_dir := "/workspace/shots"
var _interact_t := -1.0
var _stop_t := -1.0

func setup(p: Player, c: Car, cam_ref: CameraRig, m: Mission, main_ref: Node) -> void:
	player = p
	car = c
	cam = cam_ref
	mission = m
	main = main_ref
	DirAccess.make_dir_recursive_absolute(_shot_dir)

var beat := ""
var _beat_fired := 0
var _beat_car: TrafficCar = null

func _process(delta: float) -> void:
	t += delta
	_take_shot()
	if beat == "":
		for a in OS.get_cmdline_args() + OS.get_cmdline_user_args():
			if a.begins_with("--beat="):
				beat = a.split("=")[1]
	if beat == "weapon":
		_beat_weapon(delta)
		return
	if beat == "car":
		_beat_car_steal(delta)
	if beat == "char":
		_beat_char(delta)
		return
	match _stage:
		0:
			cam.yaw = lerpf(cam.yaw, 0.18, delta * 1.6)
			if t > 0.7:
				_stage = 1
		1:
			if (t > 1.4 and t < 1.8) or (t > 2.2 and t < 2.6):
				Input.action_press("fire")
			else:
				Input.action_release("fire")
			if player.in_car:
				_release_move()
				Input.action_release("interact")
				_interact_t = -1.0
				_stage = 3
			else:
				_walk_to_car(delta)
		3:
			_drive(delta)
		4:
			_stop(delta)
		5:
			_walk_to_other_car(delta)
		6:
			_drive_other(delta)

func _release_move() -> void:
	for a in ["move_forward", "move_back", "move_left", "move_right", "sprint", "handbrake"]:
		Input.action_release(a)

func _walk_to_car(delta: float) -> void:
	var to := car.global_position - player.global_position
	to.y = 0.0
	var dist := to.length()
	var dir := to.normalized()
	cam.yaw = lerp_angle(cam.yaw, atan2(-dir.x, -dir.z), clampf(delta * 3.0, 0.0, 1.0))
	Input.action_press("move_forward")
	if dist > 4.0:
		Input.action_press("sprint")
	else:
		Input.action_release("sprint")
	if dist < 3.0:
		if _interact_t < 0.0:
			Input.action_press("interact")
			_interact_t = t
		elif t - _interact_t > 0.12:
			Input.action_release("interact")
			_interact_t = -1.0

func _drive(delta: float) -> void:
	var to := mission.target - car.global_position
	to.y = 0.0
	var dist := to.length()
	var fwd := car.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var err := wrapf(atan2(to.x, to.z) - atan2(fwd.x, fwd.z), -PI, PI)

	Input.action_release("move_left")
	Input.action_release("move_right")
	if err > 0.04:
		Input.action_press("move_left")
	elif err < -0.04:
		Input.action_press("move_right")

	var speed := car.linear_velocity.length()
	var want := 18.0 if absf(err) < 0.3 else 8.0
	if dist < 26.0:
		want = 9.0
	if dist < 12.0:
		want = 5.0
	if speed < want:
		Input.action_press("move_forward")
	else:
		Input.action_release("move_forward")

	if t > 10.4 or mission.deliveries >= 1:
		_release_move()
		_stage = 4

func _stop(delta: float) -> void:
	var speed := car.linear_velocity.length()
	if speed > 1.2:
		Input.action_press("move_back")
		Input.action_press("handbrake")
	else:
		Input.action_release("move_back")
		Input.action_press("handbrake")
		Input.action_release("handbrake")
		if _stop_t < 0.0:
			_stop_t = t
			_interact_t = -1.0
	if _stop_t > 0.0 and t - _stop_t > 0.9:
		Input.action_release("move_back")
		main._exit_car()
		_stage = 5

var _other: Car = null

func _walk_to_other_car(delta: float) -> void:
	Input.action_release("handbrake")
	if _other == null:
		var best := 1e9
		for c in main.cars:
			if c == car:
				continue
			var d: float = player.global_position.distance_to(c.global_position)
			if d < best:
				best = d
				_other = c
		if _other == null:
			return
	var to := _other.global_position - player.global_position
	to.y = 0.0
	var dist := to.length()
	var dir := to.normalized()
	cam.yaw = lerp_angle(cam.yaw, atan2(-dir.x, -dir.z), clampf(delta * 3.0, 0.0, 1.0))
	Input.action_press("move_forward")
	if dist > 5.0:
		Input.action_press("sprint")
	else:
		Input.action_release("sprint")
	if dist < 3.4:
		Input.action_release("move_forward")
		main._enter_car(_other)
		_stage = 6

func _drive_other(delta: float) -> void:
	if t > 24.0:
		return
	var to := mission.target - car.global_position
	to.y = 0.0
	var fwd := car.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var err := wrapf(atan2(to.x, to.z) - atan2(fwd.x, fwd.z), -PI, PI)
	Input.action_release("move_left")
	Input.action_release("move_right")
	if err > 0.05:
		Input.action_press("move_left")
	elif err < -0.05:
		Input.action_press("move_right")
	if car.linear_velocity.length() < 13.0:
		Input.action_press("move_forward")

func _take_shot() -> void:
	if _shot_i >= _shot_times.size():
		return
	if t >= _shot_times[_shot_i]:
		_shot_i += 1
		var img := get_viewport().get_texture().get_image()
		if img:
			img.save_png("%s/shot_%d.png" % [_shot_dir, _shot_i])
			print("shot %d at t=%.1f" % [_shot_i, t])


func _beat_weapon(_delta: float) -> void:
	cam.yaw = 0.55
	cam.pitch = -0.22
	player.active = false
	var shots := [1.0, 2.3, 3.6]
	while _beat_fired < shots.size() and t > float(shots[_beat_fired]):
		_beat_fired += 1
		var w = main.get("weapon")
		if w != null and cam != null:
			w.demo_shot(cam, 7.5)

func _beat_car_steal(_delta: float) -> void:
	if _beat_car == null:
		var tr = main.get("traffic")
		if tr != null and tr.cars.size() > 0:
			_beat_car = tr.cars[0]
			_beat_car.parked = true
			_beat_car.global_position = player.global_position + Vector3(0, 0, -3.4)
			_beat_car.rotation.y = PI
			cam.yaw = 0.0
			cam.pitch = -0.2
			# clear nearby traffic so the chase camera has open road behind the car
			for c in tr.cars:
				if c != _beat_car and c.global_position.distance_to(player.global_position) < 26.0:
					c.parked = true
					c.global_position += Vector3(0, 0, 80)
		return
	if t > 1.3 and t < 1.45:
		main._steal_traffic(_beat_car)
		# pull onto the open road facing down the street so the chase cam has room
		_beat_car.global_position += Vector3(6.5, 0, 0)
		_beat_car.rotation.y = 0.0
	if t > 2.2:
		Input.action_press("move_forward")
	if t > 3.2 and t < 4.6:
		Input.action_press("move_left")
	else:
		Input.action_release("move_left")


func _beat_char(_delta: float) -> void:
	cam.yaw = PI
	cam.pitch = -0.02
	var w = main.get("weapon")
	if w != null and w.get("_gun") != null:
		w._gun.visible = false
		w.set_process(false)
	if t < 3.0:
		player.active = false
	elif t < 7.0:
		player.active = true
		Input.action_press("move_forward")
		Input.action_release("sprint")
	elif t < 11.0:
		Input.action_press("move_forward")
		Input.action_press("sprint")
	else:
		Input.action_release("move_forward")
		Input.action_release("sprint")
