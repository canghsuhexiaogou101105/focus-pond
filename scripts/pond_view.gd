class_name PondView
extends Control

const SKY_TOP := Color("#b9dded")
const SKY_LOW := Color("#e7dfb7")
const HILL_FAR := Color("#88b69b")
const HILL_NEAR := Color("#5d8d72")
const BANK_DARK := Color("#5c553e")
const BANK := Color("#a98755")
const BANK_LIGHT := Color("#c9a96a")
const WATER_DEEP := Color("#2f6f79")
const WATER := Color("#4b9b9a")
const WATER_LIGHT := Color("#83c4b7")
const WATER_GLINT := Color("#d5ead1")
const INK := Color("#21383b")
const WOOD_DARK := Color("#654737")
const WOOD := Color("#a8734f")
const WOOD_LIGHT := Color("#d39b64")
const SKIN := Color("#e9b48b")
const HAIR := Color("#24363d")
const SHIRT := Color("#d86250")
const HAT := Color("#e8bd66")
const FISH_DARK := Color("#346b70")

var focus_active := false
var remaining_seconds := 60.0
var focus_seconds := 60
var fish_count := 0
var catch_playing := false
var catch_color := Color("#e7a451")

var _time := 0.0
var _catch_time := 0.0
var _last_size := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	clip_contents = true
	set_process(true)
	resized.connect(queue_redraw)


func _process(delta: float) -> void:
	_time += delta
	if catch_playing:
		_catch_time += delta
	queue_redraw()


func set_focus_state(active: bool, seconds_left: float, duration_seconds: int) -> void:
	focus_active = active
	remaining_seconds = maxf(seconds_left, 0.0)
	focus_seconds = duration_seconds
	queue_redraw()


func set_fish_count(value: int) -> void:
	fish_count = maxi(value, 0)
	queue_redraw()


func play_catch(color: Color) -> void:
	catch_playing = true
	_catch_time = 0.0
	catch_color = color
	queue_redraw()


func finish_catch() -> void:
	catch_playing = false
	_catch_time = 0.0
	queue_redraw()


func _draw() -> void:
	var view := Rect2(Vector2.ZERO, size)
	if view.size.x < 10.0 or view.size.y < 10.0:
		return

	_last_size = size
	draw_rect(view, SKY_TOP)
	_draw_sky()
	_draw_clouds()
	_draw_hills()
	_draw_water()
	_draw_pond_fish()
	_draw_bank()
	_draw_dock_and_angler()
	_draw_water_foreground()
	if catch_playing:
		_draw_catch_fish()
	_draw_frame()


func _draw_sky() -> void:
	var w := size.x
	var h := size.y
	var bands := 8
	for index in range(bands):
		var mix := float(index) / float(bands - 1)
		var color := SKY_TOP.lerp(SKY_LOW, mix)
		var y := floorf(h * 0.48 * float(index) / float(bands))
		var next_y := floorf(h * 0.48 * float(index + 1) / float(bands))
		draw_rect(Rect2(0, y, w, next_y - y + 1.0), color)

	var sun_center := Vector2(w * 0.82, h * 0.16)
	for row in range(7):
		var row_width := (1.0 - absf((row - 3.0) / 4.5)) * 44.0
		draw_rect(Rect2(sun_center.x - row_width * 0.5, sun_center.y - 20.0 + row * 6.0, row_width, 7.0), Color("#f0cf7a"))
	for row in range(4):
		var row_width := 28.0 - absf(row - 1.5) * 6.0
		draw_rect(Rect2(sun_center.x - row_width * 0.5, sun_center.y - 12.0 + row * 6.0, row_width, 6.0), Color("#f5e3a2"))


func _draw_clouds() -> void:
	var w := size.x
	var h := size.y
	var drift := fmod(_time * 4.0, w + 180.0)
	_cloud(Vector2(drift - 120.0, h * 0.13), 0.8)
	_cloud(Vector2(w * 0.43 - drift * 0.18, h * 0.22), 0.62)


