extends SceneTree
# Focused state regressions alongside the separate input-only traversal test.
var failures := 0
var checks := 0
var p

func _initialize():
	call_deferred("test")

func check(value: bool, description: String):
	checks += 1
	if not value:
		failures += 1
		print("FAIL ", description)
	else:
		print("PASS ", description)

func put(at: Vector3):
	p.hero.position = at
	p.walker.position = at
	p.jump_speed = 0.0
	p.grounded = true
	p.riding = false
	p.elevator_riding = false

func test():
	p = load("res://power_plant_run.tscn").instantiate()
	root.add_child(p)
	current_scene = p
	await physics_frame
	await physics_frame
	p.set_process(false)
	p.set_physics_process(false)
	var dt := 1.0 / 60.0
	p.request_jump()
	p.play_action()
	p._process(dt)
	check(p.grounded and p.jump_speed == 0.0 and p.action_time == 0.0, "title blocks actions")
	check(not p.status.get_parent().is_visible_in_tree() and p.practice_ball.freeze, "title hides controls and freezes ball")
	p.begin_level()
	p.hud.toggle.pressed.emit()
	p.hud.set_controls(true)
	check(p.direction_buttons[0].is_visible_in_tree(), "show on-screen controls")
	p.hud.set_controls(false)
	check(not p.direction_buttons[0].is_visible_in_tree(), "hide on-screen controls")
	var names := ["Oynk","Porkchop","Glitch","Penny","Snort","Truffle","Nibbles","Grumble"]
	var clips := ["Kick","Smash","Link","Redirect","Pulse","MagPull","Dive","Rewind"]
	for i in range(8):
		p.hud.selectors[i].pressed.emit()
		p.play_action()
		check(p.NAMES[p.selected] == names[i] and p.anim.current_animation == clips[i] and not p.hero.find_children("*","Skeleton3D",true,false).is_empty(), names[i]+" rig and "+clips[i])
		await process_frame
	put(Vector3(3,0,2.5))
	p.select_hero(2)
	p.play_action()
	p.play_action()
	check(p.powered and p.energy_tokens == 5, "generator can only charge once")
	p.practice_ball.position = Vector3(20,-2,1)
	p._process(dt)
	check(p.practice_ball.position.is_equal_approx(p.BALL_HOME), "recover a lost ball")
	p.practice_ball.position = Vector3(2,0.4,2)
	p.reset_ball()
	check(p.practice_ball.position.is_equal_approx(p.BALL_HOME) and p.practice_ball.linear_velocity.is_zero_approx(), "manual reset has no residual impulse")
	put(Vector3(0,0.06,0))
	p.grounded = false
	p.jump_speed = -2
	p.request_jump()
	for i in range(6): p._process(dt)
	check(p.jump_speed > 0.0 and p.hero.position.y > 0.2, "buffered jump on touchdown")
	var speed: float = p.jump_speed
	p.request_jump()
	check(speed == p.jump_speed and p.jump_queue == 0.0, "no midair double jump")
	put(Vector3(1,2,0))
	p.grounded = false
	p.jump_speed = -1.0
	p.request_jump()
	for i in range(36): p._process(dt)
	check(p.grounded and p.jump_queue == 0.0, "stale buffered jump discarded")
	put(Vector3(-1,0.8,0))
	p._process(dt)
	p.request_jump()
	check(p.jump_speed > 0 and not p.grounded, "brief grace after walking off a ledge")
	p.reset_movement_input()
	put(Vector3(8,0,1))
	p._process(dt)
	check(p.respawn == Vector3(8,0,1), "east checkpoint")
	check(p.yard.save_mark.visible and p.yard.save_mark.position.slide(Vector3.UP) == p.respawn, "saved mark on east pad")
	put(Vector3(8,0,2.6))
	p.hazard_clock = 1.0
	p._process(dt)
	check(not p.warning_played and p.yard_hint().contains("drone"), "local hint before charging")
	p.hazard_clock = 1.45
	p._process(dt)
	check(p.warning_played and p.objective_label.text.contains("charging") and not p.hazard_active(), "warning precedes shock")
	check(p.yard.danger_strips[0].material_override.albedo_color.is_equal_approx(p.yard.AMBER) and p.yard.danger_strips[3].material_override.albedo_color.is_equal_approx(p.yard.STEEL), "partial amber countdown")
	p.hazard_clock = 1.99
	p._process(dt)
	check(p.yard.danger_strips[5].material_override.albedo_color.is_equal_approx(p.yard.AMBER) and p.damage_count == 0, "last stripe is safe")
	p.hazard_clock = 2.0
	p._process(dt)
	check(p.hazard_active() and not p.warning_played and p.yard_hint().contains("Live floor"), "warning ends at damage boundary")
	p.hazard_clock = 4.0
	p._process(dt)
	check(not p.hazard_active() and p.yard.danger_strips[0].material_override.albedo_color.is_equal_approx(p.yard.STEEL), "grid resets with physics clock")
	put(Vector3(8,0,4))
	p.hazard_clock = 3.0
	p._process(dt)
	check(p.hero.position == p.respawn and p.damage_count == 1 and p.recovery_left > 0.0, "hazard recovery")
	put(Vector3(8,0,4))
	p._process(dt)
	check(p.damage_count == 1, "short immunity after hit")
	p.recovery_left = 0
	p.yard.advance_patrol(p.level_time)
	var drone: Vector3 = p.yard.drone.position
	put(Vector3(drone.x,0.95,drone.z))
	p._process(dt)
	check(p.damage_count == 1, "jump over patrol")
	put(Vector3(drone.x,0,drone.z))
	p._process(dt)
	check(p.damage_count == 2 and p.hero.position == p.respawn and p.powered, "patrol hits preserve generator")
	put(Vector3(8,0,6.3))
	var energy: int = p.energy_tokens
	for i in range(4): p._process(dt)
	check(p.secret_found and p.energy_tokens == energy + 10 and not p.yard.secret.visible, "fuse rewards once")

	# Recover in the main lane even on a run that took the fuse detour first.
	p.recovery_left = 0.0
	put(Vector3(0,0,0.8))
	p.practice_ball.freeze = true
	p.practice_ball.position = Vector3(0,0.4,6)
	p._physics_process(dt)
	p._process(dt)
	check(p.circuit_latched and p.respawn == Vector3(0,0,0.8), "plate advances the east checkpoint")
	check(p.yard.save_mark.position.slide(Vector3.UP) == p.respawn and p.yard_hint().is_empty(), "save mark and objective advance together")
	put(Vector3(8,0,4))
	p.hazard_clock = 2.0
	p._process(dt)
	check(p.hero.position == Vector3(0,0,0.8) and p.walker.position == p.hero.position and p.circuit_latched and p.secret_found, "live floor returns bonus route to centre with fuse and plate intact")
	p.finish_level()
	var before: Vector3 = p.practice_ball.position
	p.request_jump()
	p.reset_ball()
	p.play_action()
	check(p.practice_ball.freeze and p.practice_ball.position == before and p.jump_speed == 0 and not p.hud.dashboard.visible, "finish locks interactions")
	check(p.format_time(59.999) == "1:00.00", "timer rounds to next minute")
	print("RECOVERY_CHECKS=",checks," FAILURES=",failures)
	quit(1 if failures else 0)
