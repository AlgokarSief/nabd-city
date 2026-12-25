extends Node3D
## Wires the slice together: lighting, input, city, player, car, camera, HUD, mission.

const SEED := 20261224
const BUILD_TAG := "anim-v0.4-missions"

var city: City
var player: Player
var car: Car
var cam: CameraRig
var hud: HUD
var mission: Mission
var sfx: Sfx
var traffic: Traffic
var snow_fx: GPUParticles3D
var cars: Array[Car] = []
var shops: Shops
var animals: Animals
var weapon: Weapon
var peds: Pedestrians
var demo: Demo

func _ready() -> void:
	print("NABD BUILD ", BUILD_TAG)
	_setup_input()
	_setup_environment()
	_setup_snow()

	sfx = Sfx.new()
	sfx.name = "Sfx"
	add_child(sfx)

	city = City.new()
	city.name = "City"
	add_child(city)
	city.build(SEED)

	shops = Shops.new()
	shops.name = "Shops"
	add_child(shops)
	shops.setup(city)

	animals = Animals.new()
	animals.name = "Animals"
	add_child(animals)
	animals.setup(16)
	animals.seed_near([Vector3(-9.6, 0.16, 2.0), Vector3(-9.0, 0.16, -12.0), Vector3(9.4, 0.16, -26.0), Vector3(-9.8, 0.16, -40.0)])

	traffic = Traffic.new()
	traffic.name = "Traffic"
	add_child(traffic)
	traffic.setup(city, 10)

	peds = Pedestrians.new()
	peds.name = "Pedestrians"
	add_child(peds)
	peds.setup(24)
	peds.seed_near(Vector3(-9.5, 0.16, -6.0), 4)
	traffic.peds = peds

	car = Car.new()
	car.name = "Car"
	add_child(car)
	car.sfx = sfx
	car.global_transform = city.car_transform
	cars.append(car)
	for spot in city.extra_car_spots():
		var extra := Car.new()
		extra.name = "Car2"
		add_child(extra)
		extra.global_transform = Transform3D(Basis(Vector3.UP, spot["yaw"]), spot["pos"])
		extra.set_paint(spot["color"])
		cars.append(extra)

	player = Player.new()
	player.name = "Player"
	add_child(player)
	player.set_sfx(sfx)
	player.global_transform = city.start_transform

	cam = CameraRig.new()
	cam.name = "Camera"
	add_child(cam)
	cam.setup(player, car, city)
	cam.enter_foot(true)

	weapon = Weapon.new()
	weapon.name = "Weapon"
	add_child(weapon)
	weapon.setup(player, sfx)
	weapon.peds = peds

	hud = HUD.new()
	hud.name = "HUD"
	add_child(hud)
	hud.attach(car, player, city.zone_names())

	mission = Mission.new()
	mission.name = "Mission"
	add_child(mission)
	mission.setup(city, hud, sfx, car, player)
	hud.attach_mission(mission)

	if OS.get_environment("NOPICKER") == "":
		_show_picker()

	if _demo_mode():
		demo = Demo.new()
		demo.name = "Demo"
		add_child(demo)
		demo.setup(player, car, cam, mission, self)

func _show_picker() -> void:
	var picker := Picker.new()
	picker.name = "Picker"
	add_child(picker)
	picker.chosen.connect(_on_character_chosen)
	hud.visible = false
	get_tree().paused = true

func _on_character_chosen(index: int) -> void:
	var preset: Dictionary = Picker.PRESETS[index]
	var model := player.get_node_or_null("Model")
	if model != null and model.has_method("set_look"):
		model.set_look(preset["tee"], preset["trouser"], preset["hair"])
	get_tree().paused = false
	hud.visible = true
	var p := get_node_or_null("Picker")
	if p != null:
		p.queue_free()
	hud.flash("يلا بينا", 1.4)

func _demo_mode() -> bool:
	return "--demo" in OS.get_cmdline_args() or "--demo" in OS.get_cmdline_user_args()

