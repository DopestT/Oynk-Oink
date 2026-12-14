extends "res://character_playground.gd"
var walker: CharacterBody3D
var shuttle: AnimatableBody3D
var shuttle_time := 0.0
var riding := false
var jump_speed := 0.0
var grounded := true
var powered := false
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
	build_shuttle()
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
	var start = hero.position
	super._process(delta)
	var desired = hero.position - start
	jump_speed -= 18.0 * delta
	desired.y = jump_speed * delta
	walker.position = start
	walker.move_and_collide(Vector3(desired.x,0,desired.z))
	var hit = walker.move_and_collide(Vector3(0,desired.y,0))
	grounded = false
	riding = false
	if hit:
		grounded = jump_speed <= 0 and hit.get_normal().y > 0.5
		riding = grounded and hit.get_collider() == shuttle
		jump_speed = 0.0
	if walker.position.y <= 0:
		walker.position.y = 0
		grounded = true
		jump_speed = 0.0
	hero.position = walker.position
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
		powered = not powered
		terminal.material_override.albedo_color = Color("45d477") if powered else Color("a33b42")
		status.text = "Glitch | POWER ON" if powered else "Glitch | POWER OFF"
func _physics_process(delta):
	super._physics_process(delta)
	if is_instance_valid(shuttle):
		var previous = shuttle.position
		shuttle_time += delta
		shuttle.position.x = -8.0 + sin(shuttle_time) * 2.0
		if riding and is_instance_valid(hero):
			walker.position = hero.position
			walker.move_and_collide(shuttle.position - previous)
			hero.position = walker.position
	if powered and is_instance_valid(rotor):
		rotor.rotate_y(delta * 2.0)

func request_jump():
	if grounded:
		riding = false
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
