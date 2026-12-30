extends Node3D
# Visuals only. All solid geometry and triggers belong to the level.
const Art = preload("res://game/art.gd")
const STEEL := Color("30415e")
const DEEP := Color("141e38")
const MINT := Color("48f3d2")
const AMBER := Color("ffb43c")
const HOT := Color("ff4969")
var level
var target_ring: MeshInstance3D
var target_arrow: Node3D
var shadow: MeshInstance3D
var lamps: Array[MeshInstance3D] = []
var generator: OmniLight3D
var lift_light: OmniLight3D
var save_mark: Node3D
var patrol_tip: MeshInstance3D
var drone: Node3D
var drone_shadow: MeshInstance3D
var secret: Node3D
var guide: Array[MeshInstance3D] = []
var aligned := false
var aiming := false
var foreground: Array[MeshInstance3D] = []
var danger_strips: Array[MeshInstance3D] = []

func box(holder: Node3D, at: Vector3, size: Vector3, color: Color, lit := false) -> MeshInstance3D:
	var item := Art.box(holder, at, size, color, 0.15)
	if lit:
		item.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return item

func ring(holder: Node3D, pos: Vector3, radius: float, width: float, color: Color) -> MeshInstance3D:
	var m := TorusMesh.new()
	m.inner_radius = radius - width
	m.outer_radius = radius
	m.rings = 36
	m.ring_segments = 6
	var node := Art.shape(holder, m, pos, color)
	node.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

