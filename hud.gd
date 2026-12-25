class_name HUD
extends CanvasLayer
## Minimal Arabic HUD: money, objective, distance, speed, prompts.

var _font: Font
var _money: Label
var _objective: Label
var _distance: Label
var _prompt: Label
var _speed: Label
var _gear: Label
var _flash: Label
var _hint: Label
var _timer_bar: ColorRect
var _minimap: Minimap
var _district: Label
var _deliveries: Label
var _kind: Label
var _chain: Label
var _cargo_bg: ColorRect
var _cargo_fill: ColorRect
var _cargo_label: Label
var _offers: Label
var _zones: Array = []
var _flash_tween: Tween

const INK := Color(0.96, 0.95, 0.92)
const GOLD := Color(1.0, 0.80, 0.36)
const DIM := Color(0.78, 0.80, 0.84)

func _ready() -> void:
	layer = 10
	_font = _load_font()
	_money = _label(28, INK, HORIZONTAL_ALIGNMENT_LEFT)
	_money.position = Vector2(34, 24)
	_money.text = "ج.م 0"
	add_child(_money)

	_objective = _label(26, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_objective.anchor_left = 0.5
	_objective.anchor_right = 0.5
	_objective.offset_left = -320
	_objective.offset_right = 320
	_objective.offset_top = 16
	_objective.offset_bottom = 50
	_objective.text = "استلم أول طلب"
	add_child(_objective)

	_distance = _label(40, INK, HORIZONTAL_ALIGNMENT_CENTER)
	_distance.anchor_left = 0.5
	_distance.anchor_right = 0.5
	_distance.offset_left = -320
	_distance.offset_right = 320
	_distance.offset_top = 54
	_distance.offset_bottom = 96
	add_child(_distance)

	_prompt = _label(26, INK, HORIZONTAL_ALIGNMENT_CENTER)
	_prompt.anchor_left = 0.5
	_prompt.anchor_right = 0.5
	_prompt.anchor_top = 1.0
	_prompt.anchor_bottom = 1.0
	_prompt.offset_left = -320
	_prompt.offset_right = 320
	_prompt.offset_top = -150
	_prompt.offset_bottom = -110
	add_child(_prompt)

	_speed = _label(44, INK, HORIZONTAL_ALIGNMENT_RIGHT)
	_speed.anchor_left = 1.0
	_speed.anchor_right = 1.0
	_speed.anchor_top = 1.0
	_speed.anchor_bottom = 1.0
	_speed.offset_left = -260
	_speed.offset_right = -36
	_speed.offset_top = -128
	_speed.offset_bottom = -78
	add_child(_speed)

	_gear = _label(18, DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	_gear.anchor_left = 1.0
	_gear.anchor_right = 1.0
	_gear.anchor_top = 1.0
	_gear.anchor_bottom = 1.0
	_gear.offset_left = -260
	_gear.offset_right = -36
	_gear.offset_top = -76
	_gear.offset_bottom = -50
	_gear.text = "كم/س"
	add_child(_gear)

	_timer_bar = ColorRect.new()
	_timer_bar.color = GOLD
	_timer_bar.anchor_left = 0.5
	_timer_bar.anchor_right = 0.5
	_timer_bar.offset_left = -150
	_timer_bar.offset_right = 150
	_timer_bar.offset_top = 124
	_timer_bar.offset_bottom = 131
	add_child(_timer_bar)

	_flash = _label(54, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_flash.anchor_left = 0.5
	_flash.anchor_right = 0.5
	_flash.anchor_top = 0.5
	_flash.anchor_bottom = 0.5
	_flash.offset_left = -420
	_flash.offset_right = 420
	_flash.offset_top = -140
	_flash.offset_bottom = -60
	_flash.modulate.a = 0.0
	add_child(_flash)

	_minimap = Minimap.new()
	_minimap.anchor_left = 0.0
	_minimap.anchor_right = 0.0
	_minimap.anchor_top = 1.0
	_minimap.anchor_bottom = 1.0
	_minimap.offset_left = 34
	_minimap.offset_top = -236
	_minimap.offset_right = 34 + 196
	_minimap.offset_bottom = -40
	add_child(_minimap)

	_district = _label(18, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_district.anchor_left = 0.0
	_district.anchor_right = 0.0
	_district.anchor_top = 1.0
	_district.anchor_bottom = 1.0
	_district.offset_left = 34
	_district.offset_right = 230
	_district.offset_top = -276
	_district.offset_bottom = -252
	_district.text = ""
	add_child(_district)

	_hint = _label(19, DIM, HORIZONTAL_ALIGNMENT_LEFT)
	_hint.anchor_top = 1.0
	_hint.anchor_bottom = 1.0
	_hint.offset_left = 34
	_hint.offset_top = -330
	_hint.offset_bottom = -280
	_hint.offset_right = 600
	_hint.text = "WASD حركة   Shift جري   Space نطة\nE اركب/انزل   R عدّل العربية   H كلاكس   Esc الماوس"
	add_child(_hint)
	var tw := create_tween()
	tw.tween_interval(9.0)
	tw.tween_property(_hint, "modulate:a", 0.0, 2.0)

	# build marker so a player can tell which exe is running
	var tag := _label(16, DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	tag.anchor_left = 1.0
	tag.anchor_right = 1.0
	tag.anchor_top = 1.0
	tag.anchor_bottom = 1.0
	tag.offset_left = -300
	tag.offset_right = -24
	tag.offset_top = -40
	tag.offset_bottom = -12
	tag.text = "v0.4 missions"
	add_child(tag)

	_deliveries = _label(20, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	_deliveries.position = Vector2(34, 58)
	_deliveries.text = "طلبات: 0"
	add_child(_deliveries)

	_kind = _label(18, DIM, HORIZONTAL_ALIGNMENT_CENTER)
	_kind.anchor_left = 0.5
	_kind.anchor_right = 0.5
	_kind.offset_left = -300
	_kind.offset_right = 300
	_kind.offset_top = 100
	_kind.offset_bottom = 122
	add_child(_kind)

	_cargo_bg = ColorRect.new()
	_cargo_bg.color = Color(0.10, 0.11, 0.14, 0.85)
	_cargo_bg.anchor_left = 0.5
	_cargo_bg.anchor_right = 0.5
	_cargo_bg.offset_left = -150
	_cargo_bg.offset_right = 150
	_cargo_bg.offset_top = 140
	_cargo_bg.offset_bottom = 148
	_cargo_bg.visible = false
	add_child(_cargo_bg)

	_cargo_fill = ColorRect.new()
	_cargo_fill.color = Color(0.35, 0.85, 0.45)
	_cargo_fill.anchor_left = 0.5
	_cargo_fill.anchor_right = 0.5
	_cargo_fill.offset_left = -150
	_cargo_fill.offset_right = 150
	_cargo_fill.offset_top = 140
	_cargo_fill.offset_bottom = 148
	_cargo_fill.visible = false
	add_child(_cargo_fill)

	_cargo_label = _label(17, DIM, HORIZONTAL_ALIGNMENT_CENTER)
	_cargo_label.anchor_left = 0.5
	_cargo_label.anchor_right = 0.5
	_cargo_label.offset_left = -300
	_cargo_label.offset_right = 300
	_cargo_label.offset_top = 150
	_cargo_label.offset_bottom = 174
	_cargo_label.visible = false
	add_child(_cargo_label)

	_chain = _label(22, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_chain.anchor_left = 0.5
	_chain.anchor_right = 0.5
	_chain.offset_left = -300
	_chain.offset_right = 300
	_chain.offset_top = 178
	_chain.offset_bottom = 206
	_chain.visible = false
	add_child(_chain)

	_offers = _label(24, INK, HORIZONTAL_ALIGNMENT_CENTER)
	_offers.anchor_left = 0.5
	_offers.anchor_right = 0.5
	_offers.anchor_top = 1.0
	_offers.anchor_bottom = 1.0
	_offers.offset_left = -520
	_offers.offset_right = 520
	_offers.offset_top = -210
	_offers.offset_bottom = -170
	add_child(_offers)

func set_deliveries(n: int) -> void:
	_deliveries.text = "طلبات: %d" % n

func set_mission_kind(text: String) -> void:
	_kind.text = text

func set_cargo(frac: float, show: bool) -> void:
	_cargo_bg.visible = show
	_cargo_fill.visible = show
	_cargo_label.visible = show
	if not show:
		return
	var f := clampf(frac, 0.0, 1.0)
	_cargo_fill.offset_right = _cargo_fill.offset_left + 300.0 * f
	if f > 0.5:
		_cargo_fill.color = Color(0.35, 0.85, 0.45)
	elif f > 0.25:
		_cargo_fill.color = Color(1.0, 0.75, 0.2)
	else:
		_cargo_fill.color = Color(0.9, 0.25, 0.2)
	_cargo_label.text = "سلامة الشحنة %d%%" % int(round(f * 100.0))

func set_chain(done: int, total: int, show: bool) -> void:
	_chain.visible = show
	if show:
		_chain.text = "محطة %d من %d" % [done + 1, total]

func set_offers_hint(show: bool) -> void:
	_offers.text = "1 توصيل بوقت    2 توصيل هش    3 متسلسل    4 مشوار طويل" if show else ""

func attach(c: Car, p: Player, zones: Array = []) -> void:
	_zones = zones
	_minimap.setup(c, p, null, zones)

func update_district(pos: Vector3) -> void:
	if _zones.is_empty():
		return
	var best := ""
	var best_d := 1e9
	for z in _zones:
		var d: float = pos.distance_to(z["pos"])
		if d < float(z["r"]) and d < best_d:
			best_d = d
			best = z["name"]
	_district.text = best

func attach_mission(m: Mission) -> void:
	_minimap.mission = m

func _load_font() -> Font:
	var f := FontFile.new()
	var err := f.load_dynamic_font("res://Cairo-Regular.ttf")
	if err != OK:
		push_warning("Arabic font missing, falling back to default")
		return ThemeDB.fallback_font
	f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
	f.multichannel_signed_distance_field = false
	return f

func _label(size: int, color: Color, align: int) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.06, 0.9))
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = align
	l.text_direction = Control.TEXT_DIRECTION_RTL
	return l

func set_money(v: int) -> void:
	_money.text = "ج.م %d" % v

func set_objective(text: String) -> void:
	_objective.text = text

func set_distance(meters: float, show: bool) -> void:
	_distance.visible = show
	_distance.text = "%d م" % int(round(meters))

func set_timer(ratio: float) -> void:
	_timer_bar.visible = ratio >= 0.0
	_timer_bar.color = GOLD if ratio > 0.35 else Color(1.0, 0.42, 0.32)
	_timer_bar.size.x = 300.0 * clampf(ratio, 0.0, 1.0)
	_timer_bar.offset_right = _timer_bar.offset_left + 300.0 * clampf(ratio, 0.0, 1.0)

func set_prompt(text: String) -> void:
	_prompt.text = text

func set_speed(kph: float, visible: bool) -> void:
	_speed.visible = visible
	_gear.visible = visible
	if visible:
		_speed.text = "%d" % int(round(kph))

func flash(text: String, seconds := 1.6) -> void:
	_flash.text = text
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash.modulate.a = 1.0
	_flash.scale = Vector2(1.0, 1.0)
	_flash_tween = create_tween()
	_flash_tween.tween_interval(seconds)
	_flash_tween.tween_property(_flash, "modulate:a", 0.0, 0.6)
