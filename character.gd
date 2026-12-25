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

## All textures are drawn in code so the model needs no image assets.
func _face_texture() -> ImageTexture:
	var n := 256
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var skin := Color(0.70, 0.485, 0.355)
	var dark := Color(0.055, 0.042, 0.038)
	for y in n:
		for x in n:
			img.set_pixel(x, y, skin)
	# soft light on the forehead and cheeks
	for y in n:
		for x in n:
			var d := Vector2((x - n * 0.5) / (n * 0.32), (y - n * 0.42) / (n * 0.26)).length()
			if d < 1.0:
				img.set_pixel(x, y, img.get_pixel(x, y).lerp(Color(0.78, 0.57, 0.43), (1.0 - d) * 0.35))
	# hairline
	for y in n:
		for x in n:
			var hair_y := n * 0.085 + sin(x * 0.09) * 3.0
			if y < hair_y or (y < n * 0.20 and Vector2((x - n * 0.5) / (n * 0.46), (y - n * 0.10) / (n * 0.11)).length() < 1.0):
				img.set_pixel(x, y, dark)
	# brows
	for i in 2:
		var cx := n * (0.315 if i == 0 else 0.685)
		for y in range(int(n * 0.355), int(n * 0.385)):
			for x in range(int(cx - n * 0.12), int(cx + n * 0.12)):
				var e := Vector2((x - cx) / (n * 0.12), (y - n * 0.37) / (n * 0.018))
				if e.length() < 1.0:
					img.set_pixel(x, y, dark)
	# eyes
	for i in 2:
		var cx := n * (0.315 if i == 0 else 0.685)
		var cy := n * 0.435
		for y in range(int(cy - n * 0.05), int(cy + n * 0.05)):
			for x in range(int(cx - n * 0.085), int(cx + n * 0.085)):
				var e := Vector2((x - cx) / (n * 0.085), (y - cy) / (n * 0.030))
				if e.length() < 1.0:
					img.set_pixel(x, y, Color(0.90, 0.87, 0.84))
		for y in range(int(cy - n * 0.032), int(cy + n * 0.032)):
			for x in range(int(cx - n * 0.040), int(cx + n * 0.040)):
				var e := Vector2((x - cx) / (n * 0.040), (y - cy) / (n * 0.032))
				if e.length() < 1.0:
					var iris := Color(0.30, 0.19, 0.12)
					if e.length() < 0.55:
						iris = Color(0.05, 0.035, 0.03)
					if e.length() < 0.28 and x < cx:
						iris = Color(0.95, 0.95, 0.95)
					img.set_pixel(x, y, iris)
		# upper lid
		for x in range(int(cx - n * 0.088), int(cx + n * 0.088)):
			for y in range(int(cy - n * 0.042), int(cy - n * 0.030)):
				img.set_pixel(x, y, Color(0.14, 0.10, 0.08))
	# nose: shaded sides and nostrils
	for y in range(int(n * 0.44), int(n * 0.62)):
		for x in range(int(n * 0.44), int(n * 0.56)):
			var t := float(y - int(n * 0.44)) / float(int(n * 0.18))
			var w := lerpf(n * 0.015, n * 0.045, t)
			var dx := absf(x - n * 0.5)
			if dx < w:
				img.set_pixel(x, y, img.get_pixel(x, y).lerp(Color(0.50, 0.33, 0.24), 0.35 * (1.0 - dx / w)))
	for i in 2:
		var cx := n * (0.475 if i == 0 else 0.525)
		for y in range(int(n * 0.588), int(n * 0.608)):
			for x in range(int(cx - n * 0.018), int(cx + n * 0.018)):
				if Vector2((x - cx) / (n * 0.018), (y - n * 0.598) / (n * 0.010)).length() < 1.0:
					img.set_pixel(x, y, Color(0.26, 0.17, 0.13))
	# mouth
	for x in range(int(n * 0.40), int(n * 0.60)):
		for y in range(int(n * 0.688), int(n * 0.704)):
			img.set_pixel(x, y, Color(0.44, 0.24, 0.21))
	for x in range(int(n * 0.43), int(n * 0.57)):
		for y in range(int(n * 0.716), int(n * 0.728)):
			img.set_pixel(x, y, Color(0.52, 0.31, 0.27))
	# stubble along the jaw
	for y in range(int(n * 0.55), n):
		for x in n:
			var e := Vector2((x - n * 0.5) / (n * 0.34), (y - n * 0.78) / (n * 0.20))
			if e.length() < 1.0:
				img.set_pixel(x, y, img.get_pixel(x, y).lerp(Color(0.22, 0.15, 0.13), (1.0 - e.length()) * 0.35))
	# ears
	for i in 2:
		var cx := n * (0.10 if i == 0 else 0.90)
		for y in range(int(n * 0.42), int(n * 0.57)):
			for x in range(int(cx - n * 0.05), int(cx + n * 0.05)):
				if Vector2((x - cx) / (n * 0.05), (y - n * 0.495) / (n * 0.075)).length() < 1.0:
					img.set_pixel(x, y, Color(0.62, 0.41, 0.30))
	return ImageTexture.create_from_image(img)

