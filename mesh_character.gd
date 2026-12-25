class_name MeshCharacter
extends Node3D
## Player body built on a real rigged base mesh (Quaternius "Ultimate Modular Men", CC0).
## Dresses it in the outfit, poses it, and drives walk/run cycles on the real skeleton.

const MODEL_PATH := "res://assets/characters/casual_man.b64"
const PRINT_PATH := "res://print.png"
const HEAD_SRC := "res://assets/characters/casual_head.b64"
const TARGET_HEIGHT := 1.80

const TEE_COL := Color(0.94, 0.94, 0.93)
const TROUSER_COL := Color(0.075, 0.075, 0.085)
const SHOE_COL := Color(0.055, 0.055, 0.062)
const SOLE_COL := Color(0.95, 0.95, 0.94)
const HAIR_COL := Color(0.10, 0.07, 0.055)

const MAT_COLORS := {
	"LightBrown": TEE_COL,
	"Purple": TEE_COL,
	"Red": TEE_COL,
	"LightBlue": TROUSER_COL,
	"Grey": TROUSER_COL,
	"Suit": TROUSER_COL,
	"Brown2": TROUSER_COL,
	"Brown": TROUSER_COL,
	"Red_Dark": SHOE_COL,
	"Black": SHOE_COL,
	"Worker_Yellow": TEE_COL,
	"White": SOLE_COL,
}

var sk: Skeleton3D
var look_tee := TEE_COL
var look_trouser := TROUSER_COL
var look_hair := HAIR_COL
var _inst: Node3D = null
var _phase := 0.0
var _idx := {}
var _rest_basis := {}

func _ready() -> void:
	_build()

var _def_pose := {}
var _armature: Node3D = null
var _base_y := 0.0
## frame the rig was authored in, captured before any player yaw is applied:
## world axes mean the same thing whatever way the character is facing
var _ref_basis := Basis.IDENTITY

func _build() -> void:
	if sk != null:
		return
	var inst: Node3D = _load_glb(MODEL_PATH)
	_inst = inst
	if inst == null:
		push_error("character model missing")
		return
	add_child(inst)
	# the glTF armature imports with a -90 deg X rotation that stands the model on its head;
	# the asset is authored Y-up, so neutralise it
	var arm := _find_armature(inst)
	sk = _find_skel(inst)
	if sk == null:
		push_error("no skeleton in character model")
		return
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i)
		_idx[n] = i
		_rest_basis[n] = sk.get_bone_global_rest(i).basis
		_def_pose[i] = sk.get_bone_pose_rotation(i)
	_armature = arm
	if arm != null:
		_base_y = arm.position.y
	var h := _height(inst)
	if h > 0.01:
		var s := TARGET_HEIGHT / h
		inst.scale = Vector3(s, s, s)
		print("mesh height ", h, " scale ", s)
	_ref_basis = sk.global_transform.basis.orthonormalized()
	_swap_head(inst)
	_dress(inst)
	_baggify(inst)
	_add_print(inst)
	if OS.get_environment("MC_NOREST") == "":
		_rest_pose()

func _load_glb(path: String) -> Node3D:
	# the model ships as base64 text so it can live in the repo as a plain file;
	# decode it here and hand the bytes to the glTF importer
	var txt := FileAccess.get_file_as_string(path)
	if txt.length() < 100:
		push_error("character model missing: " + path)
		return null
	var bytes := Marshalls.base64_to_raw(txt)
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_buffer(bytes, "res://assets/characters/", st) != OK:
		push_error("character model could not be parsed")
		return null
	var scene := doc.generate_scene(st)
	return scene as Node3D

func _find_armature(n: Node) -> Node3D:
	if n is Node3D and n.name.to_lower().contains("armature"):
		return n
	for c in n.get_children():
		var r := _find_armature(c)
		if r != null:
			return r
	return null

