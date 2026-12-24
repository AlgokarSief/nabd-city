class_name Mission
extends Node3D
## Delivery loop: a marker somewhere in the city, a countdown, money when you reach it.

var city: City
var hud: HUD
var sfx: Sfx
var car: Car
var player: Player

var target := Vector3.ZERO
var money := 0
var deliveries := 0
var time_left := 0.0
var time_total := 85.0
var active := false

var _marker: Node3D
var _ring: MeshInstance3D
var _beam: MeshInstance3D
var _gem: MeshInstance3D
var _t := 0.0
var _wait := 0.0
var _rng := RandomNumberGenerator.new()

func setup(c: City, h: HUD, s: Sfx, car_ref: Car, player_ref: Player) -> void:
	city = c
	hud = h
	sfx = s
	car = car_ref
	player = player_ref
	_rng.seed = 99117
	_build_marker()
	_new_target()

func _build_marker() -> void:
	_marker = Node3D.new()
	add_child(_marker)

	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(1.0, 0.82, 0.38)
	gold.emission_enabled = true
	gold.emission = Color(1.0, 0.74, 0.26)
	gold.emission_energy_multiplier = 3.0
	gold.roughness = 0.4

	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.9
	torus.outer_radius = 2.5
	torus.rings = 32
	torus.ring_segments = 12
	_ring.mesh = torus
	_ring.material_override = gold
	_ring.position = Vector3(0, 0.09, 0)
	_marker.add_child(_ring)

	_gem = MeshInstance3D.new()
	var gem := BoxMesh.new()
	gem.size = Vector3(0.55, 0.55, 0.55)
	_gem.mesh = gem
	_gem.material_override = gold
	_gem.position = Vector3(0, 3.4, 0)
	_marker.add_child(_gem)

	var beam_mat := StandardMaterial3D.new()
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam_mat.albedo_color = Color(1.0, 0.78, 0.32, 0.22)
	beam_mat.emission_enabled = true
	beam_mat.emission = Color(1.0, 0.72, 0.28)
	beam_mat.emission_energy_multiplier = 2.2

	_beam = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.9
	cyl.bottom_radius = 1.6
	cyl.height = 26.0
	cyl.cap_top = false
	cyl.cap_bottom = false
	_beam.mesh = cyl
	_beam.material_override = beam_mat
	_beam.position = Vector3(0, 13.0, 0)
	_marker.add_child(_beam)

	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.78, 0.4)
	light.light_energy = 2.2
	light.omni_range = 14.0
	light.position = Vector3(0, 2.4, 0)
	_marker.add_child(light)

func _new_target() -> void:
	var from := car.global_position
	var p := Vector3(-3.0, 0.0, -30.0) if deliveries == 0 else city.random_road_point(from, 55.0, 190.0)
	if p.distance_to(from) < 30.0:
		p = from + Vector3(-3.0, 0, -70.0)
	p.y = 0.0
	target = p
	_marker.global_position = target
	active = true
	time_left = time_total
	hud.set_objective("وصّل الطلب")
	hud.set_timer(1.0)

func _process(delta: float) -> void:
	_t += delta
	_ring.rotation.y += delta * 0.8
	_gem.rotation.y += delta * 1.6
	_gem.position.y = 3.4 + sin(_t * 2.0) * 0.25
	_beam.visible = active
	if active:
		var cam_pos := Vector3.ZERO
		var vp := get_viewport()
		if vp and vp.get_camera_3d():
			cam_pos = vp.get_camera_3d().global_position
		var near := clampf((cam_pos.distance_to(target) - 7.0) / 16.0, 0.0, 1.0)
		var mat := _beam.material_override as StandardMaterial3D
		if mat:
			mat.albedo_color.a = 0.22 * near

	var pos := car.global_position if player != null and player.in_car else (player.global_position if player else car.global_position)
	var dist := pos.distance_to(target)
	hud.set_distance(dist, active)

	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_new_target()
		return

	if not active:
		return

	time_left -= delta
	hud.set_timer(clampf(time_left / time_total, 0.0, 1.0))

	if dist < 6.5:
		_deliver()
	elif time_left <= 0.0:
		active = false
		hud.flash("فات الوقت، طلب جديد", 1.4)
		_wait = 1.4
		hud.set_objective("طلب جديد جاي")

func _deliver() -> void:
	active = false
	deliveries += 1
	var bonus := int(maxf(0.0, time_left)) * 2
	money += 120 + bonus
	hud.set_money(money)
	hud.set_objective("تم التوصيل  ·  %d طلب" % deliveries)
	hud.set_distance(0.0, false)
	hud.flash("+%d ج.م" % (120 + bonus), 1.5)
	if sfx:
		sfx.play_chime()
	_wait = 1.6

func on_enter_car() -> void:
	if deliveries == 0 and active:
		hud.flash("روح على العلامة الذهبية", 2.0)
