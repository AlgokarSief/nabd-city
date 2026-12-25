class_name City
extends Node3D
## Procedural city block: roads, sidewalks, buildings, lamps, props.
## Everything is generated from primitives, so the project carries no art assets.

const CELL := 48.0
const ROAD := 14.0
const BLOCK := CELL - ROAD
const GRID := 6
const CURB_H := 0.16
const RIVER_W := 96.0
const SQUARE_I := 2
const SQUARE_J := 3
const HALF := GRID * CELL * 0.5

var start_transform: Transform3D
var car_transform: Transform3D
var road_points: Array[Vector3] = []

var rng := RandomNumberGenerator.new()
var _shader: Shader
var _asphalt: StandardMaterial3D
var _concrete: StandardMaterial3D
var _white: StandardMaterial3D
var _dark_metal: StandardMaterial3D
var _lamp_mat: StandardMaterial3D
var _foliage: StandardMaterial3D
var _bark: StandardMaterial3D
var _glass_dark: StandardMaterial3D

const CAR_COLORS := [
	Color(0.72, 0.16, 0.15), Color(0.13, 0.22, 0.42), Color(0.85, 0.85, 0.87),
	Color(0.16, 0.17, 0.19), Color(0.62, 0.60, 0.56), Color(0.20, 0.36, 0.28),
]

func build(seed_value: int) -> void:
	rng.seed = seed_value
	_shader = load("res://building.gdshader")
	_make_materials()
	_make_ground()
	_make_road_markings()
	_make_blocks()
	_make_street_furniture()
	_make_parked_cars()
	_make_river()
	_make_bridges()
	_make_square()
	_make_tower()
	_make_far_bank()
	_make_skyline()
	_add_christmas_tree(Vector3(-9.4, CURB_H, 8.0))
	_make_spawns()

# ---------------------------------------------------------------- materials

func _make_materials() -> void:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.035
	noise.fractal_octaves = 4
	var tex := NoiseTexture2D.new()
	tex.noise = noise
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.generate_mipmaps = true

	_asphalt = StandardMaterial3D.new()
	_asphalt.albedo_color = Color(0.40, 0.42, 0.46)
	_asphalt.albedo_texture = tex
	_asphalt.uv1_scale = Vector3(90, 90, 1)
	_asphalt.roughness = 0.96
	_asphalt.metallic = 0.0

	_concrete = StandardMaterial3D.new()
	_concrete.albedo_color = Color(0.78, 0.79, 0.82)
	_concrete.albedo_texture = tex
	_concrete.uv1_scale = Vector3(26, 26, 1)
	_concrete.roughness = 0.9

	_white = StandardMaterial3D.new()
	_white.albedo_color = Color(0.86, 0.85, 0.80)
	_white.roughness = 0.7

	_dark_metal = StandardMaterial3D.new()
	_dark_metal.albedo_color = Color(0.16, 0.17, 0.18)
	_dark_metal.metallic = 0.7
	_dark_metal.roughness = 0.45

	_lamp_mat = StandardMaterial3D.new()
	_lamp_mat.albedo_color = Color(1.0, 0.88, 0.66)
	_lamp_mat.emission_enabled = true
	_lamp_mat.emission = Color(1.0, 0.82, 0.55)
	_lamp_mat.emission_energy_multiplier = 2.4

	_foliage = StandardMaterial3D.new()
	_foliage.albedo_color = Color(0.16, 0.30, 0.18)
	_foliage.roughness = 0.95

	_bark = StandardMaterial3D.new()
	_bark.albedo_color = Color(0.28, 0.21, 0.15)
	_bark.roughness = 0.95

	_glass_dark = StandardMaterial3D.new()
	_glass_dark.albedo_color = Color(0.07, 0.10, 0.13)
	_glass_dark.metallic = 0.6
	_glass_dark.roughness = 0.15

# ---------------------------------------------------------------- ground

func _make_ground() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(900, 900)
	var mi := MeshInstance3D.new()
	mi.name = "Asphalt"
	mi.mesh = plane
	mi.material_override = _asphalt
	add_child(mi)

	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(900, 2, 900)
	col.shape = shape
	body.add_child(col)
	body.position = Vector3(0, -1.0, 0)
	add_child(body)

