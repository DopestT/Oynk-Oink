extends Control
# Input lives inside the level. Contacts belong to one finger until release.
const BASE := Vector2(152,576)
const JUMP := Vector2(1166,564)
const ACT := Vector2(1022,606)
const RESET := Vector2(1046,472)
const MINT := Color("6ff3d7")
const PINK := Color("ff95b3")
const GOLD := Color("ffcd70")
const INK := Color("0c1531e8")
const EMPTY := -1
const MOUSE := -2
var level
var owner_id := EMPTY
var contacts := {}
var knob := Vector2.ZERO
var fast := false

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	visibility_changed.connect(clear)

func clear():
	if owner_id!=EMPTY and is_instance_valid(level) and is_instance_valid(level.sprint_button):
		level.touch_dir = Vector2.ZERO
		level.sprint_button.set_pressed_no_signal(false)
		level.sprint_enabled = false
	if contacts.values().has(JUMP) and is_instance_valid(level): level.jump_held = false
	contacts.clear()
	owner_id = EMPTY
	knob = Vector2.ZERO
	fast = false
	queue_redraw()

func has_ball() -> bool:
	return level.get("has_ball") != false

func steer(at: Vector2):
	var offset := at-BASE
	knob = offset.limit_length(77.0)
	var amount := clampf((offset.length()-11.0)/48.0,0.0,1.0)
	level.touch_dir = offset.normalized()*amount
	# Hysteresis keeps the outer sprint ring from flickering near the edge.
	fast = offset.length()> (76.0 if fast else 88.0)
	level.sprint_button.set_pressed_no_signal(fast)
	level.sprint_enabled = fast
	queue_redraw()

func contact(id: int, at: Vector2, down: bool) -> bool:
	if not down:
		if id==owner_id:
			steer(BASE)
			owner_id = EMPTY
		elif not contacts.has(id):
			return false
		if contacts.get(id)==JUMP: level.jump_held = false
		contacts.erase(id)
		queue_redraw()
		return true
	if id==owner_id or contacts.has(id): return true
	if at.distance_to(BASE)<=115:
		if owner_id==EMPTY:
			owner_id = id
			steer(at)
		return true
	if at.distance_to(JUMP)<=70:
		contacts[id] = JUMP
		level.jump_held = true
		level.request_jump()
	elif at.distance_to(ACT)<=61:
		contacts[id] = ACT
		level.play_action()
	elif has_ball() and at.distance_to(RESET)<=46:
		contacts[id] = RESET
		level.reset_ball()
	else:
		return false
	queue_redraw()
	return true

func _input(event: InputEvent):
	if not is_visible_in_tree() or not level.level_started or level.level_finished: return
	var used := false
	if event is InputEventScreenTouch:
		used = contact(event.index,event.position,event.pressed and not event.canceled)
	elif event is InputEventScreenDrag and owner_id==event.index:
		steer(event.position)
		used = true
	elif event is InputEventMouse and event.device!=InputEvent.DEVICE_ID_EMULATION:
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
			used = contact(MOUSE,event.position,event.pressed and not event.canceled)
		elif event is InputEventMouseMotion and owner_id==MOUSE:
			steer(event.position)
			used = true
	if used: get_viewport().set_input_as_handled()

func draw_key(at: Vector2, radius: int, tint: Color, caption: String, pt: int):
	var held := contacts.values().has(at)
	draw_circle(at,radius, tint if held else INK,true,-1,true)
	draw_arc(at,radius-3,0,TAU,64,tint,4,true)
	draw_string(ThemeDB.fallback_font,at+Vector2(-radius,pt*0.34),caption,HORIZONTAL_ALIGNMENT_CENTER,radius*2,pt,INK if held else tint)

func _draw():
	var color := GOLD if fast else MINT
	draw_circle(BASE,102,Color("0b1632ac"),true,-1,true)
	draw_arc(BASE,99,0,TAU,80,color,4,true)
	draw_arc(BASE,72,0,TAU,72,Color("91bfdbbd"),2,true)
	for i in range(4):
		var dir := Vector2.from_angle(i*PI/2)
		var wing := dir.orthogonal()*8
		var tip := BASE+dir*88
		draw_polyline(PackedVector2Array([tip-dir*8+wing,tip,tip-dir*8-wing]),color,3,true)
	draw_circle(BASE+knob,31,color,true,-1,true)
	draw_circle(BASE+knob,24,INK,true,-1,true)
	draw_circle(BASE+knob,11,color,true,-1,true)
	draw_key(JUMP,67,MINT,"JUMP",24)
	draw_key(ACT,58,PINK,"ACT",22)
	if has_ball(): draw_key(RESET,43,GOLD,"BALL",17)