func _cloud(origin: Vector2, scale_factor: float) -> void:
	var color := Color("#f4edd7")
	var shade := Color("#d8ddc6")
	draw_rect(Rect2(origin + Vector2(0, 10) * scale_factor, Vector2(78, 13) * scale_factor), shade)
	draw_rect(Rect2(origin + Vector2(8, 2) * scale_factor, Vector2(58, 17) * scale_factor), color)
	draw_rect(Rect2(origin + Vector2(24, -7) * scale_factor, Vector2(28, 16) * scale_factor), color)
	draw_rect(Rect2(origin + Vector2(57, 7) * scale_factor, Vector2(24, 10) * scale_factor), color)
	draw_rect(Rect2(origin + Vector2(14, 16) * scale_factor, Vector2(55, 4) * scale_factor), Color("#e8e4cf"))


func _draw_hills() -> void:
	var w := size.x
	var h := size.y
	var horizon := h * 0.46
	var far_points := PackedVector2Array([
		Vector2(0, horizon),
		Vector2(0, horizon - 52),
		Vector2(w * 0.10, horizon - 80),
		Vector2(w * 0.21, horizon - 45),
		Vector2(w * 0.35, horizon - 67),
		Vector2(w * 0.50, horizon - 37),
		Vector2(w * 0.63, horizon - 60),
		Vector2(w * 0.80, horizon - 32),
		Vector2(w, horizon - 50),
		Vector2(w, horizon),
	])
	draw_colored_polygon(far_points, HILL_FAR)

	var near_points := PackedVector2Array([
		Vector2(0, horizon + 2),
		Vector2(0, horizon - 17),
		Vector2(w * 0.14, horizon - 38),
		Vector2(w * 0.29, horizon - 12),
		Vector2(w * 0.45, horizon - 30),
		Vector2(w * 0.61, horizon - 8),
		Vector2(w * 0.78, horizon - 28),
		Vector2(w, horizon - 14),
		Vector2(w, horizon + 2),
	])
	draw_colored_polygon(near_points, HILL_NEAR)

	for x in range(18, int(w), 41):
		var y := horizon - 5.0 - fmod(float(x * 7), 18.0)
		draw_rect(Rect2(x, y, 3, 10), Color("#426e5f"))
		draw_rect(Rect2(x + 3, y + 2, 3, 8), Color("#426e5f"))


func _draw_water() -> void:
	var w := size.x
	var h := size.y
	var top := floorf(h * 0.45)
	draw_rect(Rect2(0, top, w, h - top), WATER)
	for band in range(8):
		var y := top + floorf(float(band) / 8.0 * (h - top))
		var color := WATER.lerp(WATER_DEEP, float(band) / 10.0)
		draw_rect(Rect2(0, y, w, h / 8.0 + 2.0), color)

	for row in range(9):
		var y := top + 12.0 + row * 30.0
		var offset := fmod(_time * (7.0 + row), 54.0)
		for x in range(-60, int(w) + 60, 54):
			var segment := 12.0 + fmod(float(x + row * 13), 18.0)
			draw_rect(Rect2(float(x) + offset, y + sin(_time * 1.3 + row + x * 0.02) * 3.0, segment, 2.0), Color(0.52, 0.75, 0.70, 0.40))

	for index in range(12):
		var x := fmod(float(index * 83 + 31), w)
		var y := top + 30.0 + fmod(float(index * 47), maxf(h - top - 50.0, 1.0))
		var alpha := 0.18 + 0.12 * sin(_time + index)
		draw_rect(Rect2(x, y, 10.0 + float(index % 3) * 4.0, 2.0), Color(WATER_GLINT, alpha))


