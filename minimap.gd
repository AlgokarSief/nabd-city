class_name Minimap
extends Control
## Fixed city map drawn in the HUD: roads, blocks, the delivery beacon and your arrow.

const SIZE := 196.0
const WORLD := 210.0

var car: Car
var player: Player
var mission: Mission

func setup(c: Car, p: Player, m: Mission) -> void:
	car = c
	player = p
	mission = m
	custom_minimum_size = Vector2(SIZE, SIZE)
	size = Vector2(SIZE, SIZE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var s := SIZE / WORLD
	var c := Vector2(SIZE * 0.5, SIZE * 0.5)
	draw_rect(Rect2(0, 0, SIZE, SIZE), Color(0.04, 0.05, 0.07, 0.74))
	draw_rect(Rect2(0, 0, SIZE, SIZE), Color(1, 1, 1, 0.22), false, 1.5)

	# block footprints
	for i in 4:
		for j in 4:
			var bx := -96.0 + i * 48.0 + 24.0
			var bz := -96.0 + j * 48.0 + 24.0
			var rect := Rect2(c + Vector2(bx - 17.0, bz - 17.0) * s, Vector2(34.0, 34.0) * s)
			draw_rect(rect, Color(0.16, 0.17, 0.19, 0.95))

	# roads
	for i in 5:
		var p := -96.0 + i * 48.0
		draw_line(c + Vector2(p, -105.0) * s, c + Vector2(p, 105.0) * s, Color(0.42, 0.44, 0.47, 0.9), maxf(1.0, 14.0 * s))
		draw_line(c + Vector2(-105.0, p) * s, c + Vector2(105.0, p) * s, Color(0.42, 0.44, 0.47, 0.9), maxf(1.0, 14.0 * s))

	if mission != null and mission.active:
		var tp := c + Vector2(mission.target.x, mission.target.z) * s
		draw_circle(tp, 3.5, Color(1.0, 0.80, 0.32))
		draw_arc(tp, 8.0, 0.0, TAU, 24, Color(1.0, 0.80, 0.32, 0.55), 1.5)

	var pos := car.global_position if (player != null and player.in_car) else (player.global_position if player else car.global_position)
	var heading := car.global_transform.basis.z if (player != null and player.in_car) else Vector3.FORWARD.rotated(Vector3.UP, player._face_yaw if player else 0.0)
	var f := Vector2(heading.x, heading.z)
	if f.length() < 0.01:
		f = Vector2(0, 1)
	f = f.normalized()
	var right := Vector2(-f.y, f.x)
	var pp := c + Vector2(pos.x, pos.z) * s
	var tip := pp + f * 7.0
	var a := pp - f * 4.0 + right * 4.5
	var b := pp - f * 4.0 - right * 4.5
	draw_colored_polygon(PackedVector2Array([tip, a, b]), Color(0.55, 0.85, 1.0))
	draw_circle(pp, 1.6, Color(0.05, 0.08, 0.12))

	# north marker
	draw_string(ThemeDB.fallback_font, Vector2(SIZE - 18, 18), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.85, 0.87, 0.9, 0.8))