func _make_road_markings() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var box := BoxMesh.new()
	box.size = Vector3(0.16, 0.02, 3.0)
	mm.mesh = box
	var dashes: Array[Transform3D] = []
	var step := 7.0
	var count_per_line := int((GRID * CELL) / step)
	for i in GRID + 1:
		var x := -HALF + i * CELL
		for k in count_per_line:
			var z := -HALF + step * (k + 0.5)
			dashes.append(Transform3D(Basis(), Vector3(x, 0.015, z)))
	for j in GRID + 1:
		var z := -HALF + j * CELL
		for k in count_per_line:
			var x := -HALF + step * (k + 0.5)
			dashes.append(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, 0.015, z)))
	mm.instance_count = dashes.size()
	for idx in dashes.size():
		mm.set_instance_transform(idx, dashes[idx])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "RoadMarkings"
	mmi.multimesh = mm
	mmi.material_override = _white
	add_child(mmi)

func _make_blocks() -> void:
	for i in GRID:
		for j in GRID:
			var center := Vector3(-HALF + i * CELL + CELL * 0.5, 0, -HALF + j * CELL + CELL * 0.5)
			_add_sidewalk(center)
			if i == SQUARE_I and j == SQUARE_J:
				continue
			_fill_block(center)

func _add_sidewalk(center: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(BLOCK, CURB_H, BLOCK)
	mi.mesh = box
	mi.material_override = _concrete
	mi.position = center + Vector3(0, CURB_H * 0.5, 0)
	add_child(mi)

	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(BLOCK, CURB_H, BLOCK)
	col.shape = shape
	body.add_child(col)
	body.position = mi.position
	add_child(body)

func _fill_block(center: Vector3) -> void:
	var lot := BLOCK * 0.5
	for lx in 2:
		for lz in 2:
			var c := center + Vector3((lx - 0.5) * lot * 0.92, 0, (lz - 0.5) * lot * 0.92)
			var roll := rng.randf()
			if roll < 0.12:
				_add_park_patch(c)
				continue
			var w := rng.randf_range(lot * 0.45, lot * 0.66)
			var d := rng.randf_range(lot * 0.45, lot * 0.66)
			var h := rng.randf_range(9.0, 26.0)
			var downtown := absf(c.x) < CELL * 2.2 and absf(c.z) < CELL * 2.2
			if downtown:
				h = rng.randf_range(30.0, 68.0)
			elif roll > 0.9:
				h = rng.randf_range(34.0, 58.0)
			_add_building(c, w, d, h)

func _add_building(c: Vector3, w: float, d: float, h: float) -> void:
	var box := BoxMesh.new()
	box.size = Vector3(w, h, d)
	var mi := MeshInstance3D.new()
	mi.mesh = box
	mi.position = Vector3(c.x, CURB_H + h * 0.5, c.z)
	mi.material_override = _building_material(h)
	add_child(mi)

	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(w, h, d)
	col.shape = shape
	body.add_child(col)
	body.position = mi.position
	add_child(body)

	# parapet
	var par := MeshInstance3D.new()
	var pbox := BoxMesh.new()
	pbox.size = Vector3(w + 0.5, 0.55, d + 0.5)
	par.mesh = pbox
	par.material_override = _concrete
	par.position = Vector3(c.x, CURB_H + h + 0.27, c.z)
	add_child(par)

	# rooftop clutter: water tank + AC box (very Cairo)
	if rng.randf() < 0.75:
		var tank := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.75
		cyl.bottom_radius = 0.75
		cyl.height = 1.5
		tank.mesh = cyl
		tank.material_override = _white
		tank.position = Vector3(c.x + rng.randf_range(-w * 0.25, w * 0.25), CURB_H + h + 1.3, c.z + rng.randf_range(-d * 0.25, d * 0.25))
		add_child(tank)
	if rng.randf() < 0.6:
		var ac := MeshInstance3D.new()
		var abox := BoxMesh.new()
		abox.size = Vector3(1.4, 0.8, 1.0)
		ac.mesh = abox
		ac.material_override = _dark_metal
		ac.position = Vector3(c.x - rng.randf_range(0.0, w * 0.3), CURB_H + h + 0.68, c.z + rng.randf_range(0.0, d * 0.3))
		add_child(ac)

func _building_material(h: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader
	var palette := [
		Color(0.66, 0.60, 0.52), Color(0.58, 0.55, 0.50), Color(0.72, 0.66, 0.56),
		Color(0.50, 0.47, 0.44), Color(0.63, 0.52, 0.42), Color(0.46, 0.50, 0.52),
	]
	m.set_shader_parameter("wall_color", palette[rng.randi() % palette.size()])
	m.set_shader_parameter("glass_color", Color(0.10, 0.14, 0.19))
	m.set_shader_parameter("floor_height", rng.randf_range(3.0, 3.5))
	m.set_shader_parameter("bay_width", rng.randf_range(2.3, 3.2))
	m.set_shader_parameter("window_w", rng.randf_range(0.52, 0.74))
	m.set_shader_parameter("window_h", rng.randf_range(0.42, 0.58))
	m.set_shader_parameter("lit_ratio", 0.0 if h < 40.0 else 0.05)
	m.set_shader_parameter("base_offset", rng.randf() * 10.0)
	m.set_shader_parameter("grime", rng.randf_range(0.1, 0.3))
	return m

func _add_park_patch(c: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(BLOCK * 0.45, 0.1, BLOCK * 0.45)
	mi.mesh = box
	mi.material_override = _foliage
	mi.position = Vector3(c.x, CURB_H + 0.05, c.z)
	add_child(mi)
	for k in 3:
		_add_tree(Vector3(c.x + rng.randf_range(-5, 5), CURB_H, c.z + rng.randf_range(-5, 5)))

# ---------------------------------------------------------------- props

func _make_street_furniture() -> void:
	# lamps along the two main avenues get real lights; the rest are emissive heads only
	for i in GRID + 1:
		var x := -HALF + i * CELL
		for j in GRID:
			var z := -HALF + j * CELL + CELL * 0.5
			_add_lamp(Vector3(x + ROAD * 0.5 + 0.9, 0, z), i <= 2)
	for j in GRID + 1:
		var z := -HALF + j * CELL
		for i in GRID:
			var x := -HALF + i * CELL + CELL * 0.5
			_add_lamp(Vector3(x, 0, z + ROAD * 0.5 + 0.9), false)

	# trees and benches on the sidewalks
	for i in GRID:
		for j in GRID:
			var base := Vector3(-HALF + i * CELL + CELL * 0.5, 0, -HALF + j * CELL + CELL * 0.5)
			for k in 3:
				var p := base + Vector3(rng.randf_range(-1, 1) * (BLOCK * 0.5 - 1.0), CURB_H, rng.randf_range(-1, 1) * (BLOCK * 0.5 - 1.0))
				_add_tree(p)
			if rng.randf() < 0.5:
				_add_bench(base + Vector3(rng.randf_range(-10, 10), CURB_H, BLOCK * 0.5 - 1.5))

func _add_lamp(p: Vector3, with_light: bool) -> void:
	var pole := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.09
	cyl.bottom_radius = 0.12
	cyl.height = 6.4
	pole.mesh = cyl
	pole.material_override = _dark_metal
	pole.position = p + Vector3(0, 3.2, 0)
	add_child(pole)

	var head := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.7, 0.22, 1.5)
	head.mesh = box
	head.material_override = _lamp_mat
	head.position = p + Vector3(0, 6.4, 0)
	add_child(head)

	if with_light:
		var light := OmniLight3D.new()
		light.position = p + Vector3(0, 6.1, 0)
		light.light_color = Color(1.0, 0.84, 0.6)
		light.light_energy = 1.6
		light.omni_range = 16.0
		light.shadow_enabled = false
		add_child(light)


## invisible collider on layer 2 only: the chase camera's clip ray sees it so the
## camera never ends up inside a canopy, while the player and car (layer 1) pass through
func _add_camera_occluder(pos: Vector3, radius: float, height: float) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	cs.shape = shape
	cs.position = Vector3(0, height * 0.5, 0)
	body.add_child(cs)
	body.position = pos
	add_child(body)

func _add_tree(p: Vector3) -> void:
	var trunk := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.13
	cyl.bottom_radius = 0.19
	cyl.height = 2.4
	trunk.mesh = cyl
	trunk.material_override = _bark
	trunk.position = p + Vector3(0, 1.2, 0)
	add_child(trunk)

	for k in 3:
		var leaf := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = rng.randf_range(1.1, 1.7)
		sph.height = sph.radius * 1.7
		leaf.mesh = sph
		leaf.material_override = _foliage
		leaf.position = p + Vector3(rng.randf_range(-0.7, 0.7), 2.6 + k * 0.55, rng.randf_range(-0.7, 0.7))
		add_child(leaf)

	_add_camera_occluder(p, 1.5, 4.6)

func _add_bench(p: Vector3) -> void:
	var seat := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.9, 0.12, 0.55)
	seat.mesh = box
	seat.material_override = _bark
	seat.position = p + Vector3(0, 0.48, 0)
	add_child(seat)
	for s in 2:
		var leg := MeshInstance3D.new()
		var lbox := BoxMesh.new()
		lbox.size = Vector3(0.12, 0.45, 0.5)
		leg.mesh = lbox
		leg.material_override = _dark_metal
		leg.position = p + Vector3(-0.7 + s * 1.4, 0.23, 0)
		add_child(leg)

func _make_parked_cars() -> void:
	for j in GRID:
		var z := -HALF + j * CELL + CELL * 0.5
		for side in [-1.0, 1.0]:
			if rng.randf() < 0.6:
				_add_parked_car(Vector3(ROAD * 0.5 * side + side * -1.3 * -1.0 + side * 0.0, 0, z + rng.randf_range(-3, 3)))
	# a few along the cross street at z = 0
	for i in GRID:
		var x := -HALF + i * CELL + CELL * 0.5
		if rng.randf() < 0.4:
			_add_parked_car(Vector3(x + rng.randf_range(-3, 3), 0, -ROAD * 0.5 + 1.4), true)

func _add_parked_car(p: Vector3, cross := false) -> void:
	var root := Node3D.new()
	root.position = p
	root.rotation.y = PI * 0.5 if cross else 0.0
	add_child(root)

	var color: Color = CAR_COLORS[rng.randi() % CAR_COLORS.size()]
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.metallic = 0.55
	paint.roughness = 0.3

	var body := MeshInstance3D.new()
	var bbox := BoxMesh.new()
	bbox.size = Vector3(1.85, 0.62, 4.2)
	body.mesh = bbox
	body.material_override = paint
	body.position = Vector3(0, 0.62, 0)
	root.add_child(body)

	var cabin := MeshInstance3D.new()
	var cbox := BoxMesh.new()
	cbox.size = Vector3(1.62, 0.55, 2.0)
	cabin.mesh = cbox
	cabin.material_override = _glass_dark
	cabin.position = Vector3(0, 1.15, -0.15)
	root.add_child(cabin)

	for sx in [-1, 1]:
		for sz in [-1, 1]:
			var wheel := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.33
			cyl.bottom_radius = 0.33
			cyl.height = 0.24
			wheel.mesh = cyl
			var rubber := StandardMaterial3D.new()
			rubber.albedo_color = Color(0.08, 0.08, 0.09)
			rubber.roughness = 0.9
			wheel.material_override = rubber
			wheel.rotation.z = PI * 0.5
			wheel.position = Vector3(0.86 * sx, 0.33, 1.35 * sz)
			root.add_child(wheel)

	var body_col := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.9, 1.35, 4.3)
	col.shape = shape
	body_col.add_child(col)
	body_col.position = Vector3(0, 0.75, 0)
	root.add_child(body_col)

