extends Node3D
const CAST = ["Oynk","Porkchop","Glitch","Penny","Snort","Truffle","Nibbles","Grumble"]
var actors := {}
var beats: Array
var index := 0
var dialogue: Label
var next_button: Button
var camera: Camera3D
func _ready():
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://story/undercover_bacon.json"))
	beats = data["beats"]
	var env = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("344758")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.8
	add_child(env)
	var light = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-50,-30,0)
	add_child(light)
	var floor_node = MeshInstance3D.new()
	var plane = PlaneMesh.new()
	plane.size = Vector2(24,24)
	floor_node.mesh = plane
	add_child(floor_node)
	for i in range(CAST.size()):
		var actor = load("res://art/%s.glb" % CAST[i]).instantiate() as Node3D
		add_child(actor)
		actor.position = Vector3((i-3.5)*1.7,0,0)
		actors[CAST[i]] = actor
		var anim = actor.find_child("AnimationPlayer",true,false) as AnimationPlayer
		if anim and anim.has_animation("Idle"):
			anim.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
			anim.play("Idle")
	camera = Camera3D.new()
	add_child(camera)
	camera.position = Vector3(0,4,13)
	camera.look_at(Vector3(0,1,0))
	camera.current = true
	var layer = CanvasLayer.new()
	add_child(layer)
	var panel = VBoxContainer.new()
	layer.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_top = -170
	panel.offset_left = 24
	panel.offset_right = -24
	panel.offset_bottom = -20
	dialogue = Label.new()
	dialogue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue.add_theme_font_size_override("font_size",26)
	panel.add_child(dialogue)
	next_button = Button.new()
	next_button.custom_minimum_size.y = 52
	panel.add_child(next_button)
	next_button.pressed.connect(advance)
	show_beat()
func show_beat():
	if index >= beats.size():
		dialogue.text = "CASE REVEALED: The Missing Golden Truffle"
		next_button.text = "Replay scene"
		return
	var beat = beats[index]
	dialogue.text = "%s: %s" % [beat["speaker"],beat["line"]]
	next_button.text = "Continue (%d/%d)" % [index+1,beats.size()]
func advance():
	index = 0 if index >= beats.size() else index+1
	show_beat()
