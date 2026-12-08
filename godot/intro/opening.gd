extends Control
const Start = preload("res://intro/start.gd")
const MOVIE: = "res://intro/opening.ogv"
const POSTER: = "res://intro/opening_poster.png"
var video: VideoStreamPlayer
var skip_button: Button
var handed_off: = false
var watchdog: Timer

func _ready() -> void :
	process_mode = Node.PROCESS_MODE_ALWAYS
	var bg: = ColorRect.new()
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#171a32")
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var safe: = AspectRatioContainer.new()
	add_child(safe)
	safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	safe.ratio = 16.0 / 9.0
	safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var stack: = Control.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	safe.add_child(stack)
	var poster: = TextureRect.new()
	stack.add_child(poster)
	poster.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	poster.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	poster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	poster.texture = load(POSTER) as Texture2D
	video = VideoStreamPlayer.new()
	stack.add_child(video)
	video.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	video.expand = true
	video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	video.stream = load(MOVIE) as VideoStream
	video.finished.connect(enter_game)

	watchdog = Timer.new()
	watchdog.one_shot = true
	watchdog.wait_time = 27.0
	watchdog.timeout.connect(enter_game)
	add_child(watchdog)

	skip_button = Button.new()
	add_child(skip_button)
	skip_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	skip_button.position = Vector2(size.x - 228, 14)
	skip_button.offset_left = -218
	skip_button.offset_right = -15
	skip_button.offset_top = 16
	skip_button.offset_bottom = 62
	skip_button.text = "Skip intro  [Esc]"
	skip_button.tooltip_text = "Play Coffee Catastrophe now"
	skip_button.pressed.connect(enter_game)
	if video.stream != null:
		video.play()
		watchdog.start()
	else:
		enter_game.call_deferred()

func _unhandled_key_input(event: InputEvent) -> void :
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		enter_game()

func enter_game() -> void :
	if handed_off:
		return
	handed_off = true
	watchdog.stop()
	video.stop()
	if Start.mark_seen() != OK:
		push_warning("Could not save the intro preference; continuing to Coffee.")
	get_tree().call_deferred("change_scene_to_file", Start.COFFEE)
