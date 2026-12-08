extends Node3D

enum Cue{IDLE, WATCH, CHEER, MISS}
var cue: = Cue.IDLE
var elapsed: = 0.0
var time_left: = 0.0
var phase: = 0.0
var rest_y: = 0.0
var rest_angle: = 0.0
var target_angle: = 0.0
var head: Node3D
var pose: Node3D
var arms: Array[Node3D] = []
var palette: Node3D
var barista: = false
var seated: = false

func build(kit: Node3D, index: int, apron: bool, sit: bool) -> void :
	palette = kit
	barista = apron
	seated = sit
	phase = float(index) * 1.69
	rest_y = position.y
	rest_angle = [0.2, - 0.3, - 0.31, 0.24][index]
	target_angle = rest_angle
	rotation.y = rest_angle
	var skin: Color = [Color("#dd8d83"), Color("#f0a57f"), Color("#ba787c"), Color("#efb4a7")][index]
	var nose: = skin.darkened(0.2)
	var outfit: Color = [Color("#378b80"), Color("#b06c45"), Color("#516582"), Color("#845a86")][index]
	var ink: = Color("#432d3d")
	var cream: = Color("#fae0c7")
	pose = Node3D.new()
	add_child(pose)
	palette.round_piece(Vector3(0, 0.45, 0), Vector3(0.54, 0.61, 0.46), outfit, pose)
	palette.round_piece(Vector3(0, 0.44, 0.207), Vector3(0.38, 0.41, 0.09), outfit.lightened(0.16), pose)
	head = Node3D.new()
	pose.add_child(head)
	head.position = Vector3(0, 0.8, 0)
	palette.round_piece(Vector3(0, 0.09, 0), Vector3(0.59, 0.55, 0.52), skin, head)
	palette.round_piece(Vector3(0, 0, 0.263), Vector3(0.32, 0.198, 0.178), nose, head)
	for side in [-1, 1]:
		var signf: = float(side)
		var ear: MeshInstance3D = palette.round_piece(Vector3(0.225 * signf, 0.325, - 0.018), Vector3(0.19, 0.25, 0.147), skin, head)
		ear.rotation.z = - 0.49 * signf
		var inside: MeshInstance3D = palette.round_piece(Vector3(0.26 * signf, 0.325, 0.041), Vector3(0.096, 0.158, 0.027), nose, head)
		inside.rotation.z = - 0.49 * signf
		palette.round_piece(Vector3(0.063 * signf, 0.021, 0.346), Vector3(0.061, 0.063, 0.023), ink, head)
		palette.round_piece(Vector3(0.128 * signf, 0.149, 0.23), Vector3(0.111, 0.118, 0.048), cream, head)
		palette.round_piece(Vector3(0.128 * signf, 0.143, 0.252), Vector3(0.057, 0.066, 0.024), ink, head)
		palette.round_piece(Vector3(0.128 * signf - 0.01, 0.157, 0.266), Vector3(0.018, 0.018, 0.01), Color.WHITE, head)
		palette.round_piece(Vector3(0.139 * signf, 0.093, 0.098), Vector3(0.21, 0.17, 0.27), ink, pose)
		var arm: = Node3D.new()
		pose.add_child(arm)
		arm.position = Vector3(0.234 * signf, 0.57, 0.016)
		palette.round_piece(Vector3(0.035 * signf, - 0.084, 0.074), Vector3(0.19, 0.29, 0.185), outfit, arm)
		palette.round_piece(Vector3(0.06 * signf, - 0.178, 0.143), Vector3(0.132, 0.149, 0.132), skin, arm)
		arms.append(arm)
	if barista:
		palette.box(Vector3(0, 0.485, 0.256), Vector3(0.209, 0.29, 0.022), cream, pose)
		palette.cylinder(Vector3(0, 0.353, - 0.027), 0.197, 0.064, cream, head)
		palette.round_piece(Vector3(0, 0.41, - 0.023), Vector3(0.4, 0.182, 0.34), cream, head)
	elif index == 1:
		for side in [-1, 1]:
			var rims: MeshInstance3D = palette.ring(Vector3(float(side) * 0.13, 0.151, 0.257), 0.081, ink, head, 0.25)
			rims.rotation.x = PI / 2
		palette.box(Vector3(0, 0.154, 0.264), Vector3(0.09, 0.024, 0.022), ink, head)
		palette.box(Vector3(0, 0.669, 0.216), Vector3(0.27, 0.091, 0.053), Color("#ef8d58"), pose)
	elif index == 2:
		palette.cylinder(Vector3(0, 0.357, - 0.011), 0.211, 0.058, ink, head)
		palette.round_piece(Vector3(0.018, 0.389, - 0.028), Vector3(0.394, 0.183, 0.32), outfit, head)
	elif index == 3:
		palette.round_piece(Vector3(0, 0.33, - 0.08), Vector3(0.39, 0.21, 0.36), Color("#8c4b4a"), head)
		palette.round_piece(Vector3( - 0.22, 0.389, - 0.075), Vector3(0.195, 0.19, 0.19), Color("#8c4b4a"), head)
	pose.scale.y = 0.83 if seated else 1.0

func face(at: Vector3) -> void :
	var ray: = at - global_position
	target_angle = clampf(atan2(ray.x, ray.z), -1.16, 1.16)

func react(next: Cue, at: Vector3) -> void :
	cue = next
	time_left = 0.85 if cue == Cue.MISS else (2.4 if cue == Cue.WATCH else 2.1)
	face(at)

func reset() -> void :
	cue = Cue.IDLE
	time_left = 0.0
	target_angle = rest_angle
	if head:
		head.rotation = Vector3.ZERO
	if pose:
		pose.position.y = 0.0

func animate(delta: float) -> void :
	elapsed += delta
	time_left -= delta
	if time_left <= 0.0:
		cue = Cue.IDLE
		target_angle = rest_angle
	var beat: = elapsed + phase
	var gaze: = (0.17 * sin(beat * 1.23) + rest_angle) if cue == Cue.IDLE else target_angle
	var blend: = 1.0 - exp( - delta * 9.0)
	head.rotation.y = lerp_angle(head.rotation.y, gaze - rest_angle, blend)
	var nod: = cos(beat * 1.9) * 0.043 if cue == Cue.IDLE else - 0.16
	if cue == Cue.MISS:
		nod = 0.39 * sin(clampf(time_left / 0.85, 0, 1) * PI)
	head.rotation.x = lerpf(head.rotation.x, nod, blend)
	var bounce: = maxf(0.0, sin(beat * 9.0)) * maxf(0.0, 1.0 - absf(time_left - 1.65) * 0.57) * 0.115 if cue == Cue.CHEER else 0.0
	pose.position.y = lerpf(pose.position.y, bounce + sin(beat * 2.6) * 0.012, blend)
	for i in range(arms.size()):
		var swing: = - 0.16 + sin(beat * 3.1 + float(i) * 0.6) * (0.21 if barista else 0.11)
		if cue == Cue.WATCH:
			swing = - 0.56 if i == 1 and not seated else - 0.34
		elif cue == Cue.MISS:
			swing = - 0.45
		elif cue == Cue.CHEER:
			swing = -1.64 + cos(beat * 10.1 + float(i)) * 0.29
		arms[i].rotation.x = lerp_angle(arms[i].rotation.x, swing, blend)
		arms[i].rotation.z = (0.22 if i == 0 else - 0.22) if cue != Cue.CHEER else (0.43 if i == 0 else - 0.43)
