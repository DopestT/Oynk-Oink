extends Node3D

const Model = preload("res://art/Penny.glb")
var clips: AnimationPlayer
var rig: Node3D
var skel: Skeleton3D
var current: = &""
var hold: = 0.0

func _ready() -> void :
	rig = Model.instantiate()
	add_child(rig)
	rig.name = "WorkshopInventor"
	rig.scale = Vector3.ONE * 0.91
	clips = rig.find_child("AnimationPlayer", true, false) as AnimationPlayer
	skel = rig.find_child("Skeleton3D", true, false) as Skeleton3D
	for loop in [&"Idle", &"Walk"]:
		clips.get_animation(loop).loop_mode = Animation.LOOP_LINEAR
	reset_pose()

func action(clip: StringName, duration: float, skip: = 0.0) -> void :
	hold = duration
	current = clip
	clips.speed_scale = 1.0
	clips.stop()
	clips.play(clip)
	clips.seek(skip, true)

func reset_pose() -> void :
	staged_shot = false
	clips.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	hold = 0.0
	current = &"Idle"
	clips.speed_scale = 1.0
	clips.stop()
	clips.play(current)
	clips.advance(0.0)

func tick(delta: float, run_speed: float) -> void :
	hold = maxf(0, hold - delta)
	if hold > 0:
		return
	var desired: = &"Walk" if run_speed > 0.32 else &"Idle"
	if desired != current:
		current = desired
		clips.play(current, 0.075)
	clips.speed_scale = clampf(run_speed * 0.53, 0.8, 2.62) if desired == &"Walk" else 1.0


const CONTACT_FRAME: = 8.0 / 30.0
const REST_TOE: = Vector3(0.194, 0.104, 0.267)
const REST_SUPPORT: = Vector3( - 0.194, 0.022, 0.1)
var contact_leg: = -1
var support_leg: = -1
var align_world: = Vector3.ZERO
var staged_shot: = false

func begin_contact_pose(target: Vector3, heading: Vector3, radius: float) -> void :
	contact_leg = skel.find_bone("Leg.R")
	support_leg = skel.find_bone("Leg.L")
	action(&"Kick", 0.64)
	staged_shot = true
	clips.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	clips.seek(CONTACT_FRAME, true)
	skel.force_update_all_bone_transforms()
	var toe: = kick_tip()
	var below: = clampf(toe.y - target.y, - radius * 0.82, radius * 0.82)
	var rear: = target - heading * sqrt(radius * radius - below * below) + Vector3.UP * below
	align_world = (rear - toe).limit_length(0.3)
	clips.seek(0.0, true)

func sample_contact_pose(t: float) -> void :
	var dur: = clips.get_animation(&"Kick").length
	clips.seek(clampf(t, 0.0, dur), true)
	skel.force_update_all_bone_transforms()
	var weight: = smoothstep(0.0, CONTACT_FRAME, t) if t < CONTACT_FRAME else 1.0 - smoothstep(CONTACT_FRAME, dur, t)
	var parent: = skel.get_bone_parent(contact_leg)
	var world_parent: = skel.global_transform.basis * skel.get_bone_global_pose(parent).basis
	var p: = skel.get_bone_pose_position(contact_leg)
	skel.set_bone_pose_position(contact_leg, p + world_parent.inverse() * align_world * weight)
	skel.force_update_all_bone_transforms()

func kick_tip() -> Vector3:
	return skel.to_global(skel.get_bone_global_pose(contact_leg) * (skel.get_bone_global_rest(contact_leg).affine_inverse() * REST_TOE))

func planted_sole() -> Vector3:
	return skel.to_global(skel.get_bone_global_pose(support_leg) * (skel.get_bone_global_rest(support_leg).affine_inverse() * REST_SUPPORT))

func end_contact_pose() -> void :
	if not staged_shot: return
	staged_shot = false
	clips.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	reset_pose()
