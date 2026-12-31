extends "res://character_playground.gd"
var walker: CharacterBody3D
var conveyor: MeshInstance3D
var conveyor_speed := 2.0
var shuttle: AnimatableBody3D
var elevator: AnimatableBody3D
var elevator_clock := 0.0
var elevator_riding := false
var lift_waiting := false
var shuttle_time := 0.0
var riding := false
var hazard_clock := 0.0
var hazard: MeshInstance3D
var checkpoint: MeshInstance3D
var respawn := Vector3.ZERO
var damage_count := 0
var jump_speed := 0.0
# Set only by a held key, so direct jump calls keep the tested arc.
var jump_held := false
var grounded := true
var landing_elapsed := 1.0
var landing_strength := 0.0
var landing_count := 0
var landing_balance := 0.0
var energy_tokens := 10
var energy_label: Label
var energy_pickups: Array[MeshInstance3D] = []
var powered := false
var circuit_latched := false
var upper_relay := false
var plant_complete := false
var relay: MeshInstance3D
var exit_indicator: MeshInstance3D
var terminal: MeshInstance3D
var rotor: MeshInstance3D
func _ready():
	super._ready()
	walker = CharacterBody3D.new()
	walker.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	walker.collision_layer = 0
	walker.collision_mask = 2
	var shape = CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	shape.shape.radius = 0.4
	shape.shape.height = 1.4
	shape.position.y = 0.7
	walker.add_child(shape)
	add_child(walker)
	puzzle_gate.collision_layer = 3
	wall(Vector3(-4,1,9),Vector3(4,2,0.5))
	wall(Vector3(4,1,9),Vector3(4,2,0.5))
	build_power_station()
	build_energy_track()
	build_shuttle()
	build_hazard()
	build_conveyor()
	build_elevator()
	build_relay()
	build_exit_indicator()
	var jump_button = Button.new()
	jump_button.text = "Jump (J)"
	sprint_button.get_parent().add_child(jump_button)
	jump_button.pressed.connect(request_jump)
	wall(Vector3(-3,0.25,4),Vector3(2,0.5,2))
	status.text = "ENVIRONMENT LAB | Arrows / Shift / Space"
func wall(at: Vector3, dimensions: Vector3):
	var body = StaticBody3D.new()
	body.collision_layer = 3
	body.position = at
	var shape = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = dimensions
	body.add_child(shape)
	var mesh = MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.mesh.size = dimensions
	body.add_child(mesh)
	add_child(body)
func _process(delta):
	if not is_instance_valid(walker): return
	var was_grounded = grounded
	var start = hero.position
	travel(delta)
	var desired = hero.position - start
	# A short hang at the top while jump is held. Taps keep the old arc.
	jump_speed -= 18.0 * delta * (0.7 if jump_held and not grounded and absf(jump_speed) < 1.8 else 1.0)
	var impact_speed = -jump_speed
	desired.y = jump_speed * delta
	walker.position = start
	var belt: float = conveyor_speed * delta if was_grounded and on_conveyor(start) else 0.0
	desired.x += belt
	var wall_hit := walker.move_and_collide(Vector3(desired.x,0,desired.z))
	if wall_hit and absf(wall_hit.get_normal().y)<0.1:
		var slide := wall_hit.get_remainder().slide(wall_hit.get_normal())
		slide.y = 0
		if not slide.is_zero_approx(): walker.move_and_collide(slide)
	var hit = walker.move_and_collide(Vector3(0,desired.y,0))
	grounded = false
	riding = false
	elevator_riding = false
	if hit:
		grounded = jump_speed <= 0 and hit.get_normal().y > 0.5
		riding = grounded and hit.get_collider() == shuttle
		elevator_riding = grounded and hit.get_collider() == elevator
		jump_speed = 0.0
	if walker.position.y <= 0:
		walker.position.y = 0
		grounded = true
		jump_speed = 0.0
	hero.position = walker.position
	if grounded and not was_grounded and impact_speed > 1.0:
		landing_elapsed = 0.0
		landing_strength = clampf(impact_speed / 8.0, 0.0, 1.0)
		landing_count += 1
	pose_after_move(delta,hero.position-start-Vector3.RIGHT*belt,grounded,jump_speed)
	update_landing(delta)
	check_hazard()
	update_plant()
	collect_energy()
	camera.position = hero.position + Vector3(0,4,7)
	camera.look_at(hero.position+Vector3(0,0.8,0))

