extends RefCounted

const Art = preload("res://game/art.gd")
const SKIN: = Color("#e889a0")
const BLUSH: = Color("#efa3ae")
const VEST: = Color("#534651")
const PIPING: = Color("#6f554d")
const GOLD: = Color("#eab251")

static func build(pig: Node3D, hooves: Array[MeshInstance3D]) -> Dictionary:

	for m in pig.get_children():
		pig.remove_child(m)
		m.queue_free()
	hooves.clear()
	var torso: = Node3D.new()
	torso.name = "Torso"
	pig.add_child(torso)
	var hands: Array[Node3D] = []
	var head: = Node3D.new()
	head.name = "Head"
	torso.add_child(head)
	var crest: Array[MeshInstance3D] = []
	var eyes: Array[Node3D] = []
	Art.oval(torso, Vector3(0, - 0.035, - 0.105), Vector3(0.41, 0.48, 0.48), VEST)
	var breast: = Art.oval(torso, Vector3(0, 0.025, 0.203), Vector3(0.33, 0.4, 0.21), PIPING)
	breast.rotation.x = - 0.12
	for s in [-1, 1]:
		var arm: = Node3D.new()
		torso.add_child(arm)
		arm.position = Vector3(0.32 * s, 0.12, 0.1)
		Art.oval(arm, Vector3(0.06 * s, - 0.144, 0), Vector3(0.154, 0.2, 0.155), SKIN)
		Art.oval(arm, Vector3(0.102 * s, - 0.295, 0.118), Vector3(0.129, 0.113, 0.109), VEST)
		Art.oval(arm, Vector3(0.025 * s, - 0.005, 0.195), Vector3(0.061, 0.066, 0.059), GOLD, 0.3)
		hands.append(arm)
		for forward in [-1, 1]:
			hooves.append(Art.oval(pig, Vector3(0.266 * s, - 0.4, 0.245 * forward), Vector3(0.138, 0.185, 0.143), VEST))
	Art.oval(head, Vector3(0, 0.365, 0.25), Vector3(0.35, 0.315, 0.296), SKIN)
	for s in [-1, 1]:
		Art.oval(head, Vector3(0.23 * s, 0.314, 0.428), Vector3(0.132, 0.108, 0.087), BLUSH)
		var ear: = Art.oval(head, Vector3(0.285 * s, 0.574, 0.149), Vector3(0.107, 0.188, 0.073), SKIN)
		ear.rotation.z = - 0.51 * s
		Art.oval(ear, Vector3.ZERO, Vector3(0.2, 0.26, 0.13), SKIN)
		var lining: = Art.oval(head, Vector3(0.293 * s, 0.586, 0.207), Vector3(0.056, 0.118, 0.023), Color("#a9436b"))
		lining.rotation.z = - 0.51 * s
		var eye: = Node3D.new()
		head.add_child(eye)
		eye.position = Vector3(0.136 * s, 0.417, 0.495)
		Art.oval(eye, Vector3.ZERO, Vector3(0.074, 0.081, 0.045), Color("#fff0dc"))
		Art.oval(eye, Vector3(0.004 * s, 0, 0.041), Vector3(0.039, 0.05, 0.017), Color("#231a2b"))
		Art.oval(eye, Vector3( - 0.008 * s, 0.023, 0.059), Vector3(0.011, 0.012, 0.008), Color.WHITE)
		eyes.append(eye)
		var brow: = Art.oval(head, Vector3(0.147 * s, 0.515, 0.474), Vector3(0.097, 0.027, 0.045), Color("#6c2850"))
		brow.rotation.z = s * 0.22
	Art.oval(head, Vector3(0, 0.32, 0.492), Vector3(0.186, 0.115, 0.13), Color("#e46588"))
	for s in [-1, 1]:
		Art.oval(head, Vector3(0.068 * s, 0.325, 0.607), Vector3(0.035, 0.029, 0.016), Color("#7e324f"))
	Art.oval(head, Vector3(0.02, 0.219, 0.471), Vector3(0.136, 0.035, 0.065), Color("#783652"))
	for i in range(7):
		var xx: = (float(i) - 3.0) * 0.079
		Art.oval(head, Vector3(xx, 0.185 - absf(xx) * 0.25, 0.47), Vector3(0.085, 0.128 + (0.24 - absf(xx)) * 0.17, 0.066), Color("#c3afb1"))
	for side in [-1, 1]:
		var brow: = Art.oval(head, Vector3(0.151 * side, 0.525, 0.491), Vector3(0.115, 0.044, 0.05), Color("#cdb9b5"))
		brow.rotation.z = side * 0.12
		var tuft: = Art.oval(head, Vector3(0.271 * side, 0.495, 0.223), Vector3(0.099, 0.167, 0.092), Color("#c0a6a5"))
		tuft.rotation.z = side * 0.22
	var cap: = Art.oval(head, Vector3(0, 0.63, 0.142), Vector3(0.287, 0.126, 0.236), Color("#513d48"))
	cap.rotation.x = - 0.17
	Art.oval(head, Vector3(0, 0.645, 0.368), Vector3(0.244, 0.051, 0.156), Color("#3e2f3b"))
	Art.box(torso, Vector3(0, 0.061, 0.406), Vector3(0.34, 0.068, 0.038), Color("#8c6552"))
	Art.oval(torso, Vector3(0.159, 0.053, 0.432), Vector3(0.078, 0.078, 0.029), GOLD, 0.49)
	pig.scale = Vector3(0.97, 1.0, 0.97)
	return {"torso": torso, "head": head, "arms": hands, "feet": hooves.duplicate(), "eyes": eyes, "crest": crest}