func _make_skyline() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.30, 0.30, 0.33)
	mat.roughness = 0.95
	for k in 26:
		var ang := TAU * float(k) / 26.0 + rng.randf_range(-0.06, 0.06)
		var dist := rng.randf_range(210.0, 330.0)
		var w := rng.randf_range(14.0, 34.0)
		var h := rng.randf_range(24.0, 78.0)
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(w, h, w)
		mi.mesh = box
		mi.material_override = mat
		mi.position = Vector3(cos(ang) * dist, h * 0.5, sin(ang) * dist)
		add_child(mi)

# ---------------------------------------------------------------- spawns

func _make_spawns() -> void:
	# player starts on the west sidewalk, the car is parked in the avenue facing down the street (-Z)
	start_transform = Transform3D(Basis(), Vector3(-(ROAD * 0.5 + 1.1), CURB_H + 0.05, 19.0))
	car_transform = Transform3D(Basis(Vector3.UP, PI), Vector3(-3.0, 0.45, 14.0))

	road_points.clear()
	for k in 4:
		road_points.append(Vector3(-3.0, 0, -20.0 - k * 24.0))
	for k in 4:
		road_points.append(Vector3(-3.0, 0, 22.0 + k * 24.0))
	for i in GRID + 1:
		var x := -HALF + i * CELL
		road_points.append(Vector3(x, 0, -CELL * 0.5))
		road_points.append(Vector3(x, 0, CELL * 0.5))
	for j in GRID + 1:
		var z := -HALF + j * CELL
		road_points.append(Vector3(-CELL * 0.5, 0, z))
		road_points.append(Vector3(CELL * 0.5, 0, z))

