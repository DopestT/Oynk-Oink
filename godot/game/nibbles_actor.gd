extends "res://game/porkchop_actor.gd"

const Nibbles = preload("res://art/Nibbles.glb")

func actor_model() -> PackedScene:
	return Nibbles

func _ready() -> void :
	super._ready()
	model.scale = Vector3.ONE * 0.86
