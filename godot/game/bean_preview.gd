extends Control
var main_tint: = Color.WHITE
var gleam: = Color.WHITE

func _draw() -> void :
	var p: = size * 0.5 - Vector2(0, 4)
	var radius: = minf(55.0, size.y * 0.38)
	draw_set_transform(p + Vector2(7, radius * 0.88), 0, Vector2(1, 0.23))
	for i in range(12, 0, -1):
		draw_circle(Vector2.ZERO, radius + float(i), Color(0.03, 0.04, 0.09, 0.039), true, -1, true)
	draw_set_transform(Vector2.ZERO)
	draw_circle(p, radius + 1.8, Color(main_tint, 0.22), true, -1, true)
	for i in range(30):
		var t: = float(i) / 29.0
		var shade: = main_tint.darkened(0.57).lerp(main_tint, 0.96 * t)
		draw_circle(p + Vector2(-12, -13) * t, radius * (1.0 - 0.32 * t), shade, true, -1, true)
	draw_arc(p + Vector2(-1, -1), radius * 0.91, 3.75, 5.1, 24, Color(gleam, 0.78), 2.1, true)
	draw_line(p + Vector2(-20, -27), p + Vector2(-9, -35), Color(gleam, 0.8), 2.0, true)
	draw_circle(p + Vector2(-23, -24), 3.0, gleam, true, -1, true)
	draw_arc(p, radius * 0.84, 0.31, 1.23, 24, Color(gleam, 0.24), 2.0, true)