func extra_car_spots() -> Array:
	return [
		{"pos": Vector3(-5.6, 0.45, -33.0), "yaw": PI, "color": Color(0.13, 0.22, 0.42)},
		{"pos": Vector3(CELL * 0.5 + 3.0, 0.45, CELL * 0.5), "yaw": PI * 0.5, "color": Color(0.85, 0.85, 0.87)},
		{"pos": Vector3(-CELL * 1.5 - 3.0, 0.45, -CELL * 0.5), "yaw": 0.0, "color": Color(0.20, 0.36, 0.28)},
		{"pos": Vector3(CELL * 1.5 - 3.0, 0.45, -CELL * 1.5), "yaw": PI, "color": Color(0.75, 0.55, 0.12)},
	]

func shop_spots() -> Array:
	return [
		{"pos": Vector3(-ROAD * 0.5 - 3.0, CURB_H, 34.0), "yaw": PI * 0.5, "name": "بجه", "color": Color(0.85, 0.22, 0.18)},
		{"pos": Vector3(-ROAD * 0.5 - 3.0, CURB_H, 43.0), "yaw": PI * 0.5, "name": "كشري", "color": Color(0.95, 0.72, 0.15)},
		{"pos": Vector3(-ROAD * 0.5 - 3.0, CURB_H, 52.0), "yaw": PI * 0.5, "name": "عصير", "color": Color(0.20, 0.55, 0.35)},
		{"pos": Vector3(-ROAD * 0.5 - 3.0, CURB_H, -30.0), "yaw": PI * 0.5, "name": "بجه", "color": Color(0.85, 0.22, 0.18)},
		{"pos": Vector3(ROAD * 0.5 + 3.0, CURB_H, -2.0), "yaw": -PI * 0.5, "name": "مخبز", "color": Color(0.80, 0.55, 0.25)},
		{"pos": Vector3(ROAD * 0.5 + 3.0, CURB_H, -24.0), "yaw": -PI * 0.5, "name": "بجه", "color": Color(0.85, 0.22, 0.18)},
	]

