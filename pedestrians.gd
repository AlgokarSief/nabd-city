class_name Pedestrians
extends Node3D
## People walking the block perimeters. Decoration only: no collision, no behaviour beyond walking.

const CELL := 48.0
const BLOCK := 34.0
const HALF := 96.0

var _walkers: Array = []
var _rng := RandomNumberGenerator.new()
var _look_i := 0

## Twelve fixed city looks so the street reads as different people, not noise.
const LOOKS := [
	{"female": false, "shirt": Color(0.92, 0.92, 0.90), "pants": Color(0.17, 0.20, 0.30), "skin": Color(0.66, 0.48, 0.36), "head": "hair_dark", "h": 1.00},
	{"female": true, "shirt": Color(0.52, 0.14, 0.18), "pants": Color(0.12, 0.12, 0.14), "skin": Color(0.72, 0.55, 0.42), "head": "scarf_white", "h": 0.96},
	{"female": false, "shirt": Color(0.35, 0.42, 0.26), "pants": Color(0.42, 0.40, 0.36), "skin": Color(0.55, 0.39, 0.28), "head": "beard", "h": 1.04},
	{"female": true, "shirt": Color(0.18, 0.45, 0.46), "pants": Color(0.20, 0.24, 0.34), "skin": Color(0.60, 0.44, 0.33), "head": "scarf_black", "h": 0.94},
	{"female": false, "shirt": Color(0.86, 0.66, 0.22), "pants": Color(0.14, 0.14, 0.16), "skin": Color(0.70, 0.52, 0.39), "head": "cap_red", "h": 0.98},
	{"female": false, "shirt": Color(0.55, 0.66, 0.78), "pants": Color(0.62, 0.56, 0.44), "skin": Color(0.76, 0.60, 0.47), "head": "hair_brown", "h": 1.02},
	{"female": true, "shirt": Color(0.44, 0.26, 0.52), "pants": Color(0.16, 0.18, 0.26), "skin": Color(0.68, 0.50, 0.38), "head": "hair_dark", "h": 1.00},
	{"female": false, "shirt": Color(0.48, 0.50, 0.54), "pants": Color(0.13, 0.13, 0.15), "skin": Color(0.58, 0.42, 0.31), "head": "bald", "h": 1.06},
	{"female": false, "shirt": Color(0.26, 0.48, 0.32), "pants": Color(0.44, 0.40, 0.30), "skin": Color(0.64, 0.47, 0.35), "head": "hair_dark", "h": 0.97},
	{"female": true, "shirt": Color(0.88, 0.82, 0.70), "pants": Color(0.38, 0.30, 0.24), "skin": Color(0.70, 0.53, 0.40), "head": "scarf_beige", "h": 0.93},
	{"female": false, "shirt": Color(0.16, 0.16, 0.18), "pants": Color(0.24, 0.30, 0.46), "skin": Color(0.62, 0.45, 0.34), "head": "cap_black", "h": 1.01},
	{"female": true, "shirt": Color(0.80, 0.46, 0.52), "pants": Color(0.46, 0.46, 0.48), "skin": Color(0.74, 0.57, 0.44), "head": "hair_brown", "h": 0.99},
]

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
	var look: Dictionary = LOOKS[_look_i % LOOKS.size()]
	_look_i += 1
	var female: bool = look["female"]
	var shirt: Color = look["shirt"]
	var skin: Color = look["skin"]
	var pants: Color = look["pants"]
	var head_kind: String = look["head"]
	node.scale = Vector3.ONE * float(look["h"])

	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.24 if not female else 0.22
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
	leg_box.size = Vector3(0.34, 0.6, 0.24) if not female else Vector3(0.40, 0.62, 0.30)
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

	if head_kind.begins_with("scarf"):
		var scarf_col := Color(0.80, 0.78, 0.74)
		if head_kind == "scarf_black":
			scarf_col = Color(0.10, 0.10, 0.12)
		elif head_kind == "scarf_beige":
			scarf_col = Color(0.72, 0.64, 0.50)
		var hair := MeshInstance3D.new()
		var hs := SphereMesh.new()
		hs.radius = 0.215
		hs.height = 0.44
		hair.mesh = hs
		var hm2 := StandardMaterial3D.new()
		hm2.albedo_color = scarf_col
		hm2.roughness = 0.9
		hair.material_override = hm2
		hair.position = Vector3(0, 1.64, 0.02)
		node.add_child(hair)
		var drape := MeshInstance3D.new()
		var dbox := BoxMesh.new()
		dbox.size = Vector3(0.34, 0.30, 0.16)
		drape.mesh = dbox
		drape.material_override = hm2
		drape.position = Vector3(0, 1.46, 0.12)
		node.add_child(drape)
	elif head_kind.begins_with("cap"):
		var cap_col := Color(0.60, 0.12, 0.12) if head_kind == "cap_red" else Color(0.10, 0.10, 0.12)
		var capm := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.20
		cyl.bottom_radius = 0.21
		cyl.height = 0.12
		capm.mesh = cyl
		var cm := StandardMaterial3D.new()
		cm.albedo_color = cap_col
		cm.roughness = 0.8
		capm.material_override = cm
		capm.position = Vector3(0, 1.80, 0)
		node.add_child(capm)
	elif head_kind != "bald":
		var hair_col := Color(0.10, 0.08, 0.07) if head_kind == "hair_dark" else Color(0.32, 0.20, 0.12)
		var hair2 := MeshInstance3D.new()
		var hs2 := SphereMesh.new()
		hs2.radius = 0.205
		hs2.height = 0.30
		hair2.mesh = hs2
		var hm3 := StandardMaterial3D.new()
		hm3.albedo_color = hair_col
		hm3.roughness = 0.95
		hair2.material_override = hm3
		hair2.position = Vector3(0, 1.74, -0.01)
		node.add_child(hair2)

	if head_kind == "beard":
		var beard := MeshInstance3D.new()
		var bb := BoxMesh.new()
		bb.size = Vector3(0.26, 0.14, 0.10)
		beard.mesh = bb
		var bm := StandardMaterial3D.new()
		bm.albedo_color = Color(0.12, 0.10, 0.09)
		bm.roughness = 0.95
		beard.material_override = bm
		beard.position = Vector3(0, 1.50, 0.12)
		node.add_child(beard)

	node.global_position = corners[_rng.randi_range(0, 3)]
	_walkers.append({
		"node": node,
		"corners": corners,
		"target": _rng.randi_range(0, 3),
		"speed": _rng.randf_range(1.1, 1.7),
		"phase": _rng.randf() * TAU,
	})

