extends SceneTree
func _initialize():
	call_deferred("audit")
func audit():
	var p = load("res://environment_lab.tscn").instantiate()
	root.add_child(p)
	p.set_process(false)
	p.set_physics_process(false)
	await physics_frame
	var initial = p.energy_tokens == 10
	p.hero.position = p.energy_pickups[0].position
	p.collect_energy()
	p.collect_energy()
	var once = p.energy_tokens == 15
	var spend = p.spend_energy(5) and p.energy_tokens == 10
	var reject = not p.spend_energy(11) and not p.spend_energy(-1) and p.energy_tokens == 10
	p.select_hero(2)
	p.hero.position = p.terminal.position
	p.play_action()
	var power = p.powered and p.energy_tokens == 5
	p.play_action()
	var off = not p.powered and p.energy_tokens == 5
	p.energy_tokens = 0
	p.play_action()
	var blocked = not p.powered and p.energy_tokens == 0
	print("INITIAL=",initial," ONCE=",once," SPEND=",spend," REJECT=",reject," POWER=",power," OFF=",off," BLOCKED=",blocked)
	quit(0 if initial and once and spend and reject and power and off and blocked else 1)