func _find_skel(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var r := _find_skel(c)
		if r != null:
			return r
	return null

func _meshes(n: Node, out: Array = []) -> Array:
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		_meshes(c, out)
	return out

func _height(n: Node3D) -> float:
	# skinned meshes live in skeleton space, so measure through the skeleton transform
	var gt: Transform3D = sk.global_transform if sk != null else Transform3D.IDENTITY
	var aabb := AABB()
	var first := true
	for mi in _meshes(n):
		var m: Mesh = mi.mesh
		if m == null:
			continue
		var b: AABB = gt * m.get_aabb()
		if first:
			aabb = b
			first = false
		else:
			aabb = aabb.merge(b)
	return aabb.size.y if not first else -0.7

# node name -> {material name -> colour}; the same slot name can mean different
# things on different parts (Purple is the sweatshirt AND the shoe upper)
const PART_COLORS := {
	"Body": {"Purple": TEE_COL},
	"Legs": {"LightBlue": TROUSER_COL},
	"Feet": {"Purple": SHOE_COL, "White": SOLE_COL},
	"Head": {"Hair": HAIR_COL},
}

## the pack is modular: take the short-hair head from the other Casual model
## and put it on this body, keeping the trousers and shoes we already have
func _swap_head(inst: Node3D) -> void:
	var txt := FileAccess.get_file_as_string(HEAD_SRC)
	if txt.length() < 100:
		return
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_buffer(Marshalls.base64_to_raw(txt), "res://assets/characters/", st) != OK:
		return
	var other: Node3D = doc.generate_scene(st)
	if other == null:
		return
	var src_head: MeshInstance3D = null
	for mi in _meshes(other):
		if String(mi.name).to_lower().contains("head"):
			src_head = mi
			break
	var dst_head: MeshInstance3D = null
	for mi in _meshes(inst):
		if String(mi.name).to_lower().contains("head"):
			dst_head = mi
			break
	if src_head == null or dst_head == null:
		other.queue_free()
		return
	var parent: Node = dst_head.get_parent()
	var newmi := MeshInstance3D.new()
	newmi.name = "Head"
	newmi.mesh = src_head.mesh
	newmi.skin = src_head.skin
	newmi.skeleton = src_head.skeleton
	newmi.transform = dst_head.transform
	parent.add_child(newmi)
	dst_head.queue_free()
	other.queue_free()

func _dress(n: Node) -> void:
	for mi in _meshes(n):
		var part := ""
		for key in PART_COLORS:
			if String(mi.name).contains(key):
				part = key
				break
		for s in mi.mesh.get_surface_count():
			var mat = mi.mesh.surface_get_material(s)
			if mat == null or not (mat is BaseMaterial3D):
				continue
			var nm: String = mat.resource_name
			var col = null
			if nm == "Hair":
				col = HAIR_COL
			if part != "" and PART_COLORS[part].has(nm):
				col = PART_COLORS[part][nm]
			elif MAT_COLORS.has(nm):
				col = MAT_COLORS[nm]
			if col == null:
				continue
			if col == TEE_COL:
				col = look_tee
			elif col == TROUSER_COL:
				col = look_trouser
			elif col == HAIR_COL:
				col = look_hair
			var m: BaseMaterial3D = mat.duplicate()
			m.albedo_color = col
			m.roughness = 0.85
			if col == HAIR_COL or col == TEE_COL or col == TROUSER_COL:
				m.albedo_texture = null
			mi.mesh.surface_set_material(s, m)

## baggy silhouette: the stock modular meshes are slim, so widen the trousers and
## the tee, drop the tee hem and lengthen the sleeves to just above the elbow
func _baggify(n: Node) -> void:
	for mi in _meshes(n):
		if not (mi.mesh is ArrayMesh):
			continue
		var nm := String(mi.name)
		var part := ""
		for key in ["Body", "Legs", "Feet", "Head"]:
			if nm.contains(key):
				part = key
				break
		var am: ArrayMesh = mi.mesh
		var out := ArrayMesh.new()
		var changed := false
		for si in am.get_surface_count():
			var arr = am.surface_get_arrays(si)
			var mat = am.surface_get_material(si)
			var mname := ""
			if mat is BaseMaterial3D:
				mname = String(mat.resource_name)
			var wide := 1.0
			if part == "Legs":
				wide = 1.08
			elif part == "Body" and mname == "Purple":
				wide = 1.06
			if wide != 1.0:
				var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var ymin := 1e9
				var ymax := -1e9
				var xmax := 0.0
				for p in v:
					ymin = min(ymin, p.y)
					ymax = max(ymax, p.y)
					xmax = max(xmax, abs(p.x))
				var span: float = max(ymax - ymin, 0.001)
				for i in v.size():
					var p := v[i]
					var f := wide
					if part == "Legs":
						# keep the cuff tight, flare from the calf up
						f = lerpf(1.01, wide, clampf((p.y - ymin) / span * 3.0, 0.0, 1.0))
					v[i] = Vector3(p.x * f, p.y, p.z * f)
				if part == "Body":
					# longer hem only: leave the sleeve tube alone so the tee
					# keeps its shoulders and mid-bicep sleeves
					for i in v.size():
						var p := v[i]
						if p.y - ymin < 0.03:
							v[i] = Vector3(p.x, p.y - 0.05, p.z)
				arr[Mesh.ARRAY_VERTEX] = v
				changed = true
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			out.surface_set_material(out.get_surface_count() - 1, mat)
		if changed:
			mi.mesh = out

func _add_print(n: Node) -> void:
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.21, 0.27)
	q.mesh = qm
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(PRINT_PATH)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.4
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.9
	q.material_override = m
	q.position = Vector3(0.0, 1.30, 0.17)
	n.add_child(q)