func _print_texture() -> ImageTexture:
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var red := Color(0.78, 0.12, 0.16)
	# four small photo frames in a vertical strip
	for i in 4:
		var y0 := int(n * 0.10) + i * int(n * 0.17)
		for y in range(y0, y0 + int(n * 0.15)):
			for x in range(int(n * 0.30), int(n * 0.56)):
				var edge := y < y0 + 2 or y > y0 + int(n * 0.15) - 3 or x < int(n * 0.30) + 2 or x > int(n * 0.56) - 3
				img.set_pixel(x, y, Color(0.92, 0.92, 0.92) if edge else Color(0.28, 0.32, 0.40))
	# red script strokes across the top of the strip
	var strokes := [
		[Vector2(0.20, 0.30), Vector2(0.34, 0.14)],
		[Vector2(0.34, 0.14), Vector2(0.47, 0.30)],
		[Vector2(0.47, 0.30), Vector2(0.60, 0.18)],
		[Vector2(0.60, 0.18), Vector2(0.74, 0.34)],
		[Vector2(0.28, 0.40), Vector2(0.52, 0.44)],
		[Vector2(0.52, 0.44), Vector2(0.68, 0.37)],
	]
	for st in strokes:
		var a: Vector2 = st[0] * n
		var b: Vector2 = st[1] * n
		var steps := int(a.distance_to(b)) * 2 + 1
		for i in steps:
			var p := a.lerp(b, float(i) / float(steps))
			for dy in range(-3, 4):
				for dx in range(-3, 4):
					var px := int(p.x) + dx
					var py := int(p.y) + dy
					if px >= 0 and px < n and py >= 0 and py < n and dx * dx + dy * dy <= 9:
						img.set_pixel(px, py, red)
	return ImageTexture.create_from_image(img)

