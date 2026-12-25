class_name Mission
extends Node3D
## Delivery loop with four offer types: timed, fragile, chained stops, long haul.
## A board on the sidewalk by the start lets the player pick which one to run.

enum Kind { TIMED, FRAGILE, CHAIN, LONG }

const BOARD_RANGE := 7.0
const OFFERS := [
	{"kind": Kind.TIMED, "title": "توصيل بوقت", "pay": "٢٢٠ + بونص وقت", "hint": "الطلب لازم يوصل قبل ما الوقت يخلص"},
	{"kind": Kind.FRAGILE, "title": "توصيل هش", "pay": "٣٠٠ حسب سلامة الشحنة", "hint": "الشحنة بتتكسر لو جريت بسرعة أو خبطت"},
	{"kind": Kind.CHAIN, "title": "متسلسل", "pay": "٦٧٠ لثلاث محطات", "hint": "ثلاث محطات ورا بعض بالترتيب"},
	{"kind": Kind.LONG, "title": "مشوار طويل", "pay": "١٨٠ + المسافة", "hint": "مشوار بعيد، الأجرة بتزيد مع المسافة"},
]

var city: City
var hud: HUD
var sfx: Sfx
var car: Car
var player: Player

var money := 0
var deliveries := 0
var active := false
var kind := Kind.TIMED
var target := Vector3.ZERO
var time_left := 0.0
var time_total := 60.0
var cargo := 1.0
var stops_done := 0
var stops_total := 1
var pay_total := 0
var last_pay := 0
var trip_distance := 0.0

var _marker: Node3D
var _ring: MeshInstance3D
var _beam: MeshInstance3D
var _gem: MeshInstance3D
var _board_pos := Vector3.ZERO
var _board_label: Label3D
var _t := 0.0
var _wait := 0.0
var _idle := 0.0
var _prev_speed := 0.0
var _flip_lock := 0.0
var _rng := RandomNumberGenerator.new()

func setup(c: City, h: HUD, s: Sfx, car_ref: Car, player_ref: Player) -> void:
	city = c
	hud = h
	sfx = s
	car = car_ref
	player = player_ref
	_rng.seed = 99117
	_build_marker()
	_build_board()
	hud.set_deliveries(0)
	start_mission(Kind.TIMED)

# ---------------------------------------------------------------- markers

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

# ---------------------------------------------------------------- offers board

func _build_board() -> void:
	var base := Vector3(-9.4, 0.0, 15.6)
	base.y = city.ground_height_at(base)
	_board_pos = base

	var post_mat := StandardMaterial3D.new()
	post_mat.albedo_color = Color(0.22, 0.24, 0.28)
	post_mat.roughness = 0.8
	var panel_mat := StandardMaterial3D.new()
	panel_mat.albedo_color = Color(0.09, 0.11, 0.15)
	panel_mat.roughness = 0.6

	for sx in [-1.05, 1.05]:
		var post := MeshInstance3D.new()
		var pb := BoxMesh.new()
		pb.size = Vector3(0.14, 2.4, 0.14)
		post.mesh = pb
		post.material_override = post_mat
		post.position = base + Vector3(sx, 1.2, 0)
		add_child(post)

	var panel := MeshInstance3D.new()
	var pbox := BoxMesh.new()
	pbox.size = Vector3(2.5, 1.6, 0.1)
	panel.mesh = pbox
	panel.material_override = panel_mat
	panel.position = base + Vector3(0, 1.85, 0)
	add_child(panel)

	var font := FontFile.new()
	if font.load_dynamic_font("res://Cairo-Regular.ttf") != OK:
		font = null

	var label := Label3D.new()
	label.text = "لوحة العروض\n\n1  توصيل بوقت\n2  توصيل هش\n3  متسلسل\n4  مشوار طويل"
	label.font_size = 80
	label.pixel_size = 0.0052
	label.modulate = Color(1.0, 0.93, 0.72)
	label.outline_size = 12
	label.outline_modulate = Color(0, 0, 0, 0.85)
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	if font != null:
		label.font = font
	label.position = base + Vector3(0, 1.85, 0.07)
	label.rotation.y = 0.0
	add_child(label)
	_board_label = label

	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.86, 0.6)
	glow.light_energy = 1.1
	glow.omni_range = 7.0
	glow.position = base + Vector3(0, 2.0, 0.8)
	add_child(glow)

func board_near(pos: Vector3) -> bool:
	return pos.distance_to(_board_pos) < BOARD_RANGE

func accept_offer(i: int) -> void:
	if i < 0 or i >= OFFERS.size():
		return
	if active:
		hud.flash("خلص المهمة الحالية الأول", 1.6)
		return
	start_mission(OFFERS[i]["kind"])

# ---------------------------------------------------------------- mission start