func _draw_pond_fish() -> void:
	var w := size.x
	var h := size.y
	var base_y := h * 0.55
	for index in range(3):
		var direction := 1.0 if index != 1 else -1.0
		var travel := fmod(_time * (10.0 + index * 3.0) * direction + index * 110.0, w + 120.0)
		var x := travel - 60.0 if direction > 0 else w + 60.0 - travel
		var y := base_y + index * 34.0 + sin(_time * 0.9 + index) * 5.0
		if direction < 0:
			_draw_small_fish(Vector2(x, y), direction, Color(0.15, 0.37, 0.41, 0.38))
		else:
			_draw_small_fish(Vector2(x, y), direction, Color(0.15, 0.37, 0.41, 0.30))


func _draw_small_fish(origin: Vector2, direction: float, color: Color) -> void:
	draw_rect(Rect2(origin.x - 8, origin.y - 3, 15, 6), color)
	draw_rect(Rect2(origin.x + 5, origin.y - 5, 4, 10), color)
	var tail_x := origin.x - 8.0
	draw_colored_polygon(PackedVector2Array([
		Vector2(tail_x, origin.y),
		Vector2(tail_x - 8 * direction, origin.y - 6),
		Vector2(tail_x - 8 * direction, origin.y + 6),
	]), color)
	draw_rect(Rect2(origin.x + 4, origin.y - 2, 2, 2), Color(0.92, 0.91, 0.78, color.a + 0.15))


func _draw_bank() -> void:
	var w := size.x
	var h := size.y
	var bank_points := PackedVector2Array([
		Vector2(0, h * 0.42),
		Vector2(w * 0.12, h * 0.43),
		Vector2(w * 0.22, h * 0.48),
		Vector2(w * 0.17, h * 0.57),
		Vector2(w * 0.07, h * 0.60),
		Vector2(0, h * 0.57),
	])
	draw_colored_polygon(bank_points, BANK)
	var bank_light := PackedVector2Array([
		Vector2(0, h * 0.42),
		Vector2(w * 0.11, h * 0.43),
		Vector2(w * 0.19, h * 0.46),
		Vector2(w * 0.09, h * 0.45),
		Vector2(0, h * 0.46),
	])
	draw_colored_polygon(bank_light, BANK_LIGHT)
	draw_rect(Rect2(0, h * 0.57, w * 0.08, h * 0.43), BANK_DARK)
	draw_rect(Rect2(w * 0.08, h * 0.60, w * 0.10, h * 0.40), BANK)
	draw_rect(Rect2(w * 0.17, h * 0.64, w * 0.13, h * 0.36), BANK_DARK)

	for index in range(7):
		var grass_x := w * (0.02 + index * 0.026)
		var grass_y := h * (0.41 + fmod(float(index * 3), 4.0) * 0.008)
		draw_rect(Rect2(grass_x, grass_y - 10, 2, 11), HILL_NEAR)
		draw_rect(Rect2(grass_x + 2, grass_y - 7, 2, 8), HILL_FAR)


func _draw_dock_and_angler() -> void:
	var w := size.x
	var h := size.y
	var dock_y := h * 0.66
	var dock_left := w * 0.38
	var dock_right := w * 0.66

	draw_rect(Rect2(dock_left - 8, dock_y + 12, 9, h * 0.16), WOOD_DARK)
	draw_rect(Rect2(dock_right - 8, dock_y + 14, 9, h * 0.14), WOOD_DARK)
	draw_rect(Rect2(dock_left, dock_y, dock_right - dock_left, 15), WOOD)
	draw_rect(Rect2(dock_left, dock_y, dock_right - dock_left, 4), WOOD_LIGHT)
	draw_rect(Rect2(dock_left + 4, dock_y + 19, dock_right - dock_left - 8, 8), WOOD_DARK)
	for x in range(int(dock_left + 8), int(dock_right), 28):
		draw_rect(Rect2(x, dock_y + 4, 2, 11), Color("#865b40"))

	var seat := Vector2(w * 0.47, dock_y - 2)
	_draw_angler(seat)
	_draw_fishing_line(seat)