func build_power_station():
	terminal = MeshInstance3D.new()
	terminal.mesh = BoxMesh.new()
	terminal.mesh.size = Vector3(0.8,1.2,0.8)
	terminal.position = Vector3(3,0.6,3)
	terminal.material_override = StandardMaterial3D.new()
	terminal.material_override.albedo_color = Color("a33b42")
	add_child(terminal)
	rotor = MeshInstance3D.new()
	rotor.mesh = BoxMesh.new()
	rotor.mesh.size = Vector3(2.8,0.2,0.4)
	rotor.position = Vector3(5,1.5,5)
	add_child(rotor)
func play_action():
	super.play_action()
	if selected == 2 and is_instance_valid(terminal) and hero.position.distance_to(terminal.position) < 2.0:
		if not powered and not spend_energy(5):
			return
		powered = not powered
		terminal.material_override.albedo_color = Color("45d477") if powered else Color("a33b42")
		status.text = "Glitch | POWER ON" if powered else "Glitch | POWER OFF"
func _physics_process(delta):
	super._physics_process(delta)
	hazard_clock += delta
	if is_instance_valid(hazard):
		hazard.material_override.albedo_color = Color("ff4040") if hazard_active() else Color("526779")
	if is_instance_valid(shuttle):
		var previous = shuttle.position
		shuttle_time += delta
		shuttle.position.x = -8.0 + sin(shuttle_time) * 2.0
		if riding and is_instance_valid(hero):
			walker.position = hero.position
			walker.move_and_collide(shuttle.position - previous)
			hero.position = walker.position
	if is_instance_valid(elevator):
		var previous_y = elevator.position.y
		elevator_clock += delta
		var phase = fmod(elevator_clock, 8.0)
		var height = clampf(minf(phase-1.0, 7.0-phase)/2.0, 0.0, 1.0)*1.8
		if elevator_riding and is_instance_valid(hero):
			walker.position = hero.position
			walker.add_collision_exception_with(elevator)
			var obstruction = walker.move_and_collide(Vector3(0,0.2+height-previous_y,0))
			walker.remove_collision_exception_with(elevator)
			if obstruction:
				walker.position = hero.position
				elevator_clock -= delta
			else:
				elevator.position.y = 0.2+height
				hero.position = walker.position
		else:
			# The lift waits while a pig stands underneath it.
			lift_waiting = 0.2+height < previous_y and clear_lift(delta)
			if lift_waiting: elevator_clock -= delta
			else: elevator.position.y = 0.2+height
	if powered and is_instance_valid(rotor):
		rotor.rotate_y(delta * 2.0)

# True while a pig is right below the platform. One that only pokes under the
# rim is nudged clear, so waiting beside the lift never holds it up.
func clear_lift(delta: float) -> bool:
	if not is_instance_valid(hero): return false
	var d := hero.position-elevator.position
	var far := maxf(absf(d.x),absf(d.z))
	if far >= 1.62 or d.y >= -0.2 or d.y+1.5 <= -0.2: return false
	if far < 1.2: return true
	var out := Vector3(signf(d.x),0,0) if absf(d.x) > absf(d.z) else Vector3(0,0,signf(d.z))
	walker.position = hero.position
	walker.move_and_collide(out*minf(1.62-far,3.0*delta))
	hero.position = walker.position
	return false

func request_jump():
	if grounded:
		riding = false
		elevator_riding = false
		jump_speed = 6.5
		grounded = false