## --- skeleton helpers -------------------------------------------------------

func _pose(bone: String, rots: Array) -> void:
	if not _idx.has(bone):
		return
	var i: int = _idx[bone]
	var bg: Basis = _rest_basis[bone]
	var skb: Basis = sk.global_transform.basis
	var q := Quaternion()
	for pair in rots:
		var gaxis: Vector3 = pair[0]
		var ang: float = pair[1]
		var ax_sk: Vector3 = (skb.inverse() * gaxis).normalized()
		var la: Vector3 = (bg.inverse() * ax_sk).normalized()
		q = q * Quaternion(la, ang)
	sk.set_bone_pose_rotation(i, q)

func _wdir(bone: String) -> Vector3:
	var i: int = _idx[bone]
	var a: Vector3 = sk.global_transform * sk.get_bone_global_pose(i).origin
	for c in sk.get_bone_children(i):
		var d: Vector3 = sk.global_transform * sk.get_bone_global_pose(c).origin - a
		if d.length() > 0.000001:
			return d.normalized()
	return Vector3.ZERO

func _aim(bone: String, world_dir: Vector3, iters := 4) -> void:
	if not _idx.has(bone):
		return
	var i: int = _idx[bone]
	var skb: Basis = sk.global_transform.basis.orthonormalized()
	var want: Vector3 = world_dir.normalized()
	var pi: int = sk.get_bone_parent(i)
	var bgp := Basis.IDENTITY
	if pi >= 0:
		bgp = sk.get_bone_global_rest(pi).basis.orthonormalized()
	for k in iters:
		var cur: Vector3 = _wdir(bone)
		if cur.length() < 0.5:
			return
		if cur.dot(want) > 0.99995:
			return
		var q := Quaternion(cur, want)
		var qs: Vector3 = (skb.inverse() * q.get_axis()).normalized()
		var R := Basis(qs, q.get_angle())
		var delta: Basis = bgp.inverse() * R * bgp
		var cur_pose: Quaternion = sk.get_bone_pose_rotation(i)
		sk.set_bone_pose_rotation(i, (cur_pose * delta.get_rotation_quaternion()).normalized())

