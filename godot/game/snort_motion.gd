extends RefCounted


const PULSE: = [
	[0.0, - 0.32, 0.052, - 0.39, - 0.54, 0.9], 
	[0.046, 0.41, - 0.103, 0.54, 0.37, 1.15], 
	[0.124, 0.29, - 0.072, 0.38, 0.22, 0.89], 
	[0.215, - 0.17, 0.031, - 0.24, - 0.26, 0.49], 
	[0.335, 0.063, - 0.012, 0.075, 0.09, 0.14], 
	[0.48, 0.0, 0.0, 0.0, 0.0, 0.0], 
]
const MISS: = [
	[0.0, - 0.07, 0.0, - 0.13, - 0.07, 0.16], 
	[0.09, 0.09, - 0.023, 0.22, 0.17, 0.12], 
	[0.28, 0.0, 0.0, 0.0, 0.0, 0.0], 
]
const WIN: = [
	[0.0, 0.13, - 0.064, 0.18, 0.25, 0.16], 
	[0.15, - 0.14, 0.19, - 0.16, - 0.69, 1.0], 
	[0.36, - 0.08, 0.084, - 0.11, - 0.47, 0.72], 
	[0.56, 0.08, - 0.04, 0.12, 0.12, 0.18], 
	[0.86, 0.0, 0.0, 0.0, 0.0, 0.0], 
]
var rig: Dictionary
var feet_rest: Array[Vector3] = []
var phase: = 0.0
var clock: = 0.0
var blend: = 0.0
var pose_time: = 3.0
var pose: Array = PULSE

func _init(value: Dictionary) -> void :
	rig = value
	for foot in rig.feet:
		feet_rest.append(foot.position)

func reset() -> void :
	phase = 0.0
	clock = 0.0
	blend = 0.0
	pose_time = 3.0
	advance(0.0, 0.0, true)

func play(cue: String) -> void :
	pose = WIN if cue == "clear" else (MISS if cue == "miss" else PULSE)
	pose_time = 0.0

func weight(column: int) -> float:
	for i in range(1, pose.size()):
		if pose_time <= pose[i][0]:
			var t: = smoothstep(0.0, 1.0, inverse_lerp(pose[i - 1][0], pose[i][0], pose_time))
			return lerpf(pose[i - 1][column], pose[i][column], t)
	return 0.0

func advance(delta: float, distance: float, reduced: bool) -> void :
	clock += delta
	var activity: = clampf(distance / maxf(delta * 4.9, 0.0001), 0.0, 1.0)
	blend = lerpf(blend, activity, 1.0 - exp( - delta * 19))
	phase = fposmod(phase + distance / 0.96, 1.0)
	var power: = 0.44 if reduced else 1.0
	var gait: = sin(phase * TAU) * blend
	rig.torso.rotation = Vector3(0.09 * blend + weight(1) * power, 0.0, gait * 0.074)
	rig.torso.position.y = absf(gait) * 0.042 + weight(2) * power + sin(clock * 3.2) * 0.012 * (1.0 - blend)
	rig.head.rotation = Vector3( - 0.056 * blend - gait * 0.064 + weight(3) * power, 0.0, - gait * 0.077)
	for i in range(rig.feet.size()):

		var t: = fposmod(phase + (0.5 if i == 1 or i == 2 else 0.0), 1.0)
		var foot: MeshInstance3D = rig.feet[i]
		var step: = lerpf(0.242, - 0.242, t / 0.54) if t < 0.54 else lerpf( - 0.242, 0.242, smoothstep(0.54, 1.0, t))
		var lift: = sin(PI * clampf((t - 0.54) / 0.46, 0.0, 1.0)) * 0.165
		foot.position = feet_rest[i] + Vector3(0.0, lift, step) * blend
		foot.rotation.x = - 0.16 * step * blend
	for i in range(rig.arms.size()):
		var side: = float(i * 2 - 1)
		rig.arms[i].rotation.x = gait * side * 0.57 + weight(4) * power
		rig.arms[i].rotation.z = side * (0.085 + weight(5) * power)
		rig.arms[i].position.x = side * 0.32
		rig.arms[i].position.z = 0.1 + maxf(0.0, weight(4)) * 0.1 * power
		rig.arms[i].scale.y = 1.0 + weight(5) * 0.28 * power
	for i in range(rig.crest.size()):
		rig.crest[i].rotation.x = - 0.42 + 0.12 * gait + i * 0.009 * weight(3) * power
	var blink: = fposmod(clock + 1.32, 3.38)
	for eye in rig.eyes:
		eye.scale.y = 1.0 - 0.88 * sin(blink * PI / 0.13) if blink < 0.13 else 1.0
	pose_time += delta