var _interact_down := false

func _setup_snow() -> void:
	var snow := GPUParticles3D.new()
	snow.name = "Snow"
	snow.amount = 2400
	snow.lifetime = 9.0
	snow.preprocess = 4.0
	snow.visibility_aabb = AABB(Vector3(-45, -6, -45), Vector3(90, 40, 90))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(34, 5, 34)
	pm.direction = Vector3(0.16, -1.0, 0.05)
	pm.spread = 10.0
	pm.initial_velocity_min = 1.4
	pm.initial_velocity_max = 3.0
	pm.gravity = Vector3(0.3, -2.4, 0.0)
	pm.scale_min = 0.55
	pm.scale_max = 1.3
	snow.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.10, 0.10)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 1.0, 1.0, 0.92)
	quad.material = mat
	snow.draw_pass_1 = quad
	snow.position = Vector3(0, 14, 0)
	add_child(snow)
	snow_fx = snow

func _process(_delta: float) -> void:
	var near := _nearest_car()
	var down := Input.is_action_pressed("interact")
	var pressed := down and not _interact_down
	_interact_down = down
	var stolen := _nearest_traffic_car()
	var person := _nearest_person()
	if pressed:
		if player.in_car:
			_exit_car()
		elif near:
			_enter_car(near)
		elif stolen:
			_steal_traffic(stolen)
		elif person != null:
			_talk(person)

	if snow_fx and cam:
		snow_fx.global_position = Vector3(cam.global_position.x, cam.global_position.y + 12.0, cam.global_position.z)
	hud.update_district(player.global_position if not player.in_car else car.global_position)
	hud.set_speed(car.speed_kph, player.in_car)
	if Input.is_action_pressed("fire") and not player.in_car:
		weapon.try_fire(cam)
	var near_board := (not player.in_car) and mission.board_near(player.global_position)
	if near_board and not mission.active:
		hud.set_prompt("1-4  اختار عرض من اللوحة")
	elif player.in_car:
		hud.set_prompt("E  للخروج من العربية")
	elif near:
		hud.set_prompt("E  اركب العربية")
	elif stolen:
		hud.set_prompt("E  اركب العربية دي")
	elif person != null:
		hud.set_prompt("E  اتكلم")
	else:
		hud.set_prompt("")
	hud.set_offers_hint(near_board and not mission.active)
	if near_board and not player.in_car:
		for i in range(4):
			if Input.is_action_just_pressed("offer_%d" % (i + 1)):
				mission.accept_offer(i)

const SMALL_TALK := [
	"الجو ساقع النهاردة، خد بالك من نفسك",
	"الطريق من هنا لسه زحمة، خد اللفة",
	"عربية زي الفل، ربنا يبارك",
	"عايز تعرف حاجة عن الشغل؟ اللوحة اللي هناك",
	"أنا رايح مشواري، سلام",
]

func _nearest_person() -> Node3D:
	if player.in_car:
		return null
	return peds.nearest(player.global_position, 3.2)

func _talk(person: Node3D) -> void:
	var i := int(Time.get_ticks_msec() / 1000) % SMALL_TALK.size()
	hud.flash(SMALL_TALK[i], 2.2)
	person.rotation.y = atan2(player.global_position.x - person.global_position.x, player.global_position.z - person.global_position.z)
	if sfx:
		sfx.play_chime()

func _nearest_traffic_car() -> TrafficCar:
	if player.in_car or traffic == null:
		return null
	var best: TrafficCar = null
	var best_d := 5.0
	for tc in traffic.cars:
		var d := player.global_position.distance_to(tc.global_position)
		if d < best_d:
			best_d = d
			best = tc
	return best

func _steal_traffic(tc: TrafficCar) -> void:
	var t := tc.global_transform
	var col := tc.body_color
	traffic.cars.erase(tc)
	tc.queue_free()
	var stolen := Car.new()
	stolen.name = "StolenCar"
	add_child(stolen)
	stolen.global_transform = t
	stolen.set_paint(col)
	cars.append(stolen)
	hud.flash("عربية تانية", 1.2)
	_enter_car(stolen)