func _unhandled_key_input(event):
	super._unhandled_key_input(event)
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_J:
		request_jump()

func build_shuttle():
	shuttle = AnimatableBody3D.new()
	shuttle.sync_to_physics = false
	shuttle.collision_layer = 3
	shuttle.position = Vector3(-8,0.25,4)
	var shape = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(2,0.5,2)
	shuttle.add_child(shape)
	var mesh = MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.mesh.size = shape.shape.size
	shuttle.add_child(mesh)
	add_child(shuttle)

func build_hazard():
	hazard = MeshInstance3D.new()
	hazard.mesh = BoxMesh.new()
	hazard.mesh.size = Vector3(2,0.12,2)
	hazard.position = Vector3(8,0.06,4)
	hazard.material_override = StandardMaterial3D.new()
	add_child(hazard)
	checkpoint = MeshInstance3D.new()
	checkpoint.mesh = BoxMesh.new()
	checkpoint.mesh.size = Vector3(1.5,0.08,1.5)
	checkpoint.position = Vector3(8,0.04,1)
	checkpoint.material_override = StandardMaterial3D.new()
	checkpoint.material_override.albedo_color = Color("43df93")
	add_child(checkpoint)
func hazard_seconds_left() -> float:
	# Positive while safe, zero or negative while the grid is live.
	return 2.0 - fmod(hazard_clock, 4.0)

func hazard_active() -> bool:
	return hazard_seconds_left() <= 0.0
func check_hazard():
	if not is_instance_valid(hazard): return
	var pos = hero.position
	if absf(pos.x-checkpoint.position.x)<0.75 and absf(pos.z-checkpoint.position.z)<0.75 and pos.y<0.2:
		respawn = Vector3(checkpoint.position.x,0,checkpoint.position.z)
	if hazard_active() and absf(pos.x-hazard.position.x)<1.0 and absf(pos.z-hazard.position.z)<1.0 and pos.y<0.3:
		damage_count += 1
		hero.position = respawn
		walker.position = respawn
		jump_speed = 0.0
		grounded = true
		riding = false
		elevator_riding = false
		reset_movement_input()

func update_landing(delta: float):
	landing_elapsed += delta
	var t = clampf(landing_elapsed / 0.22, 0.0, 1.0)
	var compression = sin(PI * t) * landing_strength * 0.07 if grounded else 0.0
	hero.scale = Vector3(1.0 + compression * 0.4, 1.0 - compression, 1.0 + compression * 0.4)
	apply_landing_balance(compression * 2.5)

func apply_landing_balance(amount: float):
	landing_balance = amount
	var skeleton = hero.find_children("*", "Skeleton3D", true, false)
	if skeleton.is_empty(): return
	var rig = skeleton[0] as Skeleton3D
	for side in [0, 1]:
		var bone = rig.find_bone(["ArmLeft", "ArmRight"][side])
		if bone < 0: bone = rig.find_bone(["Arm_L", "Arm_R"][side])
		if bone < 0: continue
		if amount <= 0.0001:
			rig.set_bone_global_pose_override(bone, Transform3D.IDENTITY, 0.0, false)
		else:
			var pose = rig.get_bone_global_pose_no_override(bone)
			pose.basis = Basis(Vector3.FORWARD, amount * (1.0 if side == 0 else -1.0)) * pose.basis
			rig.set_bone_global_pose_override(bone, pose, 1.0, true)

func on_conveyor(pos: Vector3) -> bool:
	return is_instance_valid(conveyor) and absf(pos.x-4.0)<2.0 and absf(pos.z+5.0)<1.0 and pos.y<0.15

func build_conveyor():
	conveyor = MeshInstance3D.new()
	conveyor.mesh = BoxMesh.new()
	conveyor.mesh.size = Vector3(4,0.04,2)
	conveyor.position = Vector3(4,0.02,-5)
	conveyor.material_override = StandardMaterial3D.new()
	conveyor.material_override.albedo_color = Color("396f89")
	add_child(conveyor)
	for i in range(5):
		var arrow = Label3D.new()
		arrow.text = ">"
		arrow.font_size = 64
		arrow.pixel_size = 0.008
		arrow.rotation.x = -PI/2
		arrow.position = Vector3(-1.6+i*0.8,0.04,0)
		conveyor.add_child(arrow)

