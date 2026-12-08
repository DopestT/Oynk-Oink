extends Node


enum Beat{READY, BEAN, CASCADE, REVEAL, CLEAR}

const WIDE: = 19.8
const PLAY: = 14.6
const CAMERA_HOME: = Vector3(0, 12.4, 15)
const PHONE_PLAY: = 16.1
const PHONE_FOLLOW_MIN: = 15.7
const PHONE_HEADROOM: = 0.77
const GOLD: = Color("#ffcd81")
const MINT: = Color("#8ef5d9")
const NAVY: = Color("#182237")

var beat: = Beat.READY
var motion: = true
var age: = 0.0
var landing: = Vector3.ZERO
var last_count: = 0
var camera: Camera3D
var fx: Node3D
var label: Label
var panel: PanelContainer
var voice: AudioStreamPlayer
var chimes: Array[AudioStreamWAV] = []
var camera_button: Button
var compact: = false

func setup(cam: Camera3D, effects: Node3D, parent: VBoxContainer, theme_sounds: Array[AudioStreamWAV], compact_hud: = false) -> void :
	camera = cam
	compact = compact_hud
	fx = effects
	chimes = theme_sounds
	voice = AudioStreamPlayer.new()
	voice.max_polyphony = 5
	voice.volume_db = -16
	add_child(voice)
	var row: = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	parent.move_child(row, 2)
	camera_button = Button.new()
	camera_button.text = "Camera: Follow"
	camera_button.tooltip_text = "Switch to a fixed wide view. Puzzle and controls stay the same."
	camera_button.toggle_mode = true
	camera_button.set_pressed_no_signal(true)
	camera_button.focus_mode = Control.FOCUS_NONE
	camera_button.custom_minimum_size.y = 40
	camera_button.toggled.connect(set_motion)
	row.add_child(camera_button)
	panel = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: = StyleBoxFlat.new()
	style.bg_color = Color(NAVY, 0.92)
	style.border_color = Color(GOLD, 0.65)
	style.set_border_width_all(1)
	style.set_corner_radius_all(7)
	style.content_margin_left = 13
	style.content_margin_right = 13
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	panel.add_theme_stylebox_override("panel", style)
	row.add_child(panel)
	label = Label.new()
	label.add_theme_font_size_override("font_size", 20)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(label)
	reset()

func set_motion(enabled: bool) -> void :
	motion = enabled
	camera_button.text = "Camera: Follow" if motion else "Camera: Fixed"
	if not motion:
		camera.h_offset = 0.0
		camera.v_offset = PHONE_HEADROOM if compact else 0.42
		camera.position = CAMERA_HOME
		camera.size = WIDE
		camera.look_at(Vector3.ZERO)

func change(next: Beat, cue: String, tint: = GOLD) -> void :
	beat = next
	age = 0.0
	label.text = cue
	label.add_theme_color_override("font_color", tint)
	panel.visible = not cue.is_empty()

func reset() -> void :
	last_count = 0
	landing = Vector3.ZERO
	change(Beat.READY, "")
	camera.position = CAMERA_HOME
	camera.size = (PHONE_PLAY if compact else PLAY) if motion else WIDE
	camera.v_offset = PHONE_HEADROOM if compact else 0.42
	camera.look_at(Vector3.ZERO)
	voice.stop()

func launch(at: Vector3) -> void :
	landing = at
	change(Beat.BEAN, "BEAN IN MOTION")

func tile_fell(at: Vector3, count: int) -> void :
	landing = at
	last_count = count
	change(Beat.CASCADE, "CHAIN  %d / 7" % count)
	fx.fire(at, 4, 1.05)
	voice.stream = chimes[count - 1]
	voice.play()

func reveal(at: Vector3) -> void :
	landing = at
	change(Beat.REVEAL, "CORE REVEALED", MINT)

func celebrate(at: Vector3, kicks: int) -> void :
	landing = at
	change(Beat.CLEAR, "ONE-KICK CLEAR" if kicks == 1 else "CORE RECOVERED", MINT)
	fx.fire(at, 28, 2.05, true)

func tick(delta: float, bean_at: Vector3, actor_at: Vector3, bean_returned: bool) -> void :
	age += delta
	var framing: = CAMERA_HOME
	var zoom: = PHONE_PLAY if compact else PLAY
	match beat:
		Beat.BEAN, Beat.CASCADE:
			if bean_returned:
				change(Beat.READY, "")
			elif age < 1.15:
				var subject: = bean_at if beat == Beat.BEAN else landing
				framing.x = clampf(subject.x * 0.64 + actor_at.x * 0.12, -3.0, 2.0)
				framing.y = 11.8
				zoom = 11.65
		Beat.REVEAL:
			if age < 0.95:
				framing.x = 3.15
				framing.y = 11.55
				zoom = 11.5
		Beat.CLEAR:
			if age < 1.4:
				framing.x = 4.25
				framing.y = 11.05
				zoom = 9.45
	if motion:
		if compact:
			zoom = maxf(zoom, PHONE_FOLLOW_MIN)


			framing.x = clampf(framing.x, -2.0, 2.05)
		var ease: = 1.0 - exp(-5.0 * delta)
		camera.position = camera.position.lerp(framing, ease)
		camera.look_at(Vector3(camera.position.x, 0, 0))
		camera.size = lerpf(camera.size, zoom, ease)
