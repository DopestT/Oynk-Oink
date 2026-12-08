extends "res://game/porkchop_actor.gd"

const SnortAsset = preload("res://art/Snort.glb")

func actor_model() -> PackedScene:
	return SnortAsset
