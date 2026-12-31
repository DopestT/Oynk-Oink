extends "res://sound/player.gd"
# Sounds for the crew menu, the pause card and the level cards. Lives under Circuit,
# so it keeps playing across level changes and while the game is paused.
var director
var scene: Node
var row := 0
var singer := 0
var rest := 0.0
var clip := ""
var paused_card := false
var opened := false

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	super._ready()
	director = get_parent()
	listen(director)
	get_tree().scene_changed.connect(arrive)
	arrive.call_deferred()

func _input(event):
	# The first press unlocks sound in a browser. Games on the desktop never wait.
	if not Bank.awake and event.is_pressed() and (event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch):
		Bank.awake = true
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER,KEY_KP_ENTER]:
		if director.place == 0 or is_instance_valid(scene) and scene.get("level_finished"): play("ui_press")

func listen(holder: Node):
	for b in holder.find_children("*","Button",true,false):
		b.pressed.connect(play.bind("ui_press"))
		b.mouse_entered.connect(play.bind("ui_move",-3.0))

func arrive():
	var current := get_tree().current_scene
	if not current or current == scene: return
	var first := not opened
	opened = true
	scene = current
	paused_card = false
	if director.place > 0:
		for card in [scene.start_card,scene.finish_card]: listen(card)
		if not first: play("ui_launch")
		return
	if not "roster" in scene: return
	listen(scene.ui)
	row = scene.index
	singer = scene.roster
	clip = ""
	if director.ending: finale()

func finale():
	play("clear",-3.0)
	# The whole crew joins in, one after another.
	for i in range(8):
		await get_tree().create_timer(0.9 if i == 0 else 0.19).timeout
		if not is_instance_valid(scene) or not director.ending: return
		voice(i,"yay",-3.0)

func _process(dt):
	now += dt
	if director.overlay.visible != paused_card:
		paused_card = director.overlay.visible
		play("ui_open" if paused_card else "ui_close")
	if director.place > 0 or not is_instance_valid(scene) or not "roster" in scene or director.ending: return
	if scene.index != row:
		row = scene.index
		play("ui_move")
	if scene.roster != singer:
		singer = scene.roster
		clip = ""
		# The stage changes pigs by itself when nobody touches it. That stays quiet.
		if rest < 11.8: voice(singer,"a",-3.0)
	rest = scene.idle
	if is_instance_valid(scene.animator):
		var playing: String = scene.animator.current_animation
		if playing != clip:
			clip = playing
			if playing == scene.D.KEYS[singer]: play(Bank.ABILITIES[singer],-3.0)
