class_name TreeView
extends Control

const INK := Color("#25393a")
const GROUND := Color("#9b7e50")
const GROUND_LIGHT := Color("#c1a364")
const TRUNK := Color("#7b543b")
const TRUNK_LIGHT := Color("#a4734b")
const LEAF_DARK := Color("#49735b")
const LEAF := Color("#69a36f")
const LEAF_LIGHT := Color("#9bc47c")
const GOLD := Color("#e0b65d")

var level := 0
var _pulse := 0.0
var _time := 0.0


func _ready() -> void:
	set_process(true)
	resized.connect(queue_redraw)


func _process(delta: float) -> void:
	_time += delta
	_pulse = maxf(0.0, _pulse - delta * 1.8)
	queue_redraw()


func set_level(value: int) -> void:
	level = clampi(value, 0, 6)
	queue_redraw()


func play_growth() -> void:
	_pulse = 1.0
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 20.0 or h < 20.0:
		return

	var base := Vector2(w * 0.50, h * 0.87)
	draw_rect(Rect2(w * 0.12, h * 0.82, w * 0.76, 3), Color(0.45, 0.37, 0.28, 0.22))
	draw_rect(Rect2(w * 0.20, h * 0.85, w * 0.60, h * 0.10), GROUND)
	draw_rect(Rect2(w * 0.26, h * 0.85, w * 0.48, 4), GROUND_LIGHT)
	draw_rect(Rect2(w * 0.32, h * 0.94, w * 0.36, 3), Color("#745d3e"))

	for index in range(9):
		var x := w * (0.18 + index * 0.08)
		var y := h * (0.82 + 0.04 * float(index % 3))
		draw_rect(Rect2(x, y, 2, 6), Color("#63835c"))

	var pop := 1.0 + sin(_pulse * PI) * 0.10
	if level == 0:
		_draw_sprout(base)
		return

	var scale_level := float(level)
	var trunk_height := (18.0 + scale_level * 11.0) * pop
	var trunk_width := 5.0 + floorf(scale_level / 2.0)
	var top := base - Vector2(0, trunk_height)
	draw_rect(Rect2(base.x - trunk_width * 0.5, top.y, trunk_width, base.y - top.y), TRUNK)
	draw_rect(Rect2(base.x - trunk_width * 0.5, top.y, 2, base.y - top.y), TRUNK_LIGHT)
	draw_rect(Rect2(base.x - trunk_width * 0.5 - 3, base.y - 5, trunk_width + 6, 5), Color("#6a4936"))

	if level >= 2:
		var branch_y := top.y + trunk_height * 0.40
		draw_line(Vector2(base.x, branch_y), Vector2(base.x - 15, branch_y - 9), TRUNK, maxf(3.0, trunk_width * 0.75), false)
		draw_line(Vector2(base.x + 1, branch_y + 12), Vector2(base.x + 16, branch_y + 2), TRUNK, maxf(3.0, trunk_width * 0.75), false)

	var canopy_radius := 20.0 + scale_level * 2.8
	canopy_radius *= pop
	_leaf_cluster(top + Vector2(-13, 2), canopy_radius * 0.72, LEAF_DARK)
	_leaf_cluster(top + Vector2(14, 3), canopy_radius * 0.70, LEAF_DARK)
	_leaf_cluster(top + Vector2(0, -8), canopy_radius * 0.82, LEAF)
	_leaf_cluster(top + Vector2(-17, -3), canopy_radius * 0.55, LEAF)
	_leaf_cluster(top + Vector2(18, -4), canopy_radius * 0.52, LEAF)
	_leaf_cluster(top + Vector2(-5, -16), canopy_radius * 0.48, LEAF_LIGHT)
	_leaf_cluster(top + Vector2(8, -10), canopy_radius * 0.35, LEAF_LIGHT)

	if level >= 5:
		_draw_fruit(base + Vector2(-13, -trunk_height * 0.70))
		_draw_fruit(base + Vector2(17, -trunk_height * 0.58))
	if level >= 6:
		_draw_fruit(base + Vector2(1, -trunk_height * 0.78))
		_draw_fruit(base + Vector2(-25, -trunk_height * 0.45))
		_draw_fruit(base + Vector2(27, -trunk_height * 0.36))


func _draw_sprout(base: Vector2) -> void:
	draw_rect(Rect2(base.x - 1, base.y - 18, 3, 18), Color("#67835b"))
	draw_rect(Rect2(base.x - 8, base.y - 23, 8, 7), LEAF)
	draw_rect(Rect2(base.x + 3, base.y - 27, 8, 7), LEAF_LIGHT)
	draw_rect(Rect2(base.x - 5, base.y - 3, 12, 3), Color("#6f5a3e"))


func _leaf_cluster(center: Vector2, radius: float, color: Color) -> void:
	draw_rect(Rect2(center.x - radius, center.y - radius * 0.52, radius * 2.0, radius * 1.04), color)
	draw_rect(Rect2(center.x - radius * 0.58, center.y - radius, radius * 1.16, radius * 2.0), color)
	draw_rect(Rect2(center.x - radius * 0.38, center.y - radius * 0.68, radius * 0.76, radius * 1.36), color.lightened(0.06))


func _draw_fruit(center: Vector2) -> void:
	draw_rect(Rect2(center - Vector2(3, 3), Vector2(6, 7)), GOLD)
	draw_rect(Rect2(center + Vector2(-1, -5), Vector2(2, 3)), LEAF_DARK)
