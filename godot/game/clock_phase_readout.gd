extends Control

const SAND: = Color("#ffd19b")
const MINT: = Color("#8eebcf")
var at: = 0.0
var left: = 0.0
var right: = 1.0
var valid: = false
var paint_ready: = false

func place(value: float, low: float, high: float, can_catch: bool, rewinding: bool) -> void :
	at = value
	left = low
	right = high
	valid = can_catch
	paint_ready = rewinding
	queue_redraw()

func _draw() -> void :
	var line: = Rect2(7, 5, size.x - 14, 10)
	draw_rect(line, Color("#38384b"))
	if not paint_ready: return
	var a: = line.position.x + line.size.x * left
	var b: = line.position.x + line.size.x * right
	draw_rect(Rect2(a, 4, b - a, 12), MINT.darkened(0.62))
	for x in [a, b]:
		draw_line(Vector2(x, 2), Vector2(x, 18), MINT, 2)
	var point: = line.position.x + line.size.x * at
	draw_colored_polygon(PackedVector2Array([Vector2(point, 0), Vector2(point + 6, 10), Vector2(point, 20), Vector2(point - 6, 10)]), MINT if valid else SAND)
