class_name Pedestrians
extends Node3D
## People walking the block perimeters. Decoration only: no collision, no behaviour beyond walking.

const CELL := 48.0
const BLOCK := 34.0
const HALF := 96.0

var _walkers: Array = []
var _rng := RandomNumberGenerator.new()

func setup(count: int) -> void:
	_rng.seed = 5150
	print("pedestrians: ", count)
	for i in count:
		_spawn()

func _spawn() -> void:
	var i := _rng.randi_range(0, 3)
	var j := _rng.randi_range(0, 3)
	var center := Vector3(-HALF + i * CELL + CELL * 0.5, 0.16, -HALF + j * CELL + CELL * 0.5)
	var r := BLOCK * 0.5 - 1.1
	var corners := [
		center + Vector3(-r, 0, -r), center + Vector3(r, 0, -r),
		center + Vector3(r, 0, r), center + Vector3(-r, 0, r),
	]
	var node := Node3D.new()
	add_child(node)
	var shirt := Color(0.25 + _rng.randf() * 0.5, 0.22 + _rng.randf() * 0.4, 0.25 + _rng.randf() * 0.45)
	var skin := Color(0.72, 0.55, 0.42).lerp(Color(0.45, 0.32, 0.24), _rng.randf())
	var pants := Color(0.15, 0.16, 0.2).lerp(Color(0.35, 0.33, 0.3), _rng.randf())

	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.24
	cap.height = 1.05
	body.mesh = cap
	var m := StandardMaterial3D.new()
	m.albedo_color = shirt
	m.roughness = 0.85
	body.material_override = m
	body.position = Vector3(0, 0.95, 0)
	node.add_child(body)

	var legs := MeshInstance3D.new()
	var leg_box := BoxMesh.new()
	leg_box.size = Vector3(0.34, 0.6, 0.24)
	legs.mesh = leg_box
	var lm := StandardMaterial3D.new()
	lm.albedo_color = pants
	lm.roughness = 0.9
	legs.material_override = lm
	legs.position = Vector3(0, 0.3, 0)
	node.add_child(legs)

	var head := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.19
	sph.height = 0.42
	head.mesh = sph
	var hm := StandardMaterial3D.new()
	hm.albedo_color = skin
	hm.roughness = 0.7
	head.material_override = hm
	head.position = Vector3(0, 1.62, 0)
	node.add_child(head)

	node.global_position = corners[_rng.randi_range(0, 3)]
	_walkers.append({
		"node": node,
		"corners": corners,
		"target": _rng.randi_range(0, 3),
		"speed": _rng.randf_range(1.1, 1.7),
		"phase": _rng.randf() * TAU,
	})

func _physics_process(delta: float) -> void:
	for w in _walkers:
		var node: Node3D = w["node"]
		var corners: Array = w["corners"]
		var idx: int = w["target"]
		var goal: Vector3 = corners[idx]
		var to := goal - node.global_position
		to.y = 0.0
		if to.length() < 0.6:
			w["target"] = (idx + 1) % 4
			continue
		var dir := to.normalized()
		node.global_position += dir * float(w["speed"]) * delta
		node.rotation.y = lerp_angle(node.rotation.y, atan2(dir.x, dir.z), clampf(delta * 6.0, 0.0, 1.0))
		w["phase"] = float(w["phase"]) + delta * float(w["speed"]) * 4.2
		node.position.y = 0.16 + absf(sin(float(w["phase"]))) * 0.045
