extends RefCounted
# This run lives on the SceneTree. Never open or mutate the Coffee save ledger.
const SCENES := ["res://three/plant.tscn","res://three/alley.tscn","res://three/rush.tscn"]
const TITLES := ["Power Plant","Service Alley","Morning Rush"]
const KEY := &"oinK_three_results"

static func record(game: Node, number: int):
	var tree := game.get_tree()
	var scores: Dictionary = tree.get_meta(KEY, {})
	if number == 1: scores.clear()
	scores[number] = [game.level_time, game.damage_count, int(game.secret_found)]
	tree.set_meta(KEY, scores)
	return scores

static func go(game: Node, number: int):
	var tree := game.get_tree()
	if number == 1: tree.remove_meta(KEY)
	if tree.change_scene_to_file(SCENES[number-1]) != OK:
		push_error("Could not load " + TITLES[number-1])
