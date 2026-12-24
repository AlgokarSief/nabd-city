class_name Weapon
extends Node3D
## Stylised foam-dart blaster: bright, soft, no gore. A hit makes a puff and startles people.

const RANGE := 45.0
const COOLDOWN := 0.28

var player: Player
var peds: Pedestrians
var _gun: Node3D
var _muzzle: MeshInstance3D
var _tracer: MeshInstance3D
var _cool := 0.0
var _sfx: Sfx

func setup(p: Player, sfx_ref: Sfx) -> void:
	player = p
	_sfx = sfx_ref
	_build()

func _mat(c: Color, rough := 0.5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m

func _build() -> void:
	_gun = Node3D.new()
	_gun.position = Vector3(0.30, 1.10, -0.22)
	_gun.rotation.y = PI * 0.5
	player.add_child(_gun)

	var body := MeshInstance3D.new()
	var bb := BoxMesh.new()
	bb.size = Vector3(0.10, 0.13, 0.34)
	body.mesh = bb
	body.material_override = _mat(Color(0.95, 0.55, 0.10), 0.4)
	_gun.add_child(body)

	var barrel := MeshInstance3D.new()
	var br := CylinderMesh.new()
	br.top_radius = 0.045
	br.bottom_radius = 0.05
	br.height = 0.26
	barrel.mesh = br
	barrel.material_override = _mat(Color(0.20, 0.55, 0.85), 0.35)
	barrel.rotation.x = PI * 0.5
	barrel.position = Vector3(0, 0.01, -0.28)
	_gun.add_child(barrel)

	var grip := MeshInstance3D.new()
	var gb := BoxMesh.new()
	gb.size = Vector3(0.07, 0.18, 0.09)
	grip.mesh = gb
	grip.material_override = _mat(Color(0.15, 0.15, 0.18), 0.6)
	grip.position = Vector3(0, -0.14, 0.06)
	_gun.add_child(grip)

	_muzzle = MeshInstance3D.new()
	var ms := SphereMesh.new()
	ms.radius = 0.09
	ms.height = 0.18
	_muzzle.mesh = ms
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(1.0, 0.95, 0.6)
	mm.emission_enabled = true
	mm.emission = Color(1.0, 0.9, 0.4)
	mm.emission_energy_multiplier = 4.0
	_muzzle.material_override = mm
	_muzzle.position = Vector3(0, 0.01, -0.42)
	_muzzle.visible = false
	_gun.add_child(_muzzle)

	_tracer = MeshInstance3D.new()
	var tb := BoxMesh.new()
	tb.size = Vector3(0.16, 0.16, 1.0)
	_tracer.mesh = tb
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Color(1.0, 0.85, 0.35)
	tm.emission_enabled = true
	tm.emission = Color(1.0, 0.8, 0.3)
	tm.emission_energy_multiplier = 6.0
	tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tracer.material_override = tm
	_tracer.visible = false
	add_child(_tracer)

func _process(delta: float) -> void:
	_cool = maxf(0.0, _cool - delta)
	if _gun and player:
		_gun.visible = not player.in_car

func demo_shot(camera: Camera3D, dist: float) -> void:
	var fwd := -camera.global_transform.basis.z
	fwd = fwd.rotated(Vector3.UP, -0.42)
	var to := camera.global_position + fwd * dist
	to.y = _muzzle.global_position.y + 0.1
	var muzzle_pos := _muzzle.global_position
	_tracer.global_position = (muzzle_pos + to) * 0.5
	_tracer.look_at(to, Vector3.UP)
	_tracer.scale = Vector3(1, 1, maxf(0.2, muzzle_pos.distance_to(to)))
	_tracer.visible = true
	_muzzle.visible = true
	var tw := create_tween()
	tw.tween_interval(1.1)
	tw.tween_callback(func():
		_tracer.visible = false
		_muzzle.visible = false)
	_puff(to)
	if _sfx:
		_sfx.play_pop(muzzle_pos)

func try_fire(camera: Camera3D) -> void:
	if _cool > 0.0 or player == null or player.in_car:
		return
	_cool = COOLDOWN
	var from := camera.global_position
	var to := from + -camera.global_transform.basis.z * RANGE

	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.exclude = [player.get_rid()]
	var hit := space.intersect_ray(q)
	var end := to
	if not hit.is_empty():
		end = hit.position
		_puff(end)

	var muzzle_pos := _muzzle.global_position
	var mid := (muzzle_pos + end) * 0.5
	_tracer.global_position = mid
	if muzzle_pos.distance_to(end) > 0.2:
		_tracer.look_at(end, Vector3.UP)
	_tracer.scale = Vector3(1, 1, maxf(0.1, muzzle_pos.distance_to(end)))
	_tracer.visible = true
	_muzzle.visible = true
	var tw := create_tween()
	tw.tween_interval(1.1)
	tw.tween_callback(func():
		_tracer.visible = false
		_muzzle.visible = false)

	if _sfx:
		_sfx.play_pop(muzzle_pos)

func _puff(at: Vector3) -> void:
	var root := Node3D.new()
	get_tree().current_scene.add_child(root)
	root.global_position = at
	for i in 14:
		var b := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.5
		s.height = 1.0
		b.mesh = s
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.55, 0.85, 1.0, 0.85)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.emission_enabled = true
		m.emission = Color(0.4, 0.75, 1.0)
		m.emission_energy_multiplier = 3.2
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		b.material_override = m
		root.add_child(b)
		var dir := Vector3(randf_range(-1, 1), randf_range(0.1, 1), randf_range(-1, 1)).normalized()
		var t := create_tween()
		t.set_parallel(true)
		t.tween_property(b, "position", dir * randf_range(0.8, 1.8), 0.6)
		t.tween_property(b, "scale", Vector3.ONE * 0.15, 0.6)
	var cleanup := create_tween()
	cleanup.tween_interval(0.85)
	cleanup.tween_callback(root.queue_free)

	var flash := OmniLight3D.new()
	flash.light_color = Color(0.6, 0.85, 1.0)
	flash.light_energy = 6.0
	flash.omni_range = 8.0
	root.add_child(flash)
	var ft := create_tween()
	ft.tween_property(flash, "light_energy", 0.0, 0.35)
	if peds:
		peds.startle(at, 7.0)