func add_walker_at(pos: Vector3) -> void:
	_spawn()
	var w: Dictionary = _walkers[_walkers.size() - 1]
	var node: Node3D = w["node"]
	node.global_position = pos
	var r := 9.0
	var corners := [
		pos + Vector3(-r, 0, -r), pos + Vector3(r, 0, -r),
		pos + Vector3(r, 0, r), pos + Vector3(-r, 0, r),
	]
	w["corners"] = corners
	w["target"] = 2

func nearest(pos: Vector3, radius: float) -> Node3D:
	var best: Node3D = null
	var best_d := radius
	for w in _walkers:
		var node: Node3D = w["node"]
		if not is_instance_valid(node):
			continue
		var d := node.global_position.distance_to(pos)
		if d < best_d:
			best_d = d
			best = node
	return best

func startle(at: Vector3, radius: float) -> void:
	for w in _walkers:
		var node: Node3D = w["node"]
		var away := node.global_position - at
		away.y = 0.0
		if away.length() < radius:
			w["flee"] = 2.2
			w["flee_dir"] = away.normalized()

func seed_near(pos: Vector3, n: int) -> void:
	for k in mini(n, _walkers.size()):
		var node: Node3D = _walkers[k]["node"]
		node.global_position = pos + Vector3(randf_range(-3, 3), 0, randf_range(-6, 6))

func _physics_process(delta: float) -> void:
	for w in _walkers:
		var node: Node3D = w["node"]
		if w.has("flee") and float(w["flee"]) > 0.0:
			w["flee"] = float(w["flee"]) - delta
			var fd: Vector3 = w["flee_dir"]
			node.global_position += fd * 3.4 * delta
			node.rotation.y = lerp_angle(node.rotation.y, atan2(fd.x, fd.z), clampf(delta * 8.0, 0.0, 1.0))
			w["phase"] = float(w["phase"]) + delta * 12.0
			node.position.y = 0.16 + absf(sin(float(w["phase"]))) * 0.06
			continue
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
