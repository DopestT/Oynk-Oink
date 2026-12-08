extends "res://game/porkchop_actor.gd"

const Truffle = preload("res://art/Truffle.glb")

func actor_model() -> PackedScene:
	return Truffle
