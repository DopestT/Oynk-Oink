extends "res://game/coffee.gd"

const CONTACT: = 9.0 / 24.0
const RADIUS: = 0.35

const RIG_ORIGIN: = Vector3(0, - 0.58, 0)
const SUPPORT_REST: = Vector3( - 0.276, 0.022, 0.084)
const TOE_REACH_SHARE: = 0.53
const MAX_ALIGNMENT: = 0.67
const ShowFX = preload("res://game/show_fx.gd")
var actor: Node3D
var animator: AnimationPlayer
var skeleton: Skeleton3D
var toe: = -1
var support_leg: = -1
var swing_leg: = -1
var support_local: = Vector3.ZERO
var support_world: = Vector3.ZERO
var support_player_origin: = Vector3.ZERO
var pending: = false
var winding: = false
var fired: = false
var kick_direction: = Vector3.ZERO
var kick_body: RigidBody3D
var alignment: = Vector3.ZERO
var sampled_contact: = -1.0
var contact_gap: = -1.0
var fx: = ShowFX.new()
var revealed: = false
var celebrated: = false
const CoffeeShow = preload("res://game/coffee_show.gd")
var director: Node
const KickImpact = preload("res://game/kick_impact.gd")
const POSE_HOLD: = 0.046
var impact: Node3D
var recovery_clock: = 0.0
const Cafe = preload("res://game/cafe_set.gd")
var cafe: Node3D
const Readout = preload("res://game/coffee_readout.gd")
var readout: Node3D
const BUILD: = "0.11.1"
var seen_returns: = 0

func make_room_decor() -> void :
	cafe = Cafe.new()
	cafe.name = "CoffeeDressing"
	add_child(cafe)

func make_room() -> void :
	super.make_room()
	readout = Readout.new()
	readout.name = "CoffeeReadout"
	add_child(readout)
	readout.build()
	for cup in cups:
		cafe.trim_cup(cup)

	for child in get_children():
		if child is WorldEnvironment:
			child.environment.background_color = Color("#372a38")
			child.environment.ambient_light_color = Color("#e9d1e1")
			child.environment.ambient_light_energy = 0.4
		elif child is DirectionalLight3D:
			child.rotation_degrees = Vector3(-58, -25, 0)
			child.light_color = Color("#ffead0")
			child.light_energy = 0.75

const Workshop = preload("res://game/bean_workshop.gd")
var workshop: CanvasLayer
var workshop_button: Button

func make_ui() -> void :
	super.make_ui()
	for label in [hud.get_child(0), score, status]:
		label.add_theme_color_override("font_outline_color", Color("#281d2e"))
		label.add_theme_constant_override("outline_size", 7)
	workshop = Workshop.new()
	workshop.persist = not "--test" in OS.get_cmdline_user_args()
	workshop.phone_mode = phone_hud()
	add_child(workshop)
	workshop.selection_changed.connect(paint_bean)
	workshop_button = Button.new()
	workshop_button.text = "Bean Workshop"
	workshop_button.custom_minimum_size = Vector2(144, 54)
	workshop_button.focus_mode = Control.FOCUS_NONE
	workshop_button.tooltip_text = "Optional finishes. No gameplay boosts."
	workshop_button.pressed.connect(workshop.open)
	workshop_button.hide()
	actions.add_child(workshop_button)
	actions.move_child(workshop_button, 4)
	if phone_hud():
		setup_phone_hud()

func phone_hud() -> bool:
	return OS.has_feature("coffee_playtest") or "--test-phone-hud" in OS.get_cmdline_user_args()

func setup_phone_hud() -> void :
	var title: = hud.get_child(0) as Label
	title.text = "COFFEE CATASTROPHE"
	title.add_theme_font_size_override("font_size", 38)
	title.modulate = Color("#ffe7b9")
	score.add_theme_font_size_override("font_size", 31)
	status.add_theme_font_size_override("font_size", 29)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	actions.add_theme_constant_override("separation", 11)
	kick_button.text = "KICK"
	next_button.text = "Next level"
	workshop_button.text = "Workshop"
	for control in actions.get_children():
		if control is Button:
			if control.text == "Retry  [R]":
				control.text = "Retry"
			elif control.text == "Replay story":
				control.text = "Story"
			fit_touch_button(control, control == kick_button)
		elif control is Label:
			control.hide()
	var air: = Control.new()
	air.name = "ThumbSpacing"
	air.mouse_filter = Control.MOUSE_FILTER_IGNORE
	air.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(air)
	actions.move_child(kick_button, actions.get_child_count() - 1)

