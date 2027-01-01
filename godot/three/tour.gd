extends RefCounted
# This run lives on the SceneTree. Never open or mutate the Coffee save ledger.
# The four levels of the tour, all rebuilt as runs in the Morning Rush style.
const SCENES := ["res://three/plant_run.tscn","res://three/alley_run.tscn","res://three/rush_run.tscn","res://three/festival_run.tscn"]
# The first versions of the four levels, kept in the project and in their own
# tests. Played on their own, they lead on to each other.
const CLASSICS := ["res://three/plant.tscn","res://three/alley.tscn","res://three/rush.tscn","res://three/festival.tscn"]
const CLASSIC_RUSH := "res://three/rush.tscn"
const TITLES := ["Power Plant","Service Alley","Morning Rush","Festival Square"]
const KEY := &"oinK_three_results"

static func hits(n: int) -> String:
	return "%d hit%s" % [n,"" if n==1 else "s"]

static func record(game: Node, number: int):
	var tree := game.get_tree()
	var scores: Dictionary = tree.get_meta(KEY, {})
	if number == 1: scores.clear()
	scores[number] = [game.level_time, game.damage_count, int(game.secret_found)]
	tree.set_meta(KEY, scores)
	var app := tree.root.get_node_or_null("Circuit")
	if app and app.active: app.finish(game, number, scores)
	return scores

static func go(game: Node, number: int):
	var tree := game.get_tree()
	if number == 1:
		tree.remove_meta(KEY)
		var app := tree.root.get_node_or_null("Circuit")
		if app and app.active:
			app.home(true)
			return
	var list: Array = CLASSICS if game.scene_file_path in CLASSICS else SCENES
	if tree.change_scene_to_file(list[number-1]) != OK:
		push_error("Could not load " + TITLES[number-1])