func _rot(bone: String, world_axis: Vector3, angle: float) -> void:
	if not _idx.has(bone):
		return
	var i: int = _idx[bone]
	var skb: Basis = sk.global_transform.basis.orthonormalized() if OS.get_environment("OLD_ANIM") != "" else _ref_basis
	var ax: Vector3 = (skb.inverse() * world_axis).normalized()
	var gb: Basis = sk.get_bone_global_pose(i).basis.orthonormalized()
	var ax_local: Vector3 = (gb.inverse() * ax).normalized()
	var cur: Quaternion = sk.get_bone_pose_rotation(i)
	sk.set_bone_pose_rotation(i, (cur * Quaternion(ax_local, angle)).normalized())

func _rest_pose() -> void:
	_rot("UpperArm.R", Vector3(0, 0, 1), 1.35)
	_rot("UpperArm.L", Vector3(0, 0, 1), -1.35)
	_rot("LowerArm.R", Vector3(1, 0, 0), -0.12)
	_rot("LowerArm.L", Vector3(1, 0, 0), -0.12)
	_relax_fingers()

func _relax_fingers() -> void:
	var mode := OS.get_environment("FINGER_MODE")
	if mode == "":
		mode = "localz"
	var ax := Vector3(1, 0, 0)
	if mode.ends_with("y"):
		ax = Vector3(0, 1, 0)
	elif mode.ends_with("z"):
		ax = Vector3(0, 0, 1)
	var sgn := -1.0 if mode.begins_with("local") else 1.0
	var a2 := float(OS.get_environment("FC2")) if OS.get_environment("FC2") != "" else 0.40
	var a3 := float(OS.get_environment("FC3")) if OS.get_environment("FC3") != "" else 0.50
	var a4 := float(OS.get_environment("FC4")) if OS.get_environment("FC4") != "" else 0.38
	for side in ["L", "R"]:
		for f in ["Index", "Middle", "Ring", "Pinky"]:
			_curl("%s2.%s" % [f, side], ax, a2 * sgn)
			_curl("%s3.%s" % [f, side], ax, a3 * sgn)
			_curl("%s4.%s" % [f, side], ax, a4 * sgn)
		var tb := float(OS.get_environment("TB")) if OS.get_environment("TB") != "" else 1.1
		var ty := float(OS.get_environment("TY")) if OS.get_environment("TY") != "" else -0.45
		_curl("Thumb2." + side, ax, a2 * 0.4 * tb * sgn)
		_curl("Thumb3." + side, ax, a2 * 0.4 * tb * sgn)
		_curl("Thumb2." + side, Vector3(0, 1, 0), ty * sgn)
		_curl("Thumb3." + side, Vector3(0, 1, 0), ty * 0.6 * sgn)

## rotation in the bone's own pose space: no dependence on the current global
## pose, so it behaves the same mid-animation as it does standing still
var _curl_hits := 0
var _curl_miss := 0

func _curl(bone: String, axis: Vector3, angle: float) -> void:
	if not _idx.has(bone):
		_curl_miss += 1
		return
	_curl_hits += 1
	var i: int = _idx[bone]
	var cur: Quaternion = sk.get_bone_pose_rotation(i)
	sk.set_bone_pose_rotation(i, (cur * Quaternion(axis, angle)).normalized())

## --- animation --------------------------------------------------------------

func _reset_pose() -> void:
	for i in _def_pose:
		sk.set_bone_pose_rotation(int(i), _def_pose[i])


func _grip(a: float) -> void:
	for side in ["L", "R"]:
		for f in ["Index", "Middle", "Ring", "Pinky"]:
			_curl("%s2.%s" % [f, side], Vector3(0, 0, 1), -a)
			_curl("%s3.%s" % [f, side], Vector3(0, 0, 1), -a * 1.25)
			_curl("%s4.%s" % [f, side], Vector3(0, 0, 1), -a * 0.9)
		_curl("Thumb2." + side, Vector3(0, 0, 1), -a * 0.7)
		_curl("Thumb3." + side, Vector3(0, 0, 1), -a * 0.7)

var carrying := false
var _idle_t := 0.0

## arms forward with bent elbows, holding a parcel against the chest
func set_look(tee: Color, trouser: Color, hair: Color) -> void:
	look_tee = tee
	look_trouser = trouser
	look_hair = hair
	if _inst != null:
		_dress(_inst)