func move_camera_toggle() -> void :
	var b: Button = director.camera_button
	b.reparent(actions, false)
	actions.move_child(b, kick_button.get_index() - 1)
	fit_touch_button(b, false)
	b.custom_minimum_size.x = 182

func fit_touch_button(b: Button, primary: bool) -> void :
	b.custom_minimum_size = Vector2(233, 112) if primary else Vector2(140, 112)
	b.add_theme_font_size_override("font_size", 35 if primary else 28)
	b.add_theme_color_override("font_color", Color("#3a231d") if primary else Color("#fff4e2"))
	b.add_theme_color_override("font_hover_color", Color("#3a231d") if primary else Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color("#3a231d") if primary else Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color("#e2ccd0"))
	var colors: = {
		"normal": Color("#ffd285") if primary else Color("#3c2d42"), 
		"hover": Color("#ffe8b0") if primary else Color("#57425b"), 
		"pressed": Color("#e8a854") if primary else Color("#694f67"), 
		"disabled": Color("#443540")
	}
	for key in colors:
		var plate: = StyleBoxFlat.new()
		plate.bg_color = colors[key]
		plate.border_color = Color("#6e543c") if primary else Color("#846675")
		plate.set_border_width_all(2)
		plate.set_corner_radius_all(20)
		plate.content_margin_left = 15
		plate.content_margin_right = 15
		b.add_theme_stylebox_override(key, plate)

func update_hud() -> void :
	super.update_hud()
	workshop.sync_clear(progress.cleared or complete or workshop.earned)
	workshop_button.visible = workshop.earned
	if phone_hud():
		var best: = "   /   BEST %d" % progress.best if progress.best > 0 else ""
		score.text = "%d/7 FELL   /   %d KICKS   /   %d/3 CUPS%s" % [toppled.count(true), kicks, cups_scored.count(true), best]

func spawn_ball() -> void :
	super.spawn_ball()
	if is_instance_valid(workshop):
		paint_bean(workshop.selected)

func paint_bean(finish: String) -> void :
	if not is_instance_valid(ball):
		return
	var shell: = ball.get_node_or_null("BeanShell") as MeshInstance3D
	var glint: = ball.get_node_or_null("BeanGlint") as MeshInstance3D
	if shell != null and glint != null:
		(shell.material_override as StandardMaterial3D).albedo_color = Workshop.MAIN.get(finish, Workshop.MAIN[Workshop.CLASSIC])
		(glint.material_override as StandardMaterial3D).albedo_color = Workshop.GLEAM.get(finish, Workshop.GLEAM[Workshop.CLASSIC])

func _unhandled_input(event: InputEvent) -> void :
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		for control in actions.get_children():
			if control is Button and control.is_visible_in_tree() and control.get_global_rect().has_point(event.position):
				return
		if is_instance_valid(director) and director.camera_button.get_global_rect().has_point(event.position):
			return
	super._unhandled_input(event)

func make_audio() -> void :
	super.make_audio()
	if is_instance_valid(animator):
		director = CoffeeShow.new()
		add_child(director)
		var notes: Array[AudioStreamWAV] = []
		for pitch in [260.0, 293.0, 329.0, 392.0, 436.0, 493.0, 587.0]:
			notes.append(tone(pitch, 0.115, 2.09))
		director.setup(camera, fx, hud, notes, phone_hud())
		if phone_hud():
			move_camera_toggle()
			director.label.add_theme_font_size_override("font_size", 28)
		impact = KickImpact.new()
		add_child(impact)
		impact.setup(camera)

func domino_fell(spot: Vector3, count: int, index: int) -> void :
	readout.fall(index)
	if is_instance_valid(director):
		director.tile_fell(spot, count)
	cafe.follow_chain(spot)