func ground_height_at(p: Vector3) -> float:
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 30.0, p + Vector3.DOWN * 6.0)
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return 0.0
	return hit.position.y

func random_road_point(from: Vector3, min_dist: float, max_dist: float) -> Vector3:
	var best := road_points[0]
	for attempt in 40:
		var p: Vector3 = road_points[rng.randi() % road_points.size()]
		var d := p.distance_to(from)
		if d >= min_dist and d <= max_dist:
			return p
		best = p
	return best


func _add_christmas_tree(pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	add_child(root)

	var trunk := MeshInstance3D.new()
	var tcyl := CylinderMesh.new()
	tcyl.top_radius = 0.42
	tcyl.bottom_radius = 0.55
	tcyl.height = 2.2
	trunk.mesh = tcyl
	trunk.material_override = _bark
	trunk.position = Vector3(0, 1.1, 0)
	root.add_child(trunk)

	var green := StandardMaterial3D.new()
	green.albedo_color = Color(0.10, 0.28, 0.16)
	green.roughness = 0.85
	var tiers := [
		{"r": 3.1, "h": 3.4, "y": 3.2},
		{"r": 2.4, "h": 3.0, "y": 5.0},
		{"r": 1.6, "h": 2.6, "y": 6.7},
	]
	for t in tiers:
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.02
		cm.bottom_radius = float(t["r"])
		cm.height = float(t["h"])
		cone.mesh = cm
		cone.material_override = green
		cone.position = Vector3(0, float(t["y"]), 0)
		root.add_child(cone)

	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(1.0, 0.85, 0.35)
	gold.emission_enabled = true
	gold.emission = Color(1.0, 0.82, 0.3)
	gold.emission_energy_multiplier = 3.0
	var star := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.42
	sm.height = 0.9
	star.mesh = sm
	star.material_override = gold
	star.position = Vector3(0, 8.4, 0)
	root.add_child(star)

	_add_camera_occluder(pos, 2.4, 8.0)

	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.86, 0.55)
	light.light_energy = 3.0
	light.omni_range = 18.0
	light.position = Vector3(0, 4.5, 0)
	root.add_child(light)

	# baubles and fairy lights
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 777
	for i in 46:
		var a := rng2.randf() * TAU
		var h := rng2.randf_range(2.2, 7.2)
		var r := lerpf(3.0, 0.5, clampf((h - 2.2) / 5.0, 0.0, 1.0)) * rng2.randf_range(0.75, 1.0)
		var ball := MeshInstance3D.new()
		var bs := SphereMesh.new()
		bs.radius = rng2.randf_range(0.10, 0.16)
		bs.height = bs.radius * 2.0
		ball.mesh = bs
		var bm := StandardMaterial3D.new()
		var pick := rng2.randi() % 3
		if pick == 0:
			bm.albedo_color = Color(0.85, 0.12, 0.12)
			bm.emission_enabled = true
			bm.emission = Color(1.0, 0.2, 0.15)
		elif pick == 1:
			bm.albedo_color = Color(0.95, 0.80, 0.25)
			bm.emission_enabled = true
			bm.emission = Color(1.0, 0.85, 0.3)
		else:
			bm.albedo_color = Color(0.85, 0.88, 0.95)
			bm.emission_enabled = true
			bm.emission = Color(0.9, 0.93, 1.0)
		bm.emission_energy_multiplier = 1.8
		ball.material_override = bm
		ball.position = Vector3(cos(a) * r, h, sin(a) * r)
		root.add_child(ball)


