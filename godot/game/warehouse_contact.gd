extends "res://game/warehouse.gd"

const Actor = preload("res://game/porkchop_actor.gd")
const Impact = preload("res://game/kick_impact.gd")
var pork: Node3D
var plank_hit: Node3D
var smash_phase: = 0.0
var smash_live: = false
var smashing: = false
var contact_body: StaticBody3D
var contact_point: = Vector3.ZERO
var contact_direction: = Vector3.ZERO
var last_smash_time: = -1.0
var knuckle_gap: = -1.0
var sole_start: = Vector3.ZERO
var sole_drift: = 0.0
var authentic_smashes: = 0

func make_lighting() -> void :
	super.make_lighting()
	var env: WorldEnvironment = get_children().filter( func(n): return n is WorldEnvironment)[0]
	env.environment.ambient_light_energy = 0.38
	var key: DirectionalLight3D = get_children().filter( func(n): return n is DirectionalLight3D)[0]
	key.light_energy = 0.84
	key.light_color = Color("#ffdec3")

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
	pork = Actor.new()
	pig.add_child(pork)
	pork.position.y = - 0.57
	plank_hit = Impact.new()
	add_child(plank_hit)
	plank_hit.setup(camera)

func closest_smash_piece() -> StaticBody3D:
	var nearest: StaticBody3D
	var reach: = 1.18
	for c in crates:
		var d: = Vector2(player.position.x - c.position.x, player.position.z - c.position.z).length()
		if d < reach:
			nearest = c
			reach = d
	return nearest

func resolve_staged_smash() -> void :
	super.smash()

func smash() -> void :
	if smash_live or complete or unlocked: return
	var nearest: = closest_smash_piece()
	if not is_instance_valid(nearest):
		status.text = "Get closer to a crate."
		return
	contact_body = nearest
	var f: = nearest.position - player.position
	f.y = 0.0
	contact_direction = f.normalized()
	if contact_direction.length_squared() < 0.01: contact_direction = Vector3.FORWARD
	var facing: = atan2(contact_direction.x, contact_direction.z)
	pig.rotation.y = facing - 0.13
	var limits: Vector3 = (nearest.get_child(0) as CollisionShape3D).shape.size * 0.5
	var dx: = limits.x / maxf(absf(contact_direction.x), 0.001)
	var dz: = limits.z / maxf(absf(contact_direction.z), 0.001)
	var touch_side: = Vector3(contact_direction.z, 0, - contact_direction.x)
	var on_face: = minf(dx, dz)
	contact_point = nearest.position - contact_direction * on_face + Vector3.UP * 0.21

	if dx < dz:
		contact_point.z = clampf(contact_point.z + touch_side.z * 0.165, nearest.position.z - limits.z + 0.035, nearest.position.z + limits.z - 0.035)
	else:
		contact_point.x = clampf(contact_point.x + touch_side.x * 0.165, nearest.position.x - limits.x + 0.035, nearest.position.x + limits.x - 0.035)
	has_goal = false
	smash_phase = 0.0
	smash_live = true
	smashing = true
	sole_drift = 0.0
	last_smash_time = -1.0
	pork.wind(contact_point)
	sole_start = pork.planted_sole()
	status.text = "Porkchop winds up."

func reset_pork_stage() -> void :
	smash_live = false
	smashing = false
	smash_phase = 0.0
	last_smash_time = -1.0
	knuckle_gap = -1.0
	sole_drift = 0.0
	authentic_smashes = 0
	contact_body = null
	pig.scale = Vector3.ONE
	pig.position.y = 0.0
	pork.position.y = 0.025 - player.position.y
	pork.reset_pose()
	plank_hit.reset()

func restart() -> void :
	super.restart()
	reset_pork_stage()

func kick() -> void :
	if smashing: return
	var was: = kicks
	super.kick()
	if was != kicks:
		var f: = ball.position - player.position
		pig.rotation.y = atan2(f.x, f.z)
		pork.action(&"Kick", 0.6)

func advance_player(delta: float) -> void :
	var floor_before: = player.position
	if smashing:
		player.velocity = Vector3.ZERO
		elapsed += delta
	else:
		super.advance_player(delta)
	pig.scale = Vector3.ONE
	pig.position.y = 0.0
	pork.position.y = 0.025 - player.position.y
	if smash_live:
		smash_phase += delta
		if smashing and smash_phase >= pork.CONTACT - 1e-06:
			pork.sample(pork.CONTACT)
			last_smash_time = pork.CONTACT
			knuckle_gap = pork.knuckle().distance_to(contact_point)
			sole_drift = maxf(sole_drift, pork.planted_sole().distance_to(sole_start))
			smashing = false
			if is_instance_valid(contact_body):
				plank_hit.hit(contact_point, contact_direction)
				authentic_smashes += 1
				resolve_staged_smash()
		elif smashing:
			pork.sample(smash_phase)
			sole_drift = maxf(sole_drift, pork.planted_sole().distance_to(sole_start))
		else:
			pork.sample(smash_phase)
			if smash_phase >= pork.animator.get_animation(&"Smash").length:
				smash_live = false
				pork.reset_pose()
	else:
		var v: = player.get_real_velocity()
		pork.step(delta, Vector2(v.x, v.z).length(), Vector2(player.position.x - floor_before.x, player.position.z - floor_before.z).length())
	plank_hit.tick(delta, false)

func update_show(delta: float) -> void :
	super.update_show(delta)
	pig.scale = Vector3.ONE
	pig.position.y = 0.0
	var dims: = get_viewport().get_visible_rect().size
	camera.size = maxf(13.38, 17.5 / maxf(0.45, dims.x / maxf(dims.y, 1.0)))
	camera.look_at(camera.position - HOME + Vector3(0, 0.64, - 0.28))

func _physics_process(delta: float) -> void :
	super._physics_process(delta)
	smash_button.disabled = smash_button.disabled or smash_live
	kick_button.disabled = kick_button.disabled or smashing
