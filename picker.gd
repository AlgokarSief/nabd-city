class_name Picker
extends CanvasLayer
## Start screen: pick one of four characters before the city starts.

signal chosen(index: int)

const PRESETS := [
	{"name": "سيف", "tee": Color(0.94, 0.94, 0.93), "trouser": Color(0.075, 0.075, 0.085), "hair": Color(0.10, 0.07, 0.055)},
	{"name": "أحمد", "tee": Color(0.33, 0.42, 0.26), "trouser": Color(0.18, 0.20, 0.26), "hair": Color(0.16, 0.10, 0.07)},
	{"name": "مريم", "tee": Color(0.20, 0.46, 0.48), "trouser": Color(0.10, 0.10, 0.12), "hair": Color(0.08, 0.06, 0.05)},
	{"name": "كريم", "tee": Color(0.86, 0.66, 0.22), "trouser": Color(0.42, 0.42, 0.44), "hair": Color(0.12, 0.09, 0.07)},
]

var _font: Font
var _index := 0
var _cards: Array = []

func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_font = _load_font()

	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.05, 0.07, 0.82)
	dim.anchor_right = 1.0
	dim.anchor_bottom = 1.0
	add_child(dim)

	var title := _label(56, Color(1.0, 0.86, 0.45), HORIZONTAL_ALIGNMENT_CENTER)
	title.anchor_left = 0.5
	title.anchor_right = 0.5
	title.offset_left = -500
	title.offset_right = 500
	title.offset_top = 110
	title.offset_bottom = 190
	title.text = "نبض المدينة"
	add_child(title)

	var sub := _label(26, Color(0.86, 0.88, 0.92), HORIZONTAL_ALIGNMENT_CENTER)
	sub.anchor_left = 0.5
	sub.anchor_right = 0.5
	sub.offset_left = -500
	sub.offset_right = 500
	sub.offset_top = 196
	sub.offset_bottom = 236
	sub.text = "اختار شخصيتك  ·  ١ ٢ ٣ ٤  أو الأسهم و Enter"
	add_child(sub)

	var card_w := 220.0
	var gap := 28.0
	var total := card_w * 4 + gap * 3
	for i in range(4):
		var p: Dictionary = PRESETS[i]
		var panel := Panel.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.10, 0.12, 0.16, 0.96)
		sb.border_color = Color(0.28, 0.30, 0.36)
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(10)
		panel.add_theme_stylebox_override("panel", sb)
		panel.anchor_left = 0.5
		panel.anchor_right = 0.5
		panel.anchor_top = 0.5
		panel.anchor_bottom = 0.5
		panel.offset_left = -total * 0.5 + i * (card_w + gap)
		panel.offset_right = panel.offset_left + card_w
		panel.offset_top = -120
		panel.offset_bottom = 120
		add_child(panel)

		var swatch := ColorRect.new()
		swatch.color = p["tee"]
		swatch.offset_left = 26
		swatch.offset_right = card_w - 26
		swatch.offset_top = 26
		swatch.offset_bottom = 150
		panel.add_child(swatch)

		var stripe := ColorRect.new()
		stripe.color = p["trouser"]
		stripe.offset_left = 26
		stripe.offset_right = card_w - 26
		stripe.offset_top = 150
		stripe.offset_bottom = 176
		panel.add_child(stripe)

		var name_lbl := _label(28, Color(0.96, 0.95, 0.92), HORIZONTAL_ALIGNMENT_CENTER)
		name_lbl.offset_left = 0
		name_lbl.offset_right = card_w
		name_lbl.offset_top = 184
		name_lbl.offset_bottom = 220
		name_lbl.text = p["name"]
		panel.add_child(name_lbl)

		var num := _label(20, Color(1.0, 0.86, 0.45), HORIZONTAL_ALIGNMENT_CENTER)
		num.offset_left = 0
		num.offset_right = card_w
		num.offset_top = 8
		num.offset_bottom = 34
		num.text = "%d" % (i + 1)
		panel.add_child(num)

		_cards.append(panel)
	_highlight(0)

func _highlight(i: int) -> void:
	_index = i
	for k in range(_cards.size()):
		var panel: Panel = _cards[k]
		var sb: StyleBoxFlat = panel.get_theme_stylebox("panel")
		sb.border_color = Color(1.0, 0.82, 0.38) if k == i else Color(0.28, 0.30, 0.36)
		sb.set_border_width_all(6 if k == i else 3)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).physical_keycode
		if kc == KEY_1 or kc == KEY_2 or kc == KEY_3 or kc == KEY_4:
			_pick(kc - KEY_1)
		elif kc == KEY_LEFT:
			_highlight((_index + 3) % 4)
		elif kc == KEY_RIGHT:
			_highlight((_index + 1) % 4)
		elif kc == KEY_ENTER or kc == KEY_KP_ENTER or kc == KEY_E:
			_pick(_index)

func _pick(i: int) -> void:
	_highlight(i)
	chosen.emit(i)
	queue_free()

func _load_font() -> Font:
	var f := FontFile.new()
	if f.load_dynamic_font("res://Cairo-Regular.ttf") != OK:
		return ThemeDB.fallback_font
	return f

func _label(size: int, color: Color, align: int) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.05, 0.9))
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = align
	l.text_direction = Control.TEXT_DIRECTION_RTL
	return l
