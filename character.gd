class_name GameCharacter
extends Node3D
## Low-poly human built from code: oversized white tee with a chest print,
## black trousers, black sneakers with white soles, painted face texture.
## Rigged with a real joint hierarchy so idle / walk / run read from any angle.

const HEIGHT := 1.84

var hips: Node3D
var torso: Node3D
var head: Node3D
var upper_arms: Array[Node3D] = []
var forearms: Array[Node3D] = []
var thighs: Array[Node3D] = []
var shins: Array[Node3D] = []
var feet: Array[Node3D] = []

var _phase := 0.0
var _idle_t := 0.0
var _mode := "idle"

# ------------------------------------------------------------------ materials
func _mat(c: Color, rough := 0.85, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m

func _tex_mat(path: String, rough := 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var img := Image.new()
	if img.load(path) == OK:
		var t := ImageTexture.create_from_image(img)
		m.albedo_texture = t
	m.roughness = rough
	return m

# ------------------------------------------------------------------ geometry
func _box(size: Vector3, pos: Vector3, mat: Material, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

## Four-sided tapered block: different size at top and bottom, optional lean.
func _taper(top: Vector2, bottom: Vector2, height: float, mat: Material, parent: Node3D) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := height * 0.5
	var t := Vector3(top.x * 0.5, h, top.y * 0.5)
	var b := Vector3(bottom.x * 0.5, -h, bottom.y * 0.5)
	var v := [
		Vector3(-t.x, t.y, -t.z), Vector3(t.x, t.y, -t.z), Vector3(t.x, t.y, t.z), Vector3(-t.x, t.y, t.z),
		Vector3(-b.x, b.y, -b.z), Vector3(b.x, b.y, -b.z), Vector3(b.x, b.y, b.z), Vector3(-b.x, b.y, b.z),
	]
	var faces := [
		[0, 1, 2, 3], [7, 6, 5, 4], [3, 2, 6, 7], [4, 5, 1, 0], [5, 6, 2, 1], [0, 3, 7, 4],
	]
	for f in faces:
		var a: Vector3 = v[f[0]]
		var bb: Vector3 = v[f[1]]
		var c: Vector3 = v[f[2]]
		var d: Vector3 = v[f[3]]
		for p in [a, bb, c, a, c, d]:
			st.add_vertex(p)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	parent.add_child(mi)
	return mi

## Head block whose front face carries the painted face texture.
func _head_mesh(size: Vector3, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x := size.x * 0.5
	var y := size.y * 0.5
	var z := size.z * 0.5
	var plain := Rect2(0.44, 0.06, 0.08, 0.06)   # a patch of bare forehead skin
	var face := Rect2(0.0, 0.0, 1.0, 1.0)
	var quads := [
		[Vector3(-x, -y, -z), Vector3(x, -y, -z), Vector3(x, y, -z), Vector3(-x, y, -z), face],
		[Vector3(x, -y, z), Vector3(-x, -y, z), Vector3(-x, y, z), Vector3(x, y, z), plain],
		[Vector3(x, -y, -z), Vector3(x, -y, z), Vector3(x, y, z), Vector3(x, y, -z), plain],
		[Vector3(-x, -y, z), Vector3(-x, -y, -z), Vector3(-x, y, -z), Vector3(-x, y, z), plain],
		[Vector3(-x, y, -z), Vector3(x, y, -z), Vector3(x, y, z), Vector3(-x, y, z), plain],
		[Vector3(-x, -y, z), Vector3(x, -y, z), Vector3(x, -y, -z), Vector3(-x, -y, -z), plain],
	]
	for q in quads:
		var r: Rect2 = q[4]
		var p0: Vector3 = q[0]
		var p1: Vector3 = q[1]
		var p2: Vector3 = q[2]
		var p3: Vector3 = q[3]
		var uv := [
			Vector2(r.position.x, r.position.y + r.size.y),
			Vector2(r.position.x + r.size.x, r.position.y + r.size.y),
			Vector2(r.position.x + r.size.x, r.position.y),
			Vector2(r.position.x, r.position.y),
		]
		var order := [[0, 1, 2], [0, 2, 3]]
		for tri in order:
			for idx in tri:
				st.set_uv(uv[idx])
				st.add_vertex([p0, p1, p2, p3][idx])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	return mi

# ------------------------------------------------------------------ build
func _ready() -> void:
	build()

func build() -> void:
	var skin := _mat(Color(0.72, 0.50, 0.37), 0.7)
	var shirt := _mat(Color(0.97, 0.97, 0.98), 0.92)
	var shirt_shade := _mat(Color(0.90, 0.90, 0.93), 0.92)
	var trousers := _mat(Color(0.032, 0.032, 0.038), 0.85)
	var shoe := _mat(Color(0.028, 0.028, 0.034), 0.6)
	var sole := _mat(Color(0.94, 0.94, 0.96), 0.7)
	var hair := _mat(Color(0.035, 0.028, 0.028), 0.95)
	var face_mat := _tex_mat("res://face.png", 0.75)

	# ---- hips / pelvis
	hips = Node3D.new()
	hips.name = "Hips"
	hips.position = Vector3(0, 0.92, 0)
	add_child(hips)
	_taper(Vector2(0.34, 0.23), Vector2(0.32, 0.22), 0.20, trousers, hips).position.y = -0.02

	# ---- torso: oversized tee, wider at the hem than the waist
	torso = Node3D.new()
	torso.name = "Torso"
	torso.position = Vector3(0, 0.10, 0)
	hips.add_child(torso)
	var chest := _taper(Vector2(0.47, 0.26), Vector2(0.49, 0.27), 0.62, shirt, torso)
	chest.position.y = 0.31
	# shoulder caps so the tee reads oversized at the top
	_taper(Vector2(0.50, 0.27), Vector2(0.47, 0.26), 0.09, shirt_shade, torso).position.y = 0.575
	# chest print, sitting proud of the fabric
	var print_mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.13, 0.13)
	print_mi.mesh = q
	print_mi.material_override = _tex_mat("res://print.png", 0.9)
	print_mi.position = Vector3(-0.09, 0.42, -0.145)
	print_mi.rotation.y = PI
	torso.add_child(print_mi)

	# ---- neck + head
	var neck := _taper(Vector2(0.105, 0.105), Vector2(0.125, 0.125), 0.08, skin, torso)
	neck.position.y = 0.64
	head = Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 0.685, 0)
	torso.add_child(head)
	var head_mesh := _head_mesh(Vector3(0.215, 0.25, 0.225), face_mat)
	head_mesh.position.y = 0.13
	head.add_child(head_mesh)
	# hair: cap, side fade, and a few curls for a non-flat silhouette
	_box(Vector3(0.238, 0.085, 0.248), Vector3(0, 0.255, 0.005), hair, head)
	_box(Vector3(0.238, 0.11, 0.075), Vector3(0, 0.20, 0.10), hair, head)
	for s in [-1.0, 1.0]:
		_box(Vector3(0.028, 0.11, 0.20), Vector3(0.114 * s, 0.20, 0.01), hair, head)
	for i in 6:
		var c := _box(Vector3(0.055, 0.045, 0.055), Vector3(-0.075 + i * 0.03, 0.275, -0.055 + (i % 2) * 0.06), hair, head)
		c.rotation.y = i * 0.5
	# ears
	for s in [-1.0, 1.0]:
		_box(Vector3(0.02, 0.055, 0.045), Vector3(0.105 * s, 0.115, 0.01), skin, head)

	# ---- arms: short sleeves, bare forearms
	for s in [-1.0, 1.0]:
		var ua := Node3D.new()
		ua.position = Vector3(0.235 * s, 0.56, 0)
		torso.add_child(ua)
		# sleeve
		var sleeve := _taper(Vector2(0.14, 0.155), Vector2(0.12, 0.135), 0.20, shirt_shade, ua)
		sleeve.position.y = -0.10
		var upper_skin := _taper(Vector2(0.085, 0.09), Vector2(0.075, 0.08), 0.16, skin, ua)
		upper_skin.position.y = -0.26
		upper_arms.append(ua)

		var fa := Node3D.new()
		fa.position = Vector3(0, -0.34, 0)
		ua.add_child(fa)
		var fore := _taper(Vector2(0.075, 0.08), Vector2(0.062, 0.07), 0.26, skin, fa)
		fore.position.y = -0.13
		var hand := _box(Vector3(0.085, 0.115, 0.062), Vector3(0, -0.305, 0.005), skin, fa)
		hand.rotation.x = 0.12
		forearms.append(fa)

	# ---- legs: baggy trousers, tapered to the ankle
	for s in [-1.0, 1.0]:
		var th := Node3D.new()
		th.position = Vector3(0.105 * s, -0.02, 0)
		hips.add_child(th)
		var thigh := _taper(Vector2(0.185, 0.20), Vector2(0.165, 0.18), 0.42, trousers, th)
		thigh.position.y = -0.21
		thighs.append(th)

		var sh := Node3D.new()
		sh.position = Vector3(0, -0.42, 0)
		th.add_child(sh)
		var shin := _taper(Vector2(0.16, 0.175), Vector2(0.135, 0.15), 0.40, trousers, sh)
		shin.position.y = -0.20
		shins.append(sh)

		var ft := Node3D.new()
		ft.position = Vector3(0, -0.40, 0)
		sh.add_child(ft)
		_box(Vector3(0.135, 0.055, 0.27), Vector3(0, -0.03, -0.045), shoe, ft)
		_box(Vector3(0.14, 0.035, 0.275), Vector3(0, -0.065, -0.045), sole, ft)
		_box(Vector3(0.13, 0.05, 0.09), Vector3(0, 0.015, 0.06), shoe, ft)
		feet.append(ft)

# ------------------------------------------------------------------ animation
## speed in m/s, sprinting picks the run cycle.
func animate(delta: float, speed: float, sprinting: bool) -> void:
	_idle_t += delta
	if speed < 0.35:
		_mode = "idle"
	elif sprinting or speed > 6.0:
		_mode = "run"
	else:
		_mode = "walk"

	if _mode == "idle":
		var breath := sin(_idle_t * 1.5)
		torso.rotation.x = lerpf(torso.rotation.x, 0.02 + breath * 0.008, delta * 4.0)
		torso.position.y = lerpf(torso.position.y, 0.10 + breath * 0.004, delta * 4.0)
		for i in 2:
			thighs[i].rotation.x = lerpf(thighs[i].rotation.x, 0.02 * (1 if i == 0 else -1), delta * 5.0)
			shins[i].rotation.x = lerpf(shins[i].rotation.x, -0.03, delta * 5.0)
			upper_arms[i].rotation.x = lerpf(upper_arms[i].rotation.x, 0.03, delta * 4.0)
			upper_arms[i].rotation.z = lerpf(upper_arms[i].rotation.z, 0.06 * (-1 if i == 0 else 1), delta * 4.0)
			forearms[i].rotation.x = lerpf(forearms[i].rotation.x, -0.18, delta * 4.0)
		head.rotation.y = lerpf(head.rotation.y, sin(_idle_t * 0.5) * 0.12, delta * 2.0)
		return

	var run := _mode == "run"
	var stride := (2.9 if run else 2.2) + speed * (0.10 if run else 0.06)
	_phase += delta * stride * (2.0 if run else 1.6)
	var amp := clampf(speed / (8.8 if run else 4.4), 0.35, 1.0)
	var leg_amp := (0.95 if run else 0.62) * amp
	var arm_amp := (0.95 if run else 0.55) * amp
	var s := sin(_phase)

	for i in 2:
		var sign_ := 1.0 if i == 0 else -1.0
		var leg_s := s * sign_
		thighs[i].rotation.x = leg_s * leg_amp
		# knee only bends backwards, hardest just after the leg swings forward
		var bend := clampf(-sin(_phase * 1.0 + PI * 0.35) * sign_, 0.0, 1.0)
		shins[i].rotation.x = -(0.10 + bend * (1.15 if run else 0.75))
		feet[i].rotation.x = -thighs[i].rotation.x * 0.35 - shins[i].rotation.x * 0.45

		upper_arms[i].rotation.x = -leg_s * arm_amp
		upper_arms[i].rotation.z = (0.05 if run else 0.07) * sign_
		forearms[i].rotation.x = -(0.35 + (0.75 if run else 0.35) * clampf(absf(leg_s), 0.0, 1.0))

	hips.position.y = 0.92 + absf(cos(_phase)) * (0.055 if run else 0.03) - (0.02 if run else 0.0)
	hips.rotation.y = sin(_phase) * (0.10 if run else 0.06)
	torso.rotation.x = lerpf(torso.rotation.x, (0.20 if run else 0.07), delta * 6.0)
	torso.rotation.y = -sin(_phase) * (0.08 if run else 0.05)
	head.rotation.y = lerpf(head.rotation.y, 0.0, delta * 4.0)
	head.rotation.x = -torso.rotation.x * 0.6