# ---------------------------------------------------------------- Cairo pieces

func _make_river() -> void:
	var water := PlaneMesh.new()
	water.size = Vector2(RIVER_W, GRID * CELL + 260.0)
	var mi := MeshInstance3D.new()
	mi.name = "Nile"
	mi.mesh = water
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.10, 0.22, 0.30)
	mat.roughness = 0.08
	mat.metallic = 0.35
	mi.material_override = mat
	mi.position = Vector3(-HALF - RIVER_W * 0.5 - 4.0, -0.55, 0)
	add_child(mi)

	# embankment wall along the corniche
	var wall := MeshInstance3D.new()
	var wbox := BoxMesh.new()
	wbox.size = Vector3(2.0, 2.2, GRID * CELL + 260.0)
	wall.mesh = wbox
	wall.material_override = _concrete
	wall.position = Vector3(-HALF - 5.0, 0.0, 0)
	add_child(wall)

func _make_bridges() -> void:
	for z in [-CELL * 1.0, CELL * 2.0]:
		var deck := MeshInstance3D.new()
		var dbox := BoxMesh.new()
		dbox.size = Vector3(RIVER_W + 16.0, 1.0, 13.0)
		deck.mesh = dbox
		deck.material_override = _concrete
		deck.position = Vector3(-HALF - RIVER_W * 0.5 - 4.0, 0.9, z)
		add_child(deck)
		var body := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(RIVER_W + 16.0, 1.0, 13.0)
		col.shape = shape
		body.add_child(col)
		body.position = deck.position
		add_child(body)
		for sx in [-1.0, 1.0]:
			var tower := MeshInstance3D.new()
			var tbox := BoxMesh.new()
			tbox.size = Vector3(3.0, 9.0, 3.0)
			tower.mesh = tbox
			tower.material_override = _concrete
			tower.position = Vector3(-HALF - 8.0 + sx * 26.0, 4.5, z)
			add_child(tower)
		for k in 6:
			var lamp := MeshInstance3D.new()
			var lbox := BoxMesh.new()
			lbox.size = Vector3(0.3, 0.3, 0.3)
			lamp.mesh = lbox
			lamp.material_override = _lamp_mat
			lamp.position = Vector3(-HALF - 8.0 - k * 16.0, 1.9, z)
			add_child(lamp)

