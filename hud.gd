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
	_objective.offset_top = 24
	_objective.text = "استلم أول طلب"
	add_child(_objective)

	_distance = _label(40, INK, HORIZONTAL_ALIGNMENT_CENTER)
	_distance.anchor_left = 0.5
	_distance.anchor_right = 0.5
	_distance.offset_left = -320
	_distance.offset_right = 320
	_distance.offset_top = 62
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
	_timer_bar.offset_top = 106
	_timer_bar.offset_bottom = 112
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
	tag.text = "v0.3 anim"
	add_child(tag)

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
