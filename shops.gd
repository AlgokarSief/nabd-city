class_name Shops
extends Node3D
## Street shops with awnings and Arabic signs. «بجه» is spelled exactly as he wrote it.

var _font: Font

func setup(city: City) -> void:
	_font = _load_font()
	for spot in city.shop_spots():
		_build(spot)

func _load_font() -> Font:
	var f := FontFile.new()
	if f.load_dynamic_font("res://Cairo-Regular.ttf") != OK:
		return ThemeDB.fallback_font
	return f

func _mat(c: Color, rough := 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m

func _box(size: Vector3, pos: Vector3, mat: Material, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func _build(spot: Dictionary) -> void:
	var root := Node3D.new()
	root.position = spot["pos"]
	root.rotation.y = spot["yaw"]
	add_child(root)

	var name_text: String = spot["name"]
	var accent: Color = spot["color"]
	var wall := _mat(Color(0.80, 0.76, 0.70))
	var dark := _mat(Color(0.09, 0.09, 0.10), 0.5)

	_box(Vector3(5.6, 3.4, 3.2), Vector3(0, 1.7, -0.4), wall, root)
	_box(Vector3(4.0, 2.2, 0.3), Vector3(0, 1.25, 1.32), dark, root)
	var shutter := _mat(accent, 0.7)
	_box(Vector3(4.2, 0.45, 0.35), Vector3(0, 2.55, 1.35), shutter, root)

	var awn := _mat(accent.darkened(0.1), 0.85)
	var awning := _box(Vector3(6.0, 0.12, 1.8), Vector3(0, 3.1, 2.1), awn, root)
	awning.rotation.x = -0.28

	var board := _mat(Color(0.12, 0.10, 0.09), 0.6)
	_box(Vector3(4.6, 0.95, 0.22), Vector3(0, 3.95, 1.5), board, root)

	var sign := Label3D.new()
	sign.text = name_text
	sign.font = _font
	sign.font_size = 128
	sign.pixel_size = 0.0072
	sign.modulate = Color(1.0, 0.86, 0.42)
	sign.outline_size = 0
	sign.shaded = false
	sign.double_sided = false
	sign.position = Vector3(0, 3.95, 1.63)
	root.add_child(sign)

	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.86, 0.62)
	glow.light_energy = 1.4
	glow.omni_range = 9.0
	glow.position = Vector3(0, 2.6, 2.0)
	root.add_child(glow)

	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(5.6, 3.4, 3.2)
	col.shape = shape
	body.add_child(col)
	body.position = Vector3(0, 1.7, -0.4)
	root.add_child(body)
