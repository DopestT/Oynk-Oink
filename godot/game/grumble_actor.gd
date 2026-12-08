extends "res://game/porkchop_actor.gd"

const Grumble = preload("res://art/Grumble.glb")

func actor_model() -> PackedScene:
	return Grumble