func build_elevator():
	elevator = AnimatableBody3D.new()
	elevator.sync_to_physics = false
	elevator.collision_layer = 3
	elevator.position = Vector3(-7,0.2,-5)
	var shape = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(2.4,0.4,2.4)
	elevator.add_child(shape)
	var mesh = MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.mesh.size = shape.shape.size
	mesh.material_override = StandardMaterial3D.new()
	mesh.material_override.albedo_color = Color("d3a849")
	elevator.add_child(mesh)
	add_child(elevator)

func gate_unlocked() -> bool:
	return powered and circuit_latched and upper_relay

func build_relay():
	relay = MeshInstance3D.new()
	relay.mesh = SphereMesh.new()
	relay.mesh.radius = 0.25
	relay.mesh.height = 0.5
	relay.position = Vector3(-7,2.6,-5)
	relay.material_override = StandardMaterial3D.new()
	if is_instance_valid(exit_indicator):
		exit_indicator.material_override.albedo_color = Color("45d477") if gate_unlocked() else Color("a33b42")
	relay.material_override.albedo_color = Color("e5a43b")
	add_child(relay)

func build_exit_indicator():
	exit_indicator = MeshInstance3D.new()
	exit_indicator.mesh = BoxMesh.new()
	exit_indicator.mesh.size = Vector3(3.2,0.22,0.35)
	exit_indicator.position = Vector3(0,4.1,9)
	exit_indicator.material_override = StandardMaterial3D.new()
	add_child(exit_indicator)
	update_plant()

func update_plant():
	if not powered:
		circuit_latched = false
		upper_relay = false
		plant_complete = false
	elif pad_active:
		circuit_latched = true
	if powered and circuit_latched and elevator_riding and hero.position.y > 1.9:
		upper_relay = true
	if gate_unlocked() and absf(hero.position.x)<1.8 and hero.position.z>9.5:
		plant_complete = true
	if is_instance_valid(exit_indicator):
		exit_indicator.material_override.albedo_color = Color("45d477") if gate_unlocked() else Color("a33b42")
	relay.material_override.albedo_color = Color("45d477") if upper_relay else Color("e5a43b")
	status.text = "POWER PLANT | " + ("COMPLETE" if plant_complete else "Reach exit" if gate_unlocked() else "Ride elevator to relay" if circuit_latched else "Put ball on plate" if powered else "Glitch: restore power")

func build_energy_track():
	energy_label = Label.new()
	status.get_parent().add_child(energy_label)
	for at in [Vector3(0,0.7,1), Vector3(1,0.7,2), Vector3(2,0.7,3), Vector3(3,0.7,4), Vector3(4,0.7,5), Vector3(-3,0.7,3), Vector3(-7,0.7,-4)]:
		var token = MeshInstance3D.new()
		token.mesh = SphereMesh.new()
		token.mesh.radius = 0.18
		token.mesh.height = 0.36
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color("ffc43d")
		mat.emission_enabled = true
		mat.emission = Color("ffc43d")
		token.material_override = mat
		token.position = at
		add_child(token)
		energy_pickups.append(token)
	refresh_energy()

func refresh_energy():
	if is_instance_valid(energy_label):
		energy_label.text = "ENERGY: %d | Generator: 5" % energy_tokens

func spend_energy(cost: int) -> bool:
	if cost < 0 or energy_tokens < cost:
		return false
	energy_tokens -= cost
	refresh_energy()
	return true

func collect_energy():
	for token in energy_pickups:
		if token.visible and hero.position.distance_to(token.position) < 0.95:
			token.hide()
			energy_tokens += 5
	refresh_energy()
