extends "res://power_plant_run.gd"
const Tour = preload("res://three/tour.gd")

func _ready():
	super._ready()
	add_child(preload("res://three/level_look.gd").new().setup("plant"))
	get_window().title = "OINKOYNK    •    1 / %d    Power Plant" % Tour.SCENES.size()
	var button: Button = finish_card.find_children("*", "Button", true, false)[0]
	button.pressed.disconnect(restart_level)
	button.pressed.connect(advance)
	button.text = "02   SERVICE ALLEY     /     RETURN"

func finish_level():
	super.finish_level()
	Tour.record(self, 1)

func advance():
	if level_finished:
		Tour.go(self, 2)

func _unhandled_key_input(event):
	if level_finished and event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		advance()
		return
	super._unhandled_key_input(event)
