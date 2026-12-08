extends Node3D

const Asset = preload("res://art/Porkchop.glb")
const CONTACT: = 11.0 / 30.0
const KNUCKLE: = Vector3(0.655, 0.51, 0.323)
const SOLE: = Vector3( - 0.227, 0.022, 0.1)
const GAIT_STEP: = 0.72
const STRIDE_CAP: = 0.18
var model: Node3D
var animator: AnimationPlayer
var skeleton: Skeleton3D
var arm: = -1
var hand: = -1
var plant: = -1
var current: = &""
var hold: = 0.0
var staged: = false
var spot: = Vector3.ZERO
var gait_phase: = 0.0
var gait_weight: = 0.0
var anchor_side: = -1
var anchor_world: = Vector3.ZERO
var corrected_step_distance: = 0.0

func actor_model() -> PackedScene:
	return Asset

func step_bone(side: int) -> String:
	return "Leg.L" if side == 0 else "Leg.R"

func sole_rest(side: int) -> Vector3:
	return SOLE if side == 0 else Vector3( - SOLE.x, SOLE.y, SOLE.z)

func _ready() -> void :
	model = actor_model().instantiate()
	add_child(model)
	model.scale = Vector3.ONE * 0.92
	animator = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	skeleton = model.find_child("Skeleton3D", true, false) as Skeleton3D
	arm = skeleton.find_bone("Arm.R")
	hand = skeleton.find_bone("Hand.R")
	plant = skeleton.find_bone(step_bone(0))
	for clip in [&"Idle", &"Walk"]:
		animator.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	reset_pose()

func action(clip: StringName, length: float) -> void :
	staged = false
	anchor_side = -1
	if clip != &"Walk": gait_weight = 0.0
	hold = length
	current = clip
	animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	animator.speed_scale = 1.0
	animator.stop()
	animator.play(clip)
	animator.advance(0.0)

func reset_pose() -> void :
	action(&"Idle", 0.0)

func step(delta: float, speed: float, actual_distance: float) -> void :
	hold = maxf(0.0, hold - delta)
	if hold > 0.0: return
	if speed < 0.3 or actual_distance < 0.001:
		if current != &"Idle": action(&"Idle", 0.0)
		return
	if current != &"Walk":
		action(&"Walk", 0.0)
		gait_phase = 0.0
		gait_weight = 0.0
		animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	gait_weight = move_toward(gait_weight, 1.0, delta * 14.0)
	gait_phase = fposmod(gait_phase + actual_distance / (2.0 * GAIT_STEP), 1.0)
	var duration: = animator.get_animation(&"Walk").length
	animator.seek(gait_phase * duration, true)
	skeleton.force_update_all_bone_transforms()
	var support: = 0 if gait_phase < 0.5 else 1
	var step_blend: = gait_weight
	for side in range(2):
		var bone: = skeleton.find_bone(step_bone(side))
		var rest_point: = sole_rest(side)
		var phase_value: = fposmod(gait_phase + side * 0.5, 1.0)
		var stride: = GAIT_STEP / (model.scale.x * skeleton.scale.x) * 0.5
		var offset: = lerpf(stride, - stride, phase_value * 2.0) if phase_value < 0.5 else - stride * cos((phase_value - 0.5) * TAU)
		var up: = 0.0 if phase_value < 0.5 else 0.13 * pow(maxf(0.0, sin((phase_value - 0.5) * TAU)), 1.55)
		var visual_target: = rest_point + Vector3(0.0, up, offset) * step_blend
		var pos_now: = skeleton.to_local(bone_point(bone, rest_point))
		apply_sole_offset(bone, visual_target - pos_now)
		skeleton.force_update_all_bone_transforms()
	if step_blend < 0.99:
		anchor_side = -1
		return
	var leg: = skeleton.find_bone(step_bone(support))
	var rest: = sole_rest(support)
	var sole_now: = bone_point(leg, rest)
	if anchor_side != support:
		anchor_side = support
		anchor_world = sole_now
	var correction: = anchor_world - sole_now
	correction.y = 0.0
	if correction.length() > STRIDE_CAP:

		anchor_world = sole_now
		correction = Vector3.ZERO
	apply_sole_offset(leg, skeleton.global_transform.basis.inverse() * correction)
	corrected_step_distance = maxf(corrected_step_distance, correction.length())
	skeleton.force_update_all_bone_transforms()

func apply_sole_offset(bone: int, delta: Vector3) -> void :
	var parent: = skeleton.get_bone_parent(bone)
	var frame: = skeleton.get_bone_global_pose(parent).basis
	skeleton.set_bone_pose_position(bone, skeleton.get_bone_pose_position(bone) + frame.inverse() * delta)

func wind(at: Vector3) -> void :
	action(&"Smash", 0.76)
	animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	staged = true
	spot = at
	sample(0.0)

func knuckle() -> Vector3:
	return bone_point(hand, KNUCKLE)

func planted_sole() -> Vector3:
	return bone_point(plant, sole_rest(0))

func bone_point(b: int, rest_point: Vector3) -> Vector3:
	return skeleton.to_global(skeleton.get_bone_global_pose(b) * (skeleton.get_bone_global_rest(b).affine_inverse() * rest_point))

func sample(t: float) -> void :
	var dur: = animator.get_animation(&"Smash").length
	animator.seek(clampf(t, 0.0, dur), true)
	skeleton.force_update_all_bone_transforms()
	var weight: = smoothstep(0.07, CONTACT, t) if t < CONTACT else 1.0 - smoothstep(CONTACT, dur, t)
	if weight <= 0.0: return
	var p: = skeleton.get_bone_global_pose(arm)
	var current_tip: = skeleton.to_local(knuckle())
	var wanted: = skeleton.to_local(spot)
	var aim: = Quaternion((current_tip - p.origin).normalized(), (wanted - p.origin).normalized())
	var root_index: = skeleton.get_bone_parent(arm)
	var frame: = skeleton.get_bone_global_pose(root_index).basis
	var rotation: = (frame.inverse() * Basis(aim) * frame).orthonormalized().get_rotation_quaternion()
	var neutral: = skeleton.get_bone_pose_rotation(arm)
	skeleton.set_bone_pose_rotation(arm, neutral.slerp(rotation * neutral, weight * 0.96))
	skeleton.force_update_all_bone_transforms()
	var offset: = (wanted - skeleton.to_local(knuckle())).limit_length(0.13) * weight
	skeleton.set_bone_pose_position(arm, skeleton.get_bone_pose_position(arm) + frame.inverse() * offset)
	skeleton.force_update_all_bone_transforms()