func _draw_angler(seat: Vector2) -> void:
	var s := clampf(min(size.x / 640.0, size.y / 560.0), 0.82, 1.25)
	var body := Rect2(seat.x - 11 * s, seat.y - 37 * s, 24 * s, 35 * s)
	var head := Rect2(seat.x - 7 * s, seat.y - 55 * s, 18 * s, 18 * s)

	draw_rect(Rect2(seat.x - 14 * s, seat.y - 2 * s, 37 * s, 5 * s), INK)
	draw_rect(Rect2(seat.x - 9 * s, seat.y - 15 * s, 9 * s, 17 * s), Color("#3f5960"))
	draw_rect(Rect2(seat.x + 9 * s, seat.y - 14 * s, 8 * s, 16 * s), Color("#3f5960"))
	draw_rect(body, SHIRT)
	draw_rect(Rect2(body.position + Vector2(4 * s, 3 * s), Vector2(6 * s, body.size.y - 6 * s)), Color("#b94d43"))
	draw_rect(Rect2(seat.x + 16 * s, seat.y - 25 * s, 16 * s, 6 * s), SHIRT)
	draw_rect(Rect2(seat.x + 29 * s, seat.y - 23 * s, 7 * s, 6 * s), SKIN)
	draw_rect(head, SKIN)
	draw_rect(Rect2(head.position + Vector2(-1, 1) * s, Vector2(head.size.x + 2 * s, 6 * s)), HAIR)
	draw_rect(Rect2(head.position + Vector2(1, 0) * s, Vector2(5 * s, 12 * s)), HAIR)
	draw_rect(Rect2(head.position + Vector2(11 * s, 8 * s), Vector2(3 * s, 3 * s)), INK)
	draw_rect(Rect2(head.position + Vector2(6 * s, 13 * s), Vector2(5 * s, 1.5 * s)), Color("#b06f5b"))
	draw_rect(Rect2(seat.x - 15 * s, seat.y - 63 * s, 38 * s, 5 * s), HAT)
	draw_rect(Rect2(seat.x - 7 * s, seat.y - 69 * s, 24 * s, 7 * s), HAT)
	draw_rect(Rect2(seat.x - 5 * s, seat.y - 64 * s, 4 * s, 2 * s), Color("#c39145"))

	var foot_x := seat.x + 25 * s
	draw_rect(Rect2(foot_x, seat.y + 1 * s, 14 * s, 4 * s), Color("#6d4b3c"))


func _draw_fishing_line(seat: Vector2) -> void:
	var s := clampf(min(size.x / 640.0, size.y / 560.0), 0.82, 1.25)
	var rod_hand := Vector2(seat.x + 30 * s, seat.y - 27 * s)
	var rod_tip := Vector2(seat.x + 107 * s, seat.y - 73 * s)
	draw_line(rod_hand, rod_tip, Color("#4b382f"), maxf(2.0, 2.2 * s), false)
	draw_line(rod_hand + Vector2(4, 2), rod_tip + Vector2(-2, 2), Color("#9a724c"), 1.0, false)

	var bobber_x := size.x * 0.80
	var bobber_y := size.y * 0.56
	if focus_active:
		bobber_y += sin(_time * 2.2) * 2.0
	else:
		bobber_y += sin(_time * 1.4) * 1.0
	if catch_playing and _catch_time < 1.7:
		bobber_y += sin(clampf(_catch_time * 10.0, 0.0, PI)) * 11.0
	var bobber := Vector2(bobber_x, bobber_y)
	var line_mid := Vector2((rod_tip.x + bobber.x) * 0.5, rod_tip.y + 13.0)
	draw_polyline(PackedVector2Array([rod_tip, line_mid, bobber]), Color(0.85, 0.91, 0.83, 0.86), 1.35, false)
	draw_rect(Rect2(bobber - Vector2(3, 7), Vector2(6, 7)), Color("#efe9d7"))
	draw_rect(Rect2(bobber + Vector2(-3, 0), Vector2(6, 7)), Color("#d9584c"))
	draw_rect(Rect2(bobber - Vector2(1, 9), Vector2(2, 3)), INK)
	draw_rect(Rect2(bobber.x - 13, bobber.y + 9, 26, 2), Color(0.86, 0.95, 0.84, 0.36))
	draw_rect(Rect2(bobber.x - 7, bobber.y + 14, 14, 2), Color(0.86, 0.95, 0.84, 0.26))


