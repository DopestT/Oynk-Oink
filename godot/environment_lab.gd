extends "res://character_playground.gd"
var walker: CharacterBody3D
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
	walker.position = start
	walker.move_and_collide(desired)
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
	if powered and is_instance_valid(rotor):
		rotor.rotate_y(delta * 2.0)