func _tex_mat(rough := 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = _face_texture()
	m.roughness = rough
	return m

func _print_mat(rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = _print_texture()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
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



## Drawing helpers for the procedural head map (equirect: u around the head, v top to bottom).
func _px(img: Image, x: int, y: int, c: Color) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	var src := img.get_pixel(x, y)
	var a := c.a
	img.set_pixel(x, y, Color(
		src.r * (1.0 - a) + c.r * a,
		src.g * (1.0 - a) + c.g * a,
		src.b * (1.0 - a) + c.b * a,
		1.0))

func _rect(img: Image, x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
	for y in range(y0, y1):
		for x in range(x0, x1):
			_px(img, x, y, c)

func _ell(img: Image, cx: float, cy: float, rx: float, ry: float, c: Color) -> void:
	for y in range(int(cy - ry), int(cy + ry) + 1):
		for x in range(int(cx - rx), int(cx + rx) + 1):
			var e := Vector2((x - cx) / maxf(rx, 0.001), (y - cy) / maxf(ry, 0.001))
			if e.length() <= 1.0:
				_px(img, x, y, c)

func _line(img: Image, a: Vector2, b: Vector2, c: Color, w: float) -> void:
	var steps := int(a.distance_to(b)) * 2 + 1
	for i in steps:
		var p := a.lerp(b, float(i) / float(steps))
		_ell(img, p.x, p.y, w, w, c)

func _loft(rings: Array, segs: int, mat: Material, parent: Node3D, cap_top := true, cap_bottom := true) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var grid: Array = []
	for r in rings:
		var ring: Array = []
		var y: float = r.x
		var rx: float = r.y
		var rz: float = r.z
		for k in segs + 1:
			var a := TAU * float(k) / float(segs)
			ring.append(Vector3(sin(a) * rx, y, -cos(a) * rz))
		grid.append(ring)
	for i in rings.size() - 1:
		for k in segs:
			var a: Vector3 = grid[i][k]
			var b: Vector3 = grid[i][k + 1]
			var c: Vector3 = grid[i + 1][k + 1]
			var d: Vector3 = grid[i + 1][k]
			for v in [a, b, c, a, c, d]:
				st.add_vertex(v)
	if cap_bottom:
		var c0: Vector3 = grid[0][0]
		for k in segs:
			var a: Vector3 = grid[0][k]
			var b: Vector3 = grid[0][k + 1]
			st.add_vertex(Vector3(0, c0.y, 0))
			st.add_vertex(b)
			st.add_vertex(a)
	if cap_top:
		var n: int = rings.size() - 1
		var c1: Vector3 = grid[n][0]
		for k in segs:
			var a: Vector3 = grid[n][k]
			var b: Vector3 = grid[n][k + 1]
			st.add_vertex(Vector3(0, c1.y, 0))
			st.add_vertex(a)
			st.add_vertex(b)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	parent.add_child(mi)
	return mi


func _taper_head(top: Vector2, bottom: Vector2, height: float, mat: Material, parent: Node3D) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := height * 0.5
	var t := Vector3(top.x * 0.5, h, top.y * 0.5)
	var b := Vector3(bottom.x * 0.5, -h, bottom.y * 0.5)
	var front := Rect2(0.0, 0.0, 1.0, 1.0)
	var plain := Rect2(0.44, 0.06, 0.08, 0.06)
	var quads := [
		[Vector3(-t.x, t.y, -t.z), Vector3(t.x, t.y, -t.z), Vector3(b.x, -h, -b.z), Vector3(-b.x, -h, -b.z), front],
		[Vector3(t.x, t.y, t.z), Vector3(-t.x, t.y, t.z), Vector3(-b.x, -h, b.z), Vector3(b.x, -h, b.z), plain],
		[Vector3(t.x, t.y, -t.z), Vector3(t.x, t.y, t.z), Vector3(b.x, -h, b.z), Vector3(b.x, -h, -b.z), plain],
		[Vector3(-t.x, t.y, t.z), Vector3(-t.x, t.y, -t.z), Vector3(-b.x, -h, -b.z), Vector3(-b.x, -h, b.z), plain],
		[Vector3(-t.x, t.y, -t.z), Vector3(-t.x, t.y, t.z), Vector3(t.x, t.y, t.z), Vector3(t.x, t.y, -t.z), plain],
		[Vector3(-b.x, -h, b.z), Vector3(-b.x, -h, -b.z), Vector3(b.x, -h, -b.z), Vector3(b.x, -h, b.z), plain],
	]
	for q in quads:
		var r: Rect2 = q[4]
		var pts := [q[0], q[1], q[2], q[3]]
		var uv := [
			Vector2(r.position.x, r.position.y),
			Vector2(r.position.x + r.size.x, r.position.y),
			Vector2(r.position.x + r.size.x, r.position.y + r.size.y),
			Vector2(r.position.x, r.position.y + r.size.y),
		]
		for tri in [[0, 2, 1], [0, 3, 2]]:
			for idx in tri:
				st.set_uv(uv[idx])
				st.add_vertex(pts[idx])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	parent.add_child(mi)
	return mi

func _ready() -> void:
	build()

func build() -> void:
	var skin := _mat(Color(0.72, 0.50, 0.37), 0.7)
	var shirt := _mat(Color(0.97, 0.97, 0.98), 0.92)
	var shirt_shade := _mat(Color(0.91, 0.91, 0.94), 0.92)
	var trousers := _mat(Color(0.032, 0.032, 0.038), 0.85)
	var shoe := _mat(Color(0.028, 0.028, 0.034), 0.6)
	var sole := _mat(Color(0.94, 0.94, 0.96), 0.7)
	var hair := _mat(Color(0.035, 0.028, 0.028), 0.95)
	var face_mat := _tex_mat(0.75)

	# ---- hips
	hips = Node3D.new()
	hips.name = "Hips"
	hips.position = Vector3(0, 0.92, 0)
	add_child(hips)
	_loft([Vector3(-0.12, 0.155, 0.135), Vector3(-0.02, 0.165, 0.14), Vector3(0.06, 0.16, 0.135)], 10, trousers, hips)

	# ---- torso: oversized tee, hanging past the hips, sloped shoulders
	torso = Node3D.new()
	torso.name = "Torso"
	torso.position = Vector3(0, 0.10, 0)
	hips.add_child(torso)
	_loft([
		Vector3(-0.19, 0.262, 0.176),   # flared hem lip, hangs loose
		Vector3(-0.155, 0.250, 0.168),  # hem fold
		Vector3(-0.05, 0.248, 0.162),
		Vector3(0.10, 0.242, 0.156),
		Vector3(0.24, 0.242, 0.156),    # waist, still loose
		Vector3(0.36, 0.272, 0.172),    # chest, deeper so the side profile has volume
		Vector3(0.45, 0.288, 0.166),    # upper chest, broad shoulders
		Vector3(0.505, 0.240, 0.142),   # shoulder slope
		Vector3(0.545, 0.150, 0.110),
		Vector3(0.575, 0.086, 0.086),   # collar
	], 12, shirt, torso)
	# hem band, a touch darker, so the bottom edge reads as folded cloth
	_loft([
		Vector3(-0.198, 0.258, 0.174),
		Vector3(-0.150, 0.249, 0.167),
	], 12, shirt_shade, torso, false, false)

	# chest print, proud of the fabric
	var print_mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.13, 0.13)
	print_mi.mesh = q
	print_mi.material_override = _print_mat(0.9)
	print_mi.position = Vector3(-0.085, 0.40, -0.152)
	print_mi.rotation.y = PI
	torso.add_child(print_mi)

	# ---- neck: visible, so the head is not sunk into the shirt
	_loft([Vector3(0.55, 0.062, 0.060), Vector3(0.635, 0.058, 0.056)], 10, skin, torso)

	# ---- head: tapered skull (narrow chin, wide temples) with the painted face
	head = Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 0.635, 0)
	torso.add_child(head)
	var head_mi := _taper_head(Vector2(0.222, 0.232), Vector2(0.156, 0.178), 0.255, face_mat, head)
	head_mi.position.y = 0.130
	# jaw and chin wedge, so the head is not a straight block
	_box(Vector3(0.126, 0.058, 0.160), Vector3(0, -0.004, -0.008), _mat(Color(0.56, 0.38, 0.27), 0.75), head)
	# hair: a low cap hugging the skull, a back mass, and side sweeps
	var hair_mat := _mat(Color(0.050, 0.038, 0.034), 1.0)
	_box(Vector3(0.236, 0.082, 0.252), Vector3(0, 0.240, 0.008), hair_mat, head)
	_box(Vector3(0.222, 0.130, 0.078), Vector3(0, 0.180, 0.098), hair_mat, head)
	for s2 in [-1.0, 1.0]:
		_box(Vector3(0.020, 0.120, 0.150), Vector3(0.108 * s2, 0.190, 0.020), hair_mat, head)
	for s2 in [-1.0, 1.0]:
		_box(Vector3(0.020, 0.060, 0.048), Vector3(0.104 * s2, 0.112, 0.012), _mat(Color(0.66, 0.44, 0.32), 0.7), head)

	# ---- arms: sloped sleeve, real upper-arm mass, thicker forearm, bigger hand
	for s2 in [-1.0, 1.0]:
		var ua := Node3D.new()
		ua.position = Vector3(0.236 * s2, 0.442, 0)
		torso.add_child(ua)
		# deltoid cap: fills the joint so the arm does not look stuck on
		_loft([
			Vector3(0.020, 0.060, 0.062),   # starts below the shoulder slope
			Vector3(-0.020, 0.084, 0.086),
			Vector3(-0.070, 0.092, 0.092),
			Vector3(-0.115, 0.088, 0.086),
		], 12, shirt_shade, ua, false, false)
		_loft([
			Vector3(-0.015, 0.092, 0.090),
			Vector3(-0.07, 0.110, 0.106),
			Vector3(-0.175, 0.098, 0.094),
			Vector3(-0.225, 0.080, 0.078),   # opening closes onto the arm, no gap
		], 10, shirt_shade, ua, false, false)
		_loft([
			Vector3(0.02, 0.080, 0.080),
			Vector3(-0.09, 0.088, 0.086),
			Vector3(-0.20, 0.078, 0.076),
			Vector3(-0.30, 0.070, 0.068),
		], 10, skin, ua)
		upper_arms.append(ua)

		var fa := Node3D.new()
		fa.position = Vector3(0, -0.30, 0)
		ua.add_child(fa)
		_loft([
			Vector3(0.0, 0.070, 0.068),
			Vector3(-0.09, 0.074, 0.072),
			Vector3(-0.20, 0.062, 0.060),
			Vector3(-0.27, 0.050, 0.048),
		], 10, skin, fa)
		# hand: palm, mitten finger mass and a thumb, so it reads as a hand at distance
		_box(Vector3(0.080, 0.098, 0.064), Vector3(0, -0.303, 0.004), skin, fa)
		_box(Vector3(0.076, 0.060, 0.058), Vector3(0.002 * s2, -0.372, 0.006), skin, fa)
		_box(Vector3(0.030, 0.062, 0.032), Vector3(-0.048 * s2, -0.318, -0.020), skin, fa)
		forearms.append(fa)

	# ---- legs: baggy trousers that break over the shoe
	for s2 in [-1.0, 1.0]:
		var th := Node3D.new()
		th.position = Vector3(0.105 * s2, -0.02, 0)
		hips.add_child(th)
		_loft([
			Vector3(0.02, 0.145, 0.150),
			Vector3(-0.10, 0.150, 0.155),
			Vector3(-0.26, 0.140, 0.145),
			Vector3(-0.42, 0.128, 0.132),
		], 10, trousers, th)
		thighs.append(th)

		var sh := Node3D.new()
		sh.position = Vector3(0, -0.42, 0)
		th.add_child(sh)
		_loft([
			Vector3(0.0, 0.128, 0.132),
			Vector3(-0.14, 0.138, 0.142),
			Vector3(-0.30, 0.132, 0.136),
			Vector3(-0.355, 0.138, 0.142),   # trouser break above the shoe
		], 10, trousers, sh)
		# cuff that folds and hangs over the sneaker
		_loft([
			Vector3(-0.352, 0.140, 0.144),
			Vector3(-0.408, 0.154, 0.158),
			Vector3(-0.432, 0.158, 0.162),
		], 10, trousers, sh, false, false)
		shins.append(sh)

		var ft := Node3D.new()
		ft.position = Vector3(0, -0.40, 0)
		sh.add_child(ft)
		_box(Vector3(0.135, 0.055, 0.275), Vector3(0, -0.028, -0.045), shoe, ft)
		_box(Vector3(0.142, 0.032, 0.282), Vector3(0, -0.062, -0.045), sole, ft)
		_box(Vector3(0.128, 0.055, 0.09), Vector3(0, 0.018, 0.065), shoe, ft)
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
	var stride := (3.6 if run else 1.9) + speed * (0.14 if run else 0.05)
	_phase += delta * stride * (2.0 if run else 1.6)
	var amp := clampf(speed / (8.8 if run else 4.4), 0.35, 1.0)
	var leg_amp := (1.02 if run else 0.50) * amp
	var arm_amp := (1.05 if run else 0.40) * amp
	var s := sin(_phase)

	for i in 2:
		var sign_ := 1.0 if i == 0 else -1.0
		var leg_s := s * sign_
		thighs[i].rotation.x = leg_s * leg_amp
		# knee only bends backwards, hardest just after the leg swings forward
		var bend := clampf(-sin(_phase * 1.0 + PI * 0.35) * sign_, 0.0, 1.0)
		shins[i].rotation.x = -(0.08 + bend * (1.25 if run else 0.58))
		feet[i].rotation.x = -thighs[i].rotation.x * 0.35 - shins[i].rotation.x * 0.45

		upper_arms[i].rotation.x = -leg_s * arm_amp
		upper_arms[i].rotation.z = (-0.09 if run else 0.06) * sign_
		forearms[i].rotation.x = -(1.05 if run else 0.28) - (0.55 if run else 0.25) * clampf(absf(leg_s), 0.0, 1.0)

	hips.position.y = 0.92 + absf(cos(_phase)) * (0.085 if run else 0.028) - (0.02 if run else 0.0)
	hips.rotation.y = sin(_phase) * (0.10 if run else 0.06)
	torso.rotation.x = lerpf(torso.rotation.x, (0.30 if run else 0.05), delta * 6.0)
	torso.rotation.y = -sin(_phase) * (0.08 if run else 0.05)
	head.rotation.y = lerpf(head.rotation.y, 0.0, delta * 4.0)
	head.rotation.x = -torso.rotation.x * 0.6