func _draw_water_foreground() -> void:
	var w := size.x
	var h := size.y
	for row in range(4):
		var y := h * (0.75 + row * 0.065)
		var offset := fmod(_time * (8.0 + row), 80.0)
		for x in range(-80, int(w), 80):
			draw_rect(Rect2(x + offset, y + sin(_time + row) * 3, 36, 2), Color(0.68, 0.82, 0.76, 0.24))

	var pad_y := h * 0.78
	_draw_lily_pad(Vector2(w * 0.23, pad_y), 22.0, false)
	_draw_lily_pad(Vector2(w * 0.83, pad_y + 13.0), 17.0, true)


func _draw_lily_pad(center: Vector2, radius: float, flower: bool) -> void:
	draw_rect(Rect2(center.x - radius, center.y - radius * 0.35, radius * 2.0, radius * 0.7), Color("#5e9b68"))
	draw_rect(Rect2(center.x - radius * 0.65, center.y - radius * 0.55, radius * 1.3, radius * 1.1), Color("#78b47c"))
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(1, -3),
		center + Vector2(radius * 0.75, -radius * 0.26),
		center + Vector2(radius * 0.55, radius * 0.22),
	]), WATER)
	if flower:
		draw_rect(Rect2(center.x - 2, center.y - 15, 4, 9), Color("#edf0d5"))
		draw_rect(Rect2(center.x - 6, center.y - 20, 6, 6), Color("#f1d398"))
		draw_rect(Rect2(center.x + 2, center.y - 18, 6, 5), Color("#f4ead5"))


func _draw_catch_fish() -> void:
	var t := clampf(_catch_time / 2.1, 0.0, 1.0)
	var w := size.x
	var h := size.y
	var start := Vector2(w * 0.80, h * 0.56)
	var end := Vector2(w * 0.57, h * 0.49)
	var center := start.lerp(end, t)
	center.y -= sin(t * PI) * h * 0.22
	center.y += sin(_time * 12.0) * 2.0
	var angle := lerpf(0.2, -0.65, t)
	var fish := Transform2D(angle, center)
	var body_color := catch_color
	var dark := body_color.darkened(0.25)
	draw_set_transform_matrix(fish)
	draw_rect(Rect2(-17, -7, 31, 14), body_color)
	draw_rect(Rect2(-12, -11, 21, 22), body_color)
	draw_rect(Rect2(-8, -13, 14, 26), body_color)
	draw_rect(Rect2(8, -7, 9, 5), body_color.lightened(0.12))
	draw_rect(Rect2(-5, -2, 3, 3), INK)
	draw_rect(Rect2(-2, 3, 10, 2), dark)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-16, 0),
		Vector2(-30, -12),
		Vector2(-27, 2),
		Vector2(-30, 13),
	]), body_color)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-5, -10),
		Vector2(2, -22),
		Vector2(9, -9),
	]), dark)
	draw_rect(Rect2(15, -4, 3, 8), body_color.lightened(0.25))
	draw_set_transform_matrix(Transform2D.IDENTITY)

	if t > 0.15 and t < 0.82:
		for index in range(4):
			var drop_center := Vector2(center.x - 24 + index * 16, center.y + 22 + sin(_time * 6 + index) * 7)
			draw_rect(Rect2(drop_center, Vector2(3, 5)), Color(0.80, 0.94, 0.89, 0.65))


func _draw_frame() -> void:
	draw_rect(Rect2(1.5, 1.5, size.x - 3, size.y - 3), INK, false, 3.0)
	draw_rect(Rect2(5, 5, size.x - 10, 4), Color(0.92, 0.96, 0.85, 0.24), false, 1.0)