func start_mission(k: int) -> void:
	kind = k
	active = true
	cargo = 1.0
	stops_done = 0
	_flip_lock = 0.0
	var from := car.global_position

	match k:
		Kind.TIMED:
			stops_total = 1
			time_total = 65.0
			pay_total = 220
			target = _pick_point(from, 70.0, 190.0)
			hud.set_objective("توصيل بوقت  ·  وصّل قبل ما الوقت يخلص")
		Kind.FRAGILE:
			stops_total = 1
			time_total = 85.0
			pay_total = 300
			target = _pick_point(from, 80.0, 200.0)
			hud.set_objective("توصيل هش  ·  حافظ على الشحنة")
		Kind.CHAIN:
			stops_total = 3
			time_total = 130.0
			pay_total = 670
			target = _pick_point(from, 45.0, 120.0)
			hud.set_objective("متسلسل  ·  محطة 1 من 3")
		Kind.LONG:
			stops_total = 1
			time_total = 240.0
			pay_total = 180
			target = _pick_point(from, 240.0, 430.0)
			hud.set_objective("مشوار طويل  ·  المشوار بعيد والأجرة بتزيد")
		_:
			stops_total = 1
			time_total = 65.0
			pay_total = 220
			target = _pick_point(from, 70.0, 190.0)

	time_left = time_total
	trip_distance = car.global_position.distance_to(target)
	_marker.global_position = target
	hud.set_timer(1.0)
	hud.set_cargo(cargo, k == Kind.FRAGILE)
	hud.set_chain(stops_done, stops_total, k == Kind.CHAIN)
	_idle = 0.0

func _offer_index(k: int) -> int:
	for i in range(OFFERS.size()):
		if int(OFFERS[i]["kind"]) == k:
			return i
	return 0

func _pick_point(from: Vector3, min_d: float, max_d: float) -> Vector3:
	var p := city.random_road_point(from, min_d, max_d)
	if p.distance_to(from) < min_d * 0.7:
		p = from + Vector3(_rng.randf_range(-1.0, 1.0), 0.0, -1.0).normalized() * max_d
	p.y = 0.0
	return p

# ---------------------------------------------------------------- loop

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
			hud.set_objective("روح للوحة العروض واختار مهمة")
		return

	if not active:
		_idle += delta
		if _idle > 30.0:
			start_mission(Kind.TIMED)
		return

	time_left -= delta
	hud.set_timer(clampf(time_left / time_total, 0.0, 1.0))

	if kind == Kind.FRAGILE:
		_tick_cargo(delta)

	if dist < 6.5:
		_reach_target()
	elif time_left <= 0.0:
		_fail()

func _tick_cargo(delta: float) -> void:
	var spd := car.speed_kph
	if spd > 52.0:
		cargo = maxf(0.0, cargo - (spd - 52.0) * 0.004 * delta)
	var drop := _prev_speed - spd
	if drop > 12.0:
		cargo = maxf(0.0, cargo - 0.22)
		hud.flash("الشحنة اتخبطت", 1.0)
		if sfx:
			sfx.play_chime()
	_prev_speed = spd
	_flip_lock = maxf(0.0, _flip_lock - delta)
	if car.global_transform.basis.y.y < 0.35 and _flip_lock <= 0.0:
		cargo = maxf(0.0, cargo - 0.25)
		_flip_lock = 2.0
		hud.flash("العربية اتقلبت، الشحنة اتأذت", 1.4)
	hud.set_cargo(cargo, true)

func _reach_target() -> void:
	if kind == Kind.CHAIN and stops_done + 1 < stops_total:
		stops_done += 1
		var from := car.global_position
		target = _pick_point(from, 45.0, 130.0)
		_marker.global_position = target
		time_left = minf(time_left + 45.0, time_total)
		hud.set_chain(stops_done, stops_total, true)
		hud.set_objective("متسلسل  ·  محطة %d من %d" % [stops_done + 1, stops_total])
		hud.flash("محطة %d خلصت" % stops_done, 1.2)
		if sfx:
			sfx.play_chime()
		return
	_deliver()

func _deliver() -> void:
	active = false
	deliveries += 1
	var pay := 0
	match kind:
		Kind.TIMED:
			pay = pay_total + int(maxf(0.0, time_left)) * 3
		Kind.FRAGILE:
			pay = int(pay_total * cargo)
			if cargo > 0.85:
				pay += 80
		Kind.CHAIN:
			pay = pay_total
		Kind.LONG:
			pay = pay_total + int(trip_distance * 1.4)
		_:
			pay = pay_total
	last_pay = pay
	money += pay
	hud.set_money(money)
	hud.set_deliveries(deliveries)
	hud.set_objective("تم التوصيل  ·  %d طلب" % deliveries)
	hud.set_distance(0.0, false)
	hud.set_cargo(1.0, false)
	hud.set_chain(0, 1, false)
	hud.flash("+%d ج.م" % pay, 1.6)
	if sfx:
		sfx.play_chime()
	_wait = 2.0

func _fail() -> void:
	active = false
	hud.flash("فات الوقت، من غير أجر", 1.6)
	hud.set_objective("المهمة فشلت")
	hud.set_cargo(1.0, false)
	hud.set_chain(0, 1, false)
	hud.set_timer(0.0)
	_wait = 2.0

func on_enter_car() -> void:
	if active and deliveries == 0:
		hud.flash("روح على العلامة الذهبية", 2.0)