func _make_square() -> void:
	var c := Vector3(-HALF + SQUARE_I * CELL + CELL * 0.5, 0, -HALF + SQUARE_J * CELL + CELL * 0.5)
	var plaza := MeshInstance3D.new()
	var pbox := BoxMesh.new()
	pbox.size = Vector3(BLOCK, 0.08, BLOCK)
	plaza.mesh = pbox
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.82, 0.80, 0.74)
	pm.roughness = 0.9
	plaza.material_override = pm
	plaza.position = c + Vector3(0, CURB_H + 0.04, 0)
	add_child(plaza)

	# circular monument in the middle
	var base := MeshInstance3D.new()
	var bcyl := CylinderMesh.new()
	bcyl.top_radius = 6.0
	bcyl.bottom_radius = 6.5
	bcyl.height = 0.7
	base.mesh = bcyl
	base.material_override = _concrete
	base.position = c + Vector3(0, CURB_H + 0.35, 0)
	add_child(base)

	var obelisk := MeshInstance3D.new()
	var ocyl := CylinderMesh.new()
	ocyl.top_radius = 0.5
	ocyl.bottom_radius = 1.2
	ocyl.height = 12.0
	obelisk.mesh = ocyl
	obelisk.material_override = _concrete
	obelisk.position = c + Vector3(0, CURB_H + 6.5, 0)
	add_child(obelisk)

	for k in 10:
		var a := TAU * float(k) / 10.0
		_add_tree(c + Vector3(cos(a) * 12.0, CURB_H, sin(a) * 12.0))

	# museum-like block on the east side of the square
	var mus := MeshInstance3D.new()
	var mbox := BoxMesh.new()
	mbox.size = Vector3(26.0, 12.0, 16.0)
	mus.mesh = mbox
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(0.62, 0.36, 0.30)
	mm.roughness = 0.85
	mus.material_override = mm
	mus.position = c + Vector3(-(BLOCK * 0.5 - 13.0), CURB_H + 6.0, 0)
	add_child(mus)
	var mus_col := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(26.0, 12.0, 16.0)
	col.shape = shape
	mus_col.add_child(col)
	mus_col.position = mus.position
	add_child(mus_col)

func _make_tower() -> void:
	var base := Vector3(-HALF - RIVER_W - 42.0, 0.0, CELL * 1.0)
	var tower := Node3D.new()
	tower.position = base
	add_child(tower)

	var shaft := MeshInstance3D.new()
	var scyl := CylinderMesh.new()
	scyl.top_radius = 5.0
	scyl.bottom_radius = 7.5
	scyl.height = 88.0
	shaft.mesh = scyl
	shaft.material_override = _concrete
	shaft.position = Vector3(0, 44.0, 0)
	tower.add_child(shaft)

	var crown := MeshInstance3D.new()
	var ccyl := CylinderMesh.new()
	ccyl.top_radius = 9.0
	ccyl.bottom_radius = 6.5
	ccyl.height = 12.0
	crown.mesh = ccyl
	crown.material_override = _lamp_mat
	crown.position = Vector3(0, 94.0, 0)
	tower.add_child(crown)

	var spire := MeshInstance3D.new()
	var pcyl := CylinderMesh.new()
	pcyl.top_radius = 0.15
	pcyl.bottom_radius = 1.2
	pcyl.height = 16.0
	spire.mesh = pcyl
	spire.material_override = _dark_metal
	spire.position = Vector3(0, 108.0, 0)
	tower.add_child(spire)

	var beacon := OmniLight3D.new()
	beacon.light_color = Color(1.0, 0.9, 0.65)
	beacon.light_energy = 2.0
	beacon.omni_range = 40.0
	beacon.position = Vector3(0, 92.0, 0)
	tower.add_child(beacon)

func _make_far_bank() -> void:
	var bank := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(240.0, GRID * CELL + 260.0)
	bank.mesh = plane
	bank.material_override = _concrete
	bank.position = Vector3(-HALF - RIVER_W - 125.0, -0.2, 0)
	add_child(bank)

	for k in 16:
		var w := rng.randf_range(14.0, 30.0)
		var h := rng.randf_range(16.0, 54.0)
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(w, h, w)
		mi.mesh = box
		mi.material_override = _building_material(h)
		mi.position = Vector3(-HALF - RIVER_W - 30.0 - rng.randf_range(0.0, 190.0), h * 0.5, rng.randf_range(-HALF, HALF))
		add_child(mi)

func zone_names() -> Array:
	return [
		{"name": "كورنيش النيل", "pos": Vector3(-HALF - 8.0, 0, -CELL), "r": 70.0},
		{"name": "ميدان التحرير", "pos": Vector3(-HALF + SQUARE_I * CELL + CELL * 0.5, 0, -HALF + SQUARE_J * CELL + CELL * 0.5), "r": 60.0},
		{"name": "برج القاهرة", "pos": Vector3(-HALF - RIVER_W - 42.0, 0, CELL), "r": 70.0},
		{"name": "وسط البلد", "pos": Vector3(CELL * 0.5, 0, CELL * 0.5), "r": 80.0},
	]