func beacon(at: Vector3, color: Color, strength: float, reach: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.light_color = color
	lamp.light_energy = strength
	lamp.omni_range = reach
	add_child(lamp)
	lamp.position = at
	return lamp

func build(p):
	level = p
	for node in p.get_children():
		if node is MeshInstance3D and node.mesh is PlaneMesh:
			var floor_material := ShaderMaterial.new()
			floor_material.shader = preload("res://power_plant_deck.gdshader")
			node.material_override = floor_material
		elif node is DirectionalLight3D:
			node.light_color = Color("ffdfca")
			node.light_energy = 0.74
			node.rotation_degrees = Vector3(-49, -38, 0)
			node.directional_shadow_max_distance = 34
		elif node is WorldEnvironment:
			var env: Environment = node.environment
			env.background_color = Color("685d99")
			env.ambient_light_color = Color("b7cdfb")
			env.ambient_light_energy = 0.46
			env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
			env.tonemap_exposure = 0.98
			env.fog_enabled = true
			env.fog_light_color = Color("645280")
			env.fog_density = 0.006
		elif node is StaticBody3D or node is AnimatableBody3D:
			for part in node.get_children():
				if part is MeshInstance3D and part.mesh is BoxMesh:
					if node == p.elevator: continue
					part.material_override = StandardMaterial3D.new()
					part.material_override.albedo_color = STEEL if node != p.puzzle_gate else Color("c84b4d")
					var size: Vector3 = part.mesh.size
					if node != p.puzzle_gate:
						box(node, Vector3(0,size.y/2+0.012,0), Vector3(size.x,0.024,size.z), DEEP)
						box(node, Vector3(0,size.y/2+0.027,0), Vector3(size.x,0.014,0.06), AMBER, true)
					if is_equal_approx(node.position.z,9.0):
						for item in node.get_children():
							if item is MeshInstance3D: foreground.append(item)
	build_skyline()
	build_devices()
	build_patrol()
	for i in range(9):
		var dot := Art.cylinder(self, Vector3.ZERO, 0.063, 0.025, MINT)
		dot.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		guide.append(dot)
	shadow = Art.cylinder(self, Vector3.ZERO, 0.46, 0.008, DEEP)
	shadow.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow.material_override.albedo_color = Color(0.01,0.02,0.07,0.6)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	target_ring = ring(self, Vector3.ZERO, 1.01, 0.055, MINT)
	target_arrow = Node3D.new()
	add_child(target_arrow)
	for side in [-1,1]:
		box(target_arrow, Vector3(0.105*side,0,0), Vector3(0.31,0.08,0.08), MINT, true).rotation.z = side*0.71

func build_skyline():
	# Rooftop service pipes, chimneys and a second row of illuminated windows.
	for i in range(15):
		var x := float(i-7)*3.25
		var h := 3.0 + fmod(7.3*i, 8.0)
		var tower := box(self, Vector3(x, h*0.5-1, -24.5), Vector3(3.12,h,4), DEEP)
		for row in range(3):
			box(tower, Vector3(0, h*0.5-0.43-row*0.57,2.01), Vector3(2.15,0.135,0.04), Color("ff9769") if (i+row)%4==0 else Color("5796bb"), true)
	for x in [-17.0,-11.0,-4.0,4.0,11.0,17.0]:
		var height := 4.5 + absf(x)*0.3
		var base := Vector3(x,0,-18.9)
		Art.cylinder(self, base + Vector3.UP*height*0.5, 0.93, height, STEEL)
		for band in [0.24,0.76,0.94]:
			Art.cylinder(self, base + Vector3.UP*height*band, 0.98, 0.32, Color("ca5e47"))
		ring(self, base + Vector3.UP*height, 0.94, 0.09, HOT)
	for side in [-1,1]:
		for i in range(3):
			var line := Art.cylinder(self, Vector3(side*18.95,0.28+i*0.48,0), 0.21, 38, STEEL if i!=1 else Color("be6953"))
			line.rotation.x = PI/2
		for z in range(-18,19,4):
			box(self, Vector3(side*18.92,0.75,z), Vector3(0.62,1.5,0.21), DEEP)
			box(self, Vector3(side*18.92,1.53,z), Vector3(0.6,0.08,0.18), MINT, true)

func build_devices():
	var p = level
	var t: MeshInstance3D = p.terminal
	# High-voltage cabinet with a light-up lightning bolt on both faces.
	for y in [-0.53,0.53]:
		box(t, Vector3(0,y,0), Vector3(0.94,0.15,0.94), DEEP)
	for side in [-1,1]:
		box(t, Vector3(0,0,side*0.41), Vector3(0.56,0.78,0.04), STEEL)
		for k in [-1,1]:
			box(t, Vector3(k*0.045,k*0.12,side*0.44), Vector3(0.086,0.34,0.05), AMBER, true).rotation.z = -0.54
		box(t, Vector3(0,0,side*0.44), Vector3(0.25,0.08,0.04), AMBER, true)
		box(t, Vector3(side*0.344,0,0.41), Vector3(0.055,0.75,0.05), HOT, true)
	generator = beacon(Vector3(3,1.65,3), HOT, 1.6, 3.8)
	p.rotor.material_override = StandardMaterial3D.new()
	p.rotor.material_override.albedo_color = STEEL
	Art.cylinder(self, Vector3(5,0.72,5), 0.26, 1.43, DEEP)
	for side in [-1,1]:
		box(p.rotor, Vector3(side*1.24,0.02,0), Vector3(0.31,0.22,0.42), AMBER)
		# Mark the shooting lane without altering the ball's contact surface.
		for z in range(3,6):
			box(self, Vector3(side*0.81,0.012,z), Vector3(0.045,0.02,0.54), Color("73a6bf"), true)
		box(self, Vector3(side*2.13,1.24,9), Vector3(0.23,2.5,0.6), STEEL)
		lamps.append(box(self, Vector3(side*2.13,1.27,9.32), Vector3(0.1,2.18,0.035), HOT, true))
		box(p.elevator, Vector3(side*1.14,0.21,0), Vector3(0.105,0.035,2.35), AMBER, true)
		box(p.elevator, Vector3(0,0.21,side*1.14), Vector3(2.35,0.035,0.105), AMBER, true)
		box(p.elevator, Vector3(side*0.22,0.218,0), Vector3(0.61,0.025,0.14), DEEP).rotation.y = -side*0.6
		box(p.pressure_pad, Vector3(0,0.063,side*0.84), Vector3(1.75,0.018,0.09), AMBER, true)
	for z in [-0.42,0.42]:
		ring(p.practice_ball, Vector3(0,z*0.37,0), 0.384, 0.042, DEEP)
	p.practice_ball.get_child(1).material_override.albedo_color = Color("ff9631")
	ring(self, Vector3(-7,0.045,-5), 1.79, 0.05, AMBER)
	lift_light = beacon(Vector3(-7,3.4,-5), AMBER, 1.6, 4)
	ring(p.relay, Vector3.ZERO, 0.47, 0.047, AMBER).rotation.x = 1.0
	for i in range(6):
		var stripe := box(p.hazard,Vector3(-0.8+i*0.32,0.071,0), Vector3(0.15,0.02,1.68), HOT,true)
		danger_strips.append(stripe)
	# The green pad is available. The tick follows the active spawn point.
	p.checkpoint.material_override.albedo_color = STEEL
	ring(p.checkpoint,Vector3(0,0.065,0),0.65,0.055,MINT)
	save_mark = Node3D.new()
	add_child(save_mark)
	ring(save_mark,Vector3.ZERO,0.86,0.048,MINT)
	box(save_mark,Vector3(-0.18,0,0.09),Vector3(0.34,0.025,0.105),MINT,true).rotation.y = -0.72
	box(save_mark,Vector3(0.14,0,-0.03),Vector3(0.65,0.025,0.105),MINT,true).rotation.y = 0.78
	for token in p.energy_pickups:
		ring(token,Vector3.ZERO,0.247,0.025,AMBER).rotation.x = PI/2

func build_patrol():
	drone = Node3D.new()
	add_child(drone)
	drone_shadow = ring(self, Vector3.ZERO, 0.63, 0.065, HOT)
	patrol_tip = box(drone_shadow,Vector3.ZERO,Vector3(0.16,0.04,0.16),AMBER,true)
	patrol_tip.rotation.y = PI/4
	Art.oval(drone,Vector3.ZERO,Vector3(0.46,0.33,0.36),STEEL)
	box(drone,Vector3(0,0,0.31),Vector3(0.58,0.17,0.1),DEEP)
	box(drone,Vector3(0,0,0.37),Vector3(0.35,0.075,0.03),HOT,true)
	for side in [-1,1]:
		ring(drone,Vector3(side*0.53,0.13,0),0.26,0.06,HOT)
	secret = Node3D.new()
	add_child(secret)
	secret.position = Vector3(8,0.78,6.3)
	ring(secret,Vector3.ZERO,0.55,0.095,Color("ef90ff")).rotation.x = PI/2
	box(secret,Vector3.ZERO,Vector3(0.43,0.43,0.14),Color("ea80fc"),true).rotation.z = PI/4

func tick(clock: float):
	var p = level
	# Keep the barrier solid but translucent when it occludes the foreground.
	var proximity := smoothstep(5.4, 7.15, p.hero.position.z)
	for item in foreground:
		var mat: StandardMaterial3D = item.material_override
		var fade := proximity if absf(item.get_parent().position.x-p.hero.position.x) < item.mesh.size.x*0.5 + 1.5 else 0.0
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if fade > 0.01 else BaseMaterial3D.TRANSPARENCY_DISABLED
		mat.albedo_color.a = 1.0 - fade*0.78
	var ball: Vector3 = p.practice_ball.position
	var aim: Vector3 = (ball - p.hero.position).slide(Vector3.UP)
	var to_pad: Vector3 = (p.pressure_pad.position - ball).slide(Vector3.UP)
	var sight := aim.normalized()
	var length := to_pad.dot(sight)
	aligned = length > 0 and (to_pad - length*sight).length() < 0.82
	aiming = p.powered and not p.circuit_latched and p.selected in [0,1] and ball.distance_to(p.hero.position) < 2.5 and aim.length() > 0.1
	for i in range(guide.size()):
		var dot := guide[i]
		dot.visible = aiming
		if aiming:
			dot.position = ball + sight*(0.55 + 0.38*i)
			dot.position.y = 0.16
			dot.material_override.albedo_color = MINT if aligned else AMBER
	var dest: Vector3 = p.terminal.position
	if p.powered:
		dest = p.pressure_pad.position if aiming else p.practice_ball.position
	if p.circuit_latched:
		dest = p.elevator.position
	if p.upper_relay:
		dest = Vector3(0,0,9.7)
	target_ring.position = Vector3(dest.x,0.042,dest.z)
	target_ring.scale = Vector3.ONE * (1.0+0.055*sin(clock*4.0))
	target_arrow.position = dest + Vector3.UP*(1.41+0.1*sin(clock*4.0))
	target_arrow.rotation.y = 0
	generator.light_color = MINT if p.powered else HOT
	lift_light.light_color = MINT if p.upper_relay else AMBER
	save_mark.visible = p.respawn != Vector3.ZERO
	if save_mark.visible:
		var on_pad: bool = is_equal_approx(p.respawn.x,p.checkpoint.position.x)
		save_mark.position = p.respawn + Vector3.UP * (0.115 if on_pad else 0.042)
	secret.visible = not p.secret_found
	for lamp in lamps:
		lamp.material_override.albedo_color = MINT if p.gate_unlocked() else HOT
	# A six-step unlit countdown works on mobile without extra light passes.
	var remaining: float = p.hazard_seconds_left()
	var charge := clampf(1.0 - remaining / p.WARNING_TIME, 0.0, 1.0)
	for i in range(danger_strips.size()):
		var lit := i < charge * danger_strips.size()
		danger_strips[i].material_override.albedo_color = DEEP if remaining <= 0 else (AMBER if lit else STEEL)
	shadow.position = Vector3(p.hero.position.x,0.014,p.hero.position.z)
	shadow.scale = Vector3.ONE * clampf(1.0-p.hero.position.y*0.21,0.5,1.0)

func advance_patrol(clock: float):
	# Move before collision checks. The leading diamond stays on the hit ring.
	var phase := clock * 1.67
	drone.position = Vector3(8.0+sin(phase)*2.35,0.52+sin(clock*4.0)*0.055,5.35)
	drone.rotation.z = -0.16 * cos(phase)
	drone_shadow.position = Vector3(drone.position.x,0.036,drone.position.z)
	patrol_tip.position = Vector3(cos(phase),0.034,absf(sin(phase))) * 0.60
	# Rock the fuse instead of turning it edge-on as the player approaches.
	secret.rotation.y = sin(clock*1.9)*0.55
	secret.position.y = 0.78+sin(clock*2.4)*0.12
