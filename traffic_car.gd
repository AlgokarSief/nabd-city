class_name TrafficCar
extends Node3D
## One AI car. Position is derived from (axis, line, direction, coordinate).

const LANE := 3.0
const CELL := 48.0

var axis := 0          # 0: driving along Z, 1: driving along X
var line := 0.0        # the road line it drives on
var dir := 1.0
var coord := 0.0
var speed := 11.0
var parked := false
var body_color := Color(0.72, 0.16, 0.15)
var _to_next := 20.0
var _lane := 3.0
var _wheels: Array[Node3D] = []

func spawn(owner: Traffic, rng: RandomNumberGenerator) -> void:
	axis = rng.randi_range(0, 1)
	line = -144.0 + rng.randi_range(0, 6) * CELL
	dir = 1.0 if rng.randf() < 0.5 else -1.0
	coord = -144.0 + rng.randf_range(0.2, 5.8) * CELL
	speed = rng.randf_range(9.0, 13.5)
	_to_next = 8.0 + rng.randf() * 30.0
	_build(rng)
	_apply()

func spawn_seeded(owner: Traffic, rng: RandomNumberGenerator, cfg: Dictionary) -> void:
	axis = int(cfg["axis"])
	line = float(cfg["line"])
	dir = float(cfg["dir"])
	coord = float(cfg["coord"])
	speed = rng.randf_range(9.5, 12.5)
	_to_next = 10.0 + rng.randf() * 24.0
	_build(rng)
	_apply()

func _mat(c: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m

func _box(size: Vector3, pos: Vector3, mat: Material, parent: Node3D) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)

func _build(rng: RandomNumberGenerator) -> void:
	var palette := [
		Color(0.72, 0.16, 0.15), Color(0.13, 0.22, 0.42), Color(0.85, 0.85, 0.87),
		Color(0.16, 0.17, 0.19), Color(0.62, 0.60, 0.56), Color(0.20, 0.36, 0.28),
		Color(0.75, 0.55, 0.12),
	]
	body_color = palette[rng.randi() % palette.size()]
	var paint := _mat(body_color, 0.28, 0.55)
	var glass := _mat(Color(0.07, 0.10, 0.13), 0.1, 0.5)
	var trim := _mat(Color(0.10, 0.10, 0.11), 0.6, 0.3)

	var visual := Node3D.new()
	visual.rotation.y = PI
	add_child(visual)
	_box(Vector3(1.80, 0.50, 4.10), Vector3(0, 0.60, 0), paint, visual)
	_box(Vector3(1.56, 0.44, 1.95), Vector3(0, 1.02, -0.10), glass, visual)
	_box(Vector3(1.60, 0.12, 2.00), Vector3(0, 1.24, -0.10), paint, visual)
	_box(Vector3(1.84, 0.14, 4.06), Vector3(0, 0.38, 0), trim, visual)
	var lamp := _mat(Color(0.9, 0.9, 0.85), 0.3, 0.0)
	lamp.emission_enabled = true
	lamp.emission = Color(1.0, 0.95, 0.8)
	lamp.emission_energy_multiplier = 0.6
	_box(Vector3(0.34, 0.12, 0.08), Vector3(0.58, 0.66, -2.06), lamp, visual)
	_box(Vector3(0.34, 0.12, 0.08), Vector3(-0.58, 0.66, -2.06), lamp, visual)
	var brake := _mat(Color(0.5, 0.05, 0.05), 0.4, 0.0)
	brake.emission_enabled = true
	brake.emission = Color(1.0, 0.1, 0.06)
	brake.emission_energy_multiplier = 0.7
	_box(Vector3(0.32, 0.12, 0.08), Vector3(0.58, 0.68, 2.06), brake, visual)
	_box(Vector3(0.32, 0.12, 0.08), Vector3(-0.58, 0.68, 2.06), brake, visual)

	var rubber := _mat(Color(0.07, 0.07, 0.08), 0.9, 0.0)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var w := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.33
			cyl.bottom_radius = 0.33
			cyl.height = 0.24
			w.mesh = cyl
			w.material_override = rubber
			w.rotation.z = PI * 0.5
			w.position = Vector3(0.84 * sx, 0.33, 1.32 * sz)
			add_child(w)
			_wheels.append(w)

	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.86, 1.3, 4.2)
	col.shape = shape
	body.add_child(col)
	body.position = Vector3(0, 0.72, 0)
	add_child(body)

func _apply() -> void:
	if axis == 0:
		global_position = Vector3(line + LANE * dir, 0.0, coord)
		rotation.y = 0.0 if dir > 0.0 else PI
	else:
		global_position = Vector3(coord, 0.0, line + LANE * dir)
		rotation.y = PI * 0.5 if dir > 0.0 else -PI * 0.5

func _physics_process(delta: float) -> void:
	if parked:
		return
	var travel := Vector3(0, 0, dir) if axis == 0 else Vector3(dir, 0, 0)
	var want := speed
	var owner_node := get_parent() as Traffic
	if owner_node and owner_node.player_blocker(global_position, travel, 14.0):
		want = 1.5
	var step := want * delta
	coord += dir * step
	_to_next -= step
	if _to_next <= 0.0:
		_turn()
	_apply()
	for w in _wheels:
		w.rotation.x -= dir * step / 0.33

func _turn() -> void:
	# snap to the junction, then either carry on or pick a new road
	var junction := roundf(coord / CELL) * CELL
	coord = junction
	var roll := randf()
	if roll < 0.45:
		_to_next = CELL
		return
	line = junction
	axis = 1 - axis
	dir = 1.0 if randf() < 0.5 else -1.0
	_to_next = CELL * randf_range(0.5, 1.0)
