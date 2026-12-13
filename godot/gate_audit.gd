extends SceneTree
func _initialize():
	call_deferred("audit")
func audit():
	var p = load("res://character_playground.tscn").instantiate()
	root.add_child(p)
	p.set_process(false)
	p.practice_ball.position = Vector3(0,0.5,6)
	for i in range(110):
		await physics_frame
	print("BALL=",p.practice_ball.position," PAD=",p.pad_active," GATE=",p.puzzle_gate.position)
	var opened = p.pad_active and is_equal_approx(p.puzzle_gate.position.y,3.5)
	p.practice_ball.position = Vector3(0,0.5,2)
	for i in range(110):
		await physics_frame
	var closed = not p.pad_active and is_equal_approx(p.puzzle_gate.position.y,1.0)
	print("OPEN=",opened," CLOSE=",closed)
	quit(0 if opened and closed else 1)