func _nearest_car() -> Car:
	if player.in_car:
		return null
	var best: Car = null
	var best_d := 4.6
	for c in cars:
		var d := player.global_position.distance_to(c.global_position)
		if d < best_d:
			best_d = d
			best = c
	return best

func _enter_car(target: Car) -> void:
	car = target
	mission.car = target
	cam.car = target
	var ct := car.global_transform
	var door := ct.origin + ct.basis.x * 1.35 + Vector3.UP * 0.05
	var ground := city.ground_height_at(door)
	door.y = ground + 0.05
	player.global_position = door
	player._face_yaw = atan2(-ct.basis.x.x, -ct.basis.x.z)
	player.begin_enter(ct.origin + Vector3.UP * 0.44)
	car.set_driver(true)
	cam.enter_car()
	mission.on_enter_car()
	hud.flash("دور وامشي", 1.2)

func _exit_car() -> void:
	car.set_driver(false)
	var t := car.global_transform
	var side := -1.0 if (t.basis.x.dot(Vector3.RIGHT) > 0.0) else 1.0
	var spot := t.origin + t.basis.x * (2.0 * side) + Vector3.UP * 0.2
	var ground := city.ground_height_at(spot)
	spot.y = ground + 0.05
	player.global_position = car.global_position + Vector3.UP * 0.55
	player.begin_exit(spot, t.basis.z)
	cam.enter_foot()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _setup_input() -> void:
	_bind("move_forward", [KEY_W, KEY_UP])
	_bind("move_back", [KEY_S, KEY_DOWN])
	_bind("move_left", [KEY_A, KEY_LEFT])
	_bind("move_right", [KEY_D, KEY_RIGHT])
	_bind("sprint", [KEY_SHIFT])
	_bind("jump", [KEY_SPACE])
	_bind("interact", [KEY_E])
	_bind("handbrake", [KEY_SPACE])
	_bind("reset_vehicle", [KEY_R])
	_bind("horn", [KEY_H])
	_bind("fire", [KEY_F])
	_bind("offer_1", [KEY_1])
	_bind("offer_2", [KEY_2])
	_bind("offer_3", [KEY_3])
	_bind("offer_4", [KEY_4])
	if not InputMap.has_action("fire"):
		InputMap.add_action("fire")
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("fire", mb)

func _bind(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)

func _setup_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.38, 0.45, 0.56)
	sm.sky_horizon_color = Color(0.80, 0.82, 0.86)
	sm.sky_curve = 0.13
	sm.ground_bottom_color = Color(0.55, 0.57, 0.60)
	sm.ground_horizon_color = Color(0.72, 0.74, 0.78)
	sm.sun_angle_max = 10.0
	sm.sun_curve = 0.07
	sky.sky_material = sm
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.ambient_light_energy = 1.35
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.tonemap_white = 6.0
	env.ssao_enabled = true
	env.ssao_radius = 1.6
	env.ssao_intensity = 2.4
	env.ssil_enabled = true
	env.ssil_intensity = 0.7
	env.glow_enabled = true
	env.glow_intensity = 0.32
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.1
	env.fog_enabled = true
	env.fog_light_color = Color(0.78, 0.81, 0.86)
	env.fog_light_energy = 0.9
	# thin haze only: at 0.0085 anything past ~150 m was fogged out and the city
	# looked like it was materialising as you drove at it
	env.fog_density = 0.0085 if OS.get_environment("OLD_FOG") != "" else 0.0024
	env.fog_sky_affect = 0.25
	env.fog_aerial_perspective = 0.4
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.07
	env.adjustment_saturation = 1.10
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-23, 132, 0)
	sun.light_color = Color(0.88, 0.91, 0.98)
	sun.light_energy = 0.95
	sun.light_angular_distance = 0.7
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 340.0
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = 0.04
	add_child(sun)
