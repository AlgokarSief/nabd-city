class_name Animals
extends Node3D
## Street cats and dogs wandering the sidewalks.

var _animals: Array = []
var _rng := RandomNumberGenerator.new()

const HALF := 144.0
const CELL := 48.0

func setup(count: int) -> void:
	_rng.seed = 3131
	for i in count:
		_spawn(i % 3 == 0)

func seed_near(points: Array) -> void:
	for k in mini(points.size(), _animals.size()):
		var node: Node3D = _animals[k]["node"]
		node.global_position = points[k]
		_animals[k]["home"] = points[k]

func _spawn(is_dog: bool) -> void:
	var i := _rng.randi_range(0, 5)
	var j := _rng.randi_range(0, 5)
	var center := Vector3(-HALF + i * CELL + CELL * 0.5, 0.16, -HALF + j * CELL + CELL * 0.5)
	var home := center + Vector3(_rng.randf_range(-16.0, 16.0), 0, _rng.randf_range(-16.0, 16.0))

	var node := Node3D.new()
	add_child(node)

	var s := 1.35 if is_dog else 1.0
	var body_col := Color(0.32, 0.24, 0.18) if is_dog else Color(0.55, 0.40, 0.25)
	if not is_dog and _rng.randf() < 0.4:
		body_col = Color(0.18, 0.17, 0.17)
	var fur := StandardMaterial3D.new()
	fur.albedo_color = body_col
	fur.roughness = 0.9

	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.26, 0.24, 0.62) * s
	body.mesh = bm
	body.material_override = fur
	body.position = Vector3(0, 0.28 * s, 0)
	node.add_child(body)

	var head := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(0.2, 0.2, 0.2) * s
	head.mesh = hm
	head.material_override = fur
	head.position = Vector3(0, 0.36 * s, -0.38 * s)
	node.add_child(head)

	for sx in [-1.0, 1.0]:
		var ear := MeshInstance3D.new()
		var em := BoxMesh.new()
		em.size = Vector3(0.06, 0.09, 0.03) * s
		ear.mesh = em
		ear.material_override = fur
		ear.position = Vector3(0.06 * sx * s, 0.47 * s, -0.40 * s)
		node.add_child(ear)
		for zz in [-1.0, 1.0]:
			var leg := MeshInstance3D.new()
			var lm := BoxMesh.new()
			lm.size = Vector3(0.07, 0.22, 0.07) * s
			leg.mesh = lm
			leg.material_override = fur
			leg.position = Vector3(0.09 * sx * s, 0.11 * s, 0.2 * zz * s)
			node.add_child(leg)

	var tail := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(0.05, 0.05, 0.34) * s
	tail.mesh = tm
	tail.material_override = fur
	tail.position = Vector3(0, 0.34 * s, 0.42 * s)
	tail.rotation.x = -0.5
	node.add_child(tail)

	node.global_position = home
	_animals.append({
		"node": node,
		"home": home,
		"dir": Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)).normalized(),
		"speed": _rng.randf_range(0.9, 2.2) * (1.2 if is_dog else 1.0),
		"timer": _rng.randf_range(0.5, 3.0),
		"tail": tail,
		"moving": true,
	})

func _physics_process(delta: float) -> void:
	for a in _animals:
		var node: Node3D = a["node"]
		var timer: float = float(a["timer"]) - delta
		if timer <= 0.0:
			timer = _rng.randf_range(0.8, 3.2)
			var home: Vector3 = a["home"]
			var away := node.global_position - home
			if away.length() > 14.0:
				a["dir"] = (home - node.global_position).normalized()
			else:
				a["dir"] = Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)).normalized()
			a["moving"] = _rng.randf() < 0.7
		a["timer"] = timer
		if bool(a["moving"]):
			var dir: Vector3 = a["dir"]
			var p := node.global_position + dir * float(a["speed"]) * delta
			p.y = 0.16
			node.global_position = p
			node.rotation.y = lerp_angle(node.rotation.y, atan2(dir.x, dir.z), clampf(delta * 5.0, 0.0, 1.0))
		var tail: Node3D = a["tail"]
		tail.rotation.z = sin(Time.get_ticks_msec() * 0.004 + float(a["speed"])) * 0.4