func set_carry(on: bool) -> void:
	carrying = on

## one-shot body action for getting in or out of a car; t runs 0..1.
## The move reads as: turn to the door, plant the outside foot, swing the inside
## leg over the sill, drop into the seat. Kept shallow so it does not read as a
## crouch, and the body only travels into the cabin once the leg is over.
func animate_action(t: float, kind: String) -> void:
	_reset_pose()
	_rest_pose()
	var p: float = clampf(t, 0.0, 1.0)
	var inward := p if kind == "get_in" else 1.0 - p
	var e: float = sin(p * PI)
	var sit: float = smoothstep(0.10, 0.85, inward)
	var swing: float = sin(clampf(inward * 1.25, 0.0, 1.0) * PI)

	# torso turns toward the seat and leans in a little
	var turn := -0.42 * sit
	if kind == "get_out":
		turn = -turn
	_rot("Hips", Vector3(0, 1, 0), turn)
	_rot("Chest", Vector3(1, 0, 0), -0.26 * e)
	_rot("Chest", Vector3(0, 1, 0), turn * 0.45)
	_rot("Head", Vector3(1, 0, 0), 0.18 * e)
	_rot("Head", Vector3(0, 1, 0), -turn * 0.6)

	# inside leg lifts and swings over the sill, then tucks down into the footwell
	_rot("UpperLeg.R", Vector3(1, 0, 0), -(0.85 * swing + 0.30 * sit))
	_rot("LowerLeg.R", Vector3(1, 0, 0), -(1.05 * swing + 0.55 * sit))
	_rot("Foot.R", Vector3(1, 0, 0), -0.25 * swing)
	# outside leg stays planted, then tucks in behind it
	_rot("UpperLeg.L", Vector3(1, 0, 0), 0.10 * swing - 0.26 * sit)
	_rot("LowerLeg.L", Vector3(1, 0, 0), -0.35 * sit)

	# near arm reaches for the door frame, far hand steadies on the sill
	_rot("UpperArm.L", Vector3(1, 0, 0), -1.05 * swing)
	_rot("LowerArm.L", Vector3(1, 0, 0), -0.25 * swing)
	_rot("UpperArm.R", Vector3(1, 0, 0), -0.45 * swing)
	_rot("LowerArm.R", Vector3(1, 0, 0), -0.70 * swing)

	_grip(0.28)
	if _armature != null:
		_armature.position.y = _base_y - 0.09 * sit

