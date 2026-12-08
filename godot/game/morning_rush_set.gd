extends "res://game/cafe_set.gd"

func _ready() -> void :
	tile_texture = grain(false)
	wood_texture = grain(true)
	var marks: Array[Vector3] = [Vector3(-4.0, 0, -1.85), Vector3(1.7, 0, -2.69), Vector3(5.94, 0, 0.69)]
	for i in range(marks.size()):
		var patron: Node3D = NPC.new()
		patron.name = ["LineCook", "CounterRegular", "PickupGuest"][i]
		add_child(patron)
		patron.position = marks[i]
		patron.scale = Vector3.ONE * 0.79
		patron.build(self, i, i == 0, false)
		cast.append(patron)

func follow_delivery(at: Vector3) -> void :
	for patron in cast:
		if patron.cue != NPC.Cue.WATCH: patron.react(NPC.Cue.WATCH, at)
		else: patron.face(at)

var cheer_queue: Array[int] = []
var cheer_at: = Vector3.ZERO
var cheer_wait: = 0.0

func cheer(at: Vector3, won: bool) -> void :
	if not won or preload("res://intro/expanded_boot.gd").reduced():
		super.cheer(at, won)
		return
	observed_clears += 1
	cheer_at = at

	cast[2].react(NPC.Cue.CHEER, at)
	cheer_queue.assign([1, 0])
	cheer_wait = 0.13

func _process(delta: float) -> void :
	super._process(delta)
	if cheer_queue.is_empty(): return
	cheer_wait -= delta
	if cheer_wait > 0: return
	var index: int = cheer_queue.pop_front()
	cast[index].react(NPC.Cue.CHEER, cheer_at)
	cheer_wait = 0.13

func reset_cast() -> void :
	cheer_queue.clear()
	cheer_wait = 0.0
	super.reset_cast()
