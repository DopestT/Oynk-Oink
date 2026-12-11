extends SceneTree
# No assets, imports, scene _ready, or saves are used in this bounded test.
# Loads the actual playground script and exercises its input reset callbacks.
var failures := 0
func check(ok: bool, label: String):
	print(label, ": ", "PASS" if ok else "FAIL")
	if not ok: failures += 1
func _initialize():
	var script = load("res://godot/character_playground.gd")
	var p = script.new()
	p.sprint_button = Button.new()
	p.sprint_button.toggle_mode = true
	var direction = Button.new()
	p.direction_buttons.append(direction)
	check(p.touch_dir == Vector2.ZERO and not p.sprint_enabled, "Fresh instance input")
	p.touch_dir = Vector2.RIGHT
	p.sprint_enabled = true
	p.sprint_button.set_pressed_no_signal(true)
	direction.set_pressed_no_signal(true)
	p.reset_movement_input()
	check(p.touch_dir == Vector2.ZERO and not p.sprint_enabled and not p.sprint_button.button_pressed and not direction.button_pressed, "Reset clears held movement and UI")
	p.touch_dir = Vector2.LEFT
	p.sprint_enabled = true
	p._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(p.touch_dir == Vector2.ZERO and not p.sprint_enabled, "Focus loss clears movement")
	p.touch_dir = Vector2.UP
	p.sprint_enabled = true
	p._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(p.touch_dir == Vector2.ZERO and not p.sprint_enabled, "App pause clears movement")
	# Reset Ball invokes this reset before touching the physics body.
	p.hero = Node3D.new()
	p.practice_ball = RigidBody3D.new()
	p.touch_dir = Vector2.DOWN
	p.sprint_enabled = true
	p.reset_ball()
	check(p.touch_dir == Vector2.ZERO and not p.sprint_enabled and p.practice_ball.position == Vector3(0,0.5,2), "Ball retry clears movement and preserves reset location")
	p.hero.free()
	p.practice_ball.free()
	p.sprint_button.free()
	direction.free()
	p.free()
	print("FAILURES=", failures)
	quit(1 if failures else 0)
