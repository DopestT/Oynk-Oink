extends "res://game/porkchop_actor.gd"

const Hero = preload("res://art/Oynk.glb")

func actor_model() -> PackedScene:
	return Hero

func step_bone(side: int) -> String:
	return "LegLeft" if side == 0 else "LegRight"

func sole_rest(side: int) -> Vector3:
	return Vector3( - 0.276 if side == 0 else 0.276, 0.022, 0.084)
