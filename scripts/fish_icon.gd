class_name FishIcon
extends Control

var fish_color := Color("#e7a451")


func set_fish_color(value: Color) -> void:
	fish_color = value
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var body := fish_color
	var dark := fish_color.darkened(0.28)
	draw_rect(Rect2(c.x - 25, c.y - 7, 39, 14), body)
	draw_rect(Rect2(c.x - 18, c.y - 13, 27, 26), body)
	draw_rect(Rect2(c.x - 10, c.y - 17, 18, 34), body)
	draw_rect(Rect2(c.x + 11, c.y - 6, 10, 5), body.lightened(0.16))
	draw_rect(Rect2(c.x + 2, c.y - 3, 4, 4), Color("#25393a"))
	draw_rect(Rect2(c.x - 4, c.y + 5, 15, 2), dark)
	draw_colored_polygon(PackedVector2Array([
		Vector2(c.x - 23, c.y),
		Vector2(c.x - 42, c.y - 16),
		Vector2(c.x - 37, c.y + 1),
		Vector2(c.x - 42, c.y + 16),
	]), body)
	draw_colored_polygon(PackedVector2Array([
		Vector2(c.x - 8, c.y - 13),
		Vector2(c.x + 1, c.y - 28),
		Vector2(c.x + 11, c.y - 12),
	]), dark)
	draw_rect(Rect2(c.x + 21, c.y - 5, 3, 10), body.lightened(0.24))