func animate(delta: float, speed: float, sprinting: bool) -> void:
	_reset_pose()
	_rest_pose()
	var amp: float = clampf(speed / 4.2, 0.0, 1.0)
	var stride: float = 1.35 + speed * 0.80
	_phase = fmod(_phase + delta * stride, TAU)
	_idle_t += delta
	var sw: float = sin(_phase)
	var cw: float = cos(_phase)

	# --- legs -----------------------------------------------------------
	var leg_amp: float = lerpf(0.26, 0.60, amp)
	if sprinting:
		leg_amp *= 1.40
	var knee_mul: float = 2.0 if not sprinting else 2.7
	var knee_l: float = maxf(0.0, -sw) * leg_amp * knee_mul
	var knee_r: float = maxf(0.0, sw) * leg_amp * knee_mul
	_rot("UpperLeg.L", Vector3(1, 0, 0), -leg_amp * sw)
	_rot("UpperLeg.R", Vector3(1, 0, 0), leg_amp * sw)
	_rot("LowerLeg.L", Vector3(1, 0, 0), -knee_l)
	_rot("LowerLeg.R", Vector3(1, 0, 0), -knee_r)
	# heel strike then toe-off
	_rot("Foot.L", Vector3(1, 0, 0), knee_l * 0.35 - leg_amp * sw * 0.35)
	_rot("Foot.R", Vector3(1, 0, 0), knee_r * 0.35 + leg_amp * sw * 0.35)

	# --- hips: twist against the shoulders, side sway with the step ------
	_rot("Hips", Vector3(0, 1, 0), -sw * amp * 0.14)
	_rot("Hips", Vector3(0, 0, 1), cw * amp * 0.055)
	_rot("Hips", Vector3(1, 0, 0), amp * 0.05)
	_rot("Chest", Vector3(0, 1, 0), sw * amp * 0.16)
	_rot("Chest", Vector3(1, 0, 0), -(0.02 + amp * 0.045 + (0.11 if sprinting else 0.0)))
	_rot("Head", Vector3(0, 1, 0), -sw * amp * 0.05)

	# --- arms -----------------------------------------------------------
	var arm_amp: float = leg_amp * (0.85 if not sprinting else 1.15)
	if carrying:
		_rot("UpperArm.L", Vector3(1, 0, 0), -0.20 + sw * 0.03)
		_rot("UpperArm.R", Vector3(1, 0, 0), -0.20 - sw * 0.03)
		_rot("UpperArm.L", Vector3(0, 1, 0), -0.42)
		_rot("UpperArm.R", Vector3(0, 1, 0), 0.42)
		_rot("LowerArm.L", Vector3(1, 0, 0), -0.62)
		_rot("LowerArm.R", Vector3(1, 0, 0), -0.62)
		# palms turn in against the parcel, fingers close round its sides
		var tw := float(OS.get_environment("CT")) if OS.get_environment("CT") != "" else 0.85
		_curl("LowerArm.L", Vector3(0, 1, 0), tw)
		_curl("LowerArm.R", Vector3(0, 1, 0), -tw)
		var g2 := float(OS.get_environment("CG")) if OS.get_environment("CG") != "" else 0.50
		_grip(g2)
		# weight of the parcel: lean back a touch, and keep the box level
		_rot("Chest", Vector3(1, 0, 0), 0.05)
		_rot("Head", Vector3(1, 0, 0), -0.04)
	else:
		_rot("UpperArm.L", Vector3(1, 0, 0), arm_amp * sw)
		_rot("UpperArm.R", Vector3(1, 0, 0), -arm_amp * sw)
		var elbow: float = 0.10 + amp * 0.12 + (1.05 if sprinting else 0.0)
		# a swinging arm straightens as it comes forward so the hand stays at
		# chest height instead of rising to the face
		var drop: float = 0.50 if sprinting else 0.0
		_rot("LowerArm.L", Vector3(1, 0, 0), -elbow - maxf(0.0, sw) * (0.10 + amp * 0.22) + maxf(0.0, -sw) * drop)
		_rot("LowerArm.R", Vector3(1, 0, 0), -elbow - maxf(0.0, -sw) * (0.10 + amp * 0.22) + maxf(0.0, sw) * drop)
		if sprinting:
			_grip(0.62)

	# --- idle: breathing and a small weight shift -----------------------
	if amp < 0.08:
		var br: float = sin(_idle_t * 1.6)
		_rot("Chest", Vector3(1, 0, 0), -0.02 + br * 0.018)
		_rot("Chest", Vector3(0, 0, 1), br * 0.012)
		_rot("Hips", Vector3(0, 0, 1), sin(_idle_t * 0.8) * 0.02)
		_rot("UpperArm.L", Vector3(0, 0, 1), -0.03 + br * 0.02)
		_rot("UpperArm.R", Vector3(0, 0, 1), 0.03 - br * 0.02)
		_rot("Head", Vector3(0, 1, 0), sin(_idle_t * 0.45) * 0.10)
		_rot("Head", Vector3(1, 0, 0), br * 0.02)

	# --- vertical bob ---------------------------------------------------
	if _armature != null:
		var bob: float = absf(cw) * (0.026 if not sprinting else 0.085) * amp
		_armature.position.y = _base_y + bob + (0.006 * sin(_idle_t * 1.6) if amp < 0.08 else 0.0)
	if OS.get_environment("MCDBG") != "" and Engine.get_process_frames() % 60 == 0:
		print("curl hits=", _curl_hits, " miss=", _curl_miss)


func _reset_for_debug() -> void:
	sk.reset_bone_poses()

func get_phase() -> float:
	return _phase