func make_player() -> void :
	super.make_player()
	var rig_scene: = load("res://art/Oynk.glb") as PackedScene
	if rig_scene == null:
		push_error("Oynk’s GLB was not imported. Run the editor import before playing.")
		return
	var candidate: = rig_scene.instantiate() as Node3D
	pig.add_child(candidate)
	var animations: = candidate.find_children("*", "AnimationPlayer", true, false)
	var skeletons: = candidate.find_children("*", "Skeleton3D", true, false)
	if animations.size() != 1 or skeletons.size() != 1:
		candidate.queue_free()
		push_error("Oynk visual needs exactly one animation player and skeleton.")
		return
	var ap: = animations[0] as AnimationPlayer
	var sk: = skeletons[0] as Skeleton3D
	var marker: = sk.find_bone("ToeContact")
	if marker < 0 or sk.find_bone("LegLeft") < 0 or sk.find_bone("LegRight") < 0 or not ap.has_animation("Idle") or not ap.has_animation("Walk") or not ap.has_animation("Kick"):
		candidate.queue_free()
		push_error("Oynk visual is missing required clips or the toe contact marker.")
		return
	for child in pig.get_children():
		if child != candidate:
			pig.remove_child(child)
			child.queue_free()
	hooves.clear()
	actor = candidate
	animator = ap
	skeleton = sk
	toe = marker
	support_leg = sk.find_bone("LegLeft")
	swing_leg = sk.find_bone("LegRight")
	support_local = sk.get_bone_global_rest(support_leg).affine_inverse() * SUPPORT_REST
	actor.position = RIG_ORIGIN
	actor.scale = Vector3.ONE * 0.93
	animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	animator.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
	animator.get_animation("Walk").loop_mode = Animation.LOOP_LINEAR
	animator.get_animation("Kick").loop_mode = Animation.LOOP_NONE
	add_child(fx)

func restart() -> void :
	readout.reset()
	seen_returns = 0
	if is_instance_valid(animator):
		celebrated = false
		pending = false
		winding = false
		fired = false
		revealed = false
		kick_body = null
		sampled_contact = -1.0
		contact_gap = -1.0
		actor.position = RIG_ORIGIN
		fx.reset()
		animator.play("Idle")
		animator.advance(0)
	super.restart()
	pig.rotation.y = 0.98
	cafe.reset_cast()
	if is_instance_valid(director):
		director.reset()
		impact.reset()
		recovery_clock = 0.0

func advance_player(delta: float) -> void :
	if pending:
		player.velocity = Vector3.ZERO
		return
	super.advance_player(delta)

	if is_instance_valid(animator):
		pig.position.y = 0.0

func kick_rejection_hint(_reason: StringName) -> String:
	return "Stand near the resting bean and kick from the angle you want."

func kick() -> void :
	if not is_instance_valid(animator):
		super.kick()
		return
	if complete or unlocked or winding:
		return
	var direction: = ball.position - player.position
	direction.y = 0
	var distance: = direction.length()
	if distance > 1.46:
		status.text = kick_rejection_hint(&"too_far")
		return
	if distance < 0.22:
		status.text = kick_rejection_hint(&"too_close")
		return
	if ball.linear_velocity.length() > 1.4:
		status.text = kick_rejection_hint(&"moving")
		return
	pending = true
	winding = true
	fired = false
	kick_body = ball
	kick_direction = direction.normalized()
	kicks += 1
	ball_return = 0.0
	has_goal = false


	pig.rotation.y = atan2(kick_direction.x, kick_direction.z)
	pig.position.y = 0.0
	actor.position = RIG_ORIGIN
	animator.play("Kick", 0.0)
	animator.seek(CONTACT, true)
	skeleton.force_update_all_bone_transforms()
	var fore: = toe_world()
	var rear: = ball.position - kick_direction * RADIUS
	var lift: = clampf(rear.y - fore.y, - 0.27, 0.22)
	var local_motion: = pig.global_transform.basis.inverse() * (Vector3(rear.x, fore.y + lift, rear.z) - fore)
	alignment = local_motion.limit_length(MAX_ALIGNMENT)
	animator.seek(0.0, true)
	skeleton.force_update_all_bone_transforms()
	support_world = skeleton.to_global(SUPPORT_REST)
	support_player_origin = player.global_position
	pose_kick(0.0)
	readout.wind(ball.position, kick_direction)
	status.text = "Wind up…"

func toe_world() -> Vector3:
	return skeleton.to_global(skeleton.get_bone_global_pose(toe).origin)

func pose_kick(amount: float) -> void :


	var shift: = alignment * amount
	actor.position = RIG_ORIGIN + shift * (1.0 - TOE_REACH_SHARE)
	skeleton.force_update_all_bone_transforms()
	var pose: = skeleton.get_bone_global_pose(swing_leg)
	pose.origin += skeleton.global_transform.basis.inverse() * (pig.global_transform.basis * (shift * TOE_REACH_SHARE))
	skeleton.set_bone_global_pose(swing_leg, pose)
	pose = skeleton.get_bone_global_pose(support_leg)
	var sole_target: = support_world
	if fired:


		var travel: = player.global_position - support_player_origin
		travel.y = 0.0
		sole_target += travel * smoothstep(0.045, 0.26, travel.length())
	pose.origin = skeleton.to_local(sole_target) - pose.basis * support_local
	skeleton.set_bone_global_pose(support_leg, pose)
	skeleton.force_update_all_bone_transforms()

