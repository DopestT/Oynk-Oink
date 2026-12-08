extends "res://game/cyber.gd"

const Character = preload("res://game/glitch_actor.gd")
var glitch: Node3D
var signal_beam: MeshInstance3D
var signal_age: = 0.0
var signal_to: = Vector3.ZERO

func make_player() -> void :
	player = CharacterBody3D.new()
	player.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	player.collision_layer = 2
	player.collision_mask = 1
	add_child(player)
	var body: = SphereShape3D.new()
	body.radius = 0.41
	collider(player, body)
	pig = Node3D.new()
	player.add_child(pig)
	glitch = Character.new()
	pig.add_child(glitch)
	glitch.position.y = - 0.57
	signal_beam = Art.box(self, Vector3.ZERO, Vector3(0.038, 0.038, 1.0), Color("#87fbeb"), 0.28)
	var m: = signal_beam.material_override as StandardMaterial3D
	m.emission_enabled = true
	m.emission = m.albedo_color
	m.emission_energy_multiplier = 0.42
	signal_beam.hide()

func reset_glitch() -> void :
	pig.position.y = 0.0
	pig.scale = Vector3.ONE
	glitch.position.y = 0.026 - player.position.y
	glitch.reset_signal()
	signal_beam.hide()
	signal_age = 0.0

func restart() -> void :
	super.restart()
	reset_glitch()

func kick() -> void :
	var before: = linked
	super.kick()
	if linked > before:
		cue_actual_link(TERMINALS[before])

func cue_actual_link(at: Vector3) -> void :
	glitch.confirmed_link()
	if fixed_camera: return
	signal_to = at + Vector3.UP * 0.83
	signal_age = 0.3

func cue_link_lost() -> void :
	glitch.lost_link()
	signal_age = 0.0
	signal_beam.hide()

func advance_player(delta: float) -> void :
	var origin: = player.position
	super.advance_player(delta)
	pig.position.y = 0.0
	glitch.position.y = 0.026 - player.position.y
	var v: = player.get_real_velocity()
	glitch.step(delta, Vector2(v.x, v.z).length(), Vector2(player.position.x - origin.x, player.position.z - origin.z).length())
	glitch.tick_visor(delta)
	if signal_age > 0.0 and not fixed_camera:
		signal_age = maxf(0.0, signal_age - delta)
		var from: Vector3 = glitch.bone_point(glitch.hand, Vector3(0.518, 0.54, 0.16))
		var diff: = signal_to - from
		if diff.length() > 0.05:
			signal_beam.position = (signal_to + from) * 0.5
			var axis: = Vector3.RIGHT if absf(diff.normalized().dot(Vector3.UP)) > 0.96 else Vector3.UP
			signal_beam.basis = Basis.looking_at(diff, axis)
			signal_beam.scale = Vector3(1, 1, diff.length())
			(signal_beam.material_override as StandardMaterial3D).emission_energy_multiplier = 0.61 * (signal_age / 0.3)
			signal_beam.show()
	else:
		signal_beam.hide()

func record_cyber_clear(ms: int) -> Error:
	glitch.action(&"Celebrate", 1.1)
	return super.record_cyber_clear(ms)