func _physics_process(delta: float) -> void :
	var old_ball: = ball
	super._physics_process(delta)
	if not is_instance_valid(animator):
		return
	fx.tick(delta)
	step_oynk_animation(delta)
	if unlocked and not revealed:
		revealed = true
		fx.fire(CORE_SPOT, 24, 2.0, true)
		director.reveal(CORE_SPOT)
		if not coffee_map_awards_core():
			director.label.text = "DELIVERY DOOR OPEN"
		cafe.cheer(CORE_SPOT, false)
	if complete and not celebrated:
		celebrated = true
		director.celebrate(CORE_SPOT, kicks)
		if not coffee_map_awards_core():
			director.label.text = "DELIVERY COMPLETE"
		cafe.cheer(CORE_SPOT, true)
	var returned: = old_ball != ball and kicks > 0
	director.tick(delta, ball.position, player.position, returned)
	if returned:
		seen_returns += 1
		cafe.react_miss(old_ball.position)
		status.text = "Bean returned. Try another angle." if phone_hud() else "Bean returned. Try another angle, or press R to retry."
	impact.tick(delta if not is_zero_approx(impact.age) else delta * 0.5, director.motion)

func step_oynk_animation(delta: float) -> void :
	kick_button.disabled = kick_button.disabled or winding
	if winding:
		var before: = animator.current_animation_position


		if not fired and before + delta >= CONTACT - 1e-06:
			animator.seek(CONTACT, true)
			pose_kick(1.0)
			fire_contact()
			var remain: = maxf(0.0, delta - (CONTACT - before))
			advance_recovery(remain)
		elif fired:
			advance_recovery(delta)
		else:
			animator.advance(delta)
		if winding:
			var t: = animator.current_animation_position
			var recovery: = maxf(0.05, animator.get_animation("Kick").length - CONTACT)
			var blend: = smoothstep(0.0, CONTACT, t) if t < CONTACT else 1.0 - smoothstep(CONTACT, CONTACT + recovery, t)


			animator.seek(t, true)
			pose_kick(blend)
			if not animator.is_playing():
				winding = false
				pending = false
				actor.position = RIG_ORIGIN
	else:
		var next: = "Walk" if player.velocity.length() > 0.18 else "Idle"
		if animator.current_animation != next:
			animator.play(next, 0.08)
		var speed: = player.get_real_velocity().length()
		animator.advance(delta * clampf(speed * 0.41, 0.85, 2.0) if next == "Walk" else delta)

func advance_recovery(delta: float) -> void :


	recovery_clock += delta
	var duration: = animator.get_animation("Kick").length - CONTACT
	var hold: = minf(POSE_HOLD, duration * 0.25)
	var target: = CONTACT + duration * clampf((recovery_clock - hold) / (duration - hold), 0.0, 1.0)
	var step: = target - animator.current_animation_position
	if recovery_clock >= duration - 1e-06:
		animator.advance(maxf(0.0, step) + 1e-05)
	elif step > 0.0:
		animator.advance(step)

func fire_contact() -> void :
	fired = true
	readout.contact()
	pending = false
	if not is_instance_valid(kick_body) or kick_body != ball:
		return
	sampled_contact = animator.current_animation_position
	contact_gap = absf(toe_world().distance_to(ball.position) - RADIUS)
	recovery_clock = 0.0
	var contact_point: = ball.position - kick_direction * RADIUS
	ball.apply_central_impulse(kick_direction * 16.0)
	return_pending = true
	ball_return = 0.0
	fx.fire(ball.position, 12, 1.52, true)
	director.launch(ball.position)
	status.text = "Chain in motion."
	impact.hit(contact_point, kick_direction)
	cafe.watch_strike(ball.position)

func _ready() -> void :
	super._ready()
	if OS.has_feature("web"):

		await RenderingServer.frame_post_draw
		JavaScriptBridge.eval("window.oinkSceneReady && window.oinkSceneReady('" + BUILD + "')")

func add_stage_actions() -> void :
	super.add_stage_actions()
	var replay_intro: = Button.new()
	replay_intro.text = "Replay story"
	replay_intro.focus_mode = Control.FOCUS_NONE
	replay_intro.custom_minimum_size = Vector2(108, 54)
	replay_intro.pressed.connect( func(): get_tree().change_scene_to_file("res://intro/opening.tscn"))
	actions.add_child(replay_intro)
	actions.move_child(replay_intro, 2)

func coffee_map_awards_core() -> bool:
	return true
