extends RefCounted

const Art = preload("res://game/art.gd")
const SKIN: = Color("#e889a0")
const BLUSH: = Color("#efa3ae")
const FUCHSIA: = Color("#cf1970")
const VEST: = Color("#282237")
const PIPING: = Color("#574057")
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
		var fr: = float(i) / 6.0
		var peak: = Art.oval(head, Vector3( - 0.08 + fr * 0.12, 0.66 + sin((fr + 0.13) * 2.5) * 0.085, 0.315 - fr * 0.61), Vector3(0.09, 0.159 - fr * 0.031, 0.104), FUCHSIA.lerp(Color("#f73e99"), 1.0 - fr))
		peak.rotation.x = - 0.42
		peak.rotation.z = - 0.26
		crest.append(peak)
	var loop: = TorusMesh.new()
	loop.inner_radius = 0.045
	loop.outer_radius = 0.068
	loop.rings = 18
	loop.ring_segments = 8
	var earring: = Art.shape(head, loop, Vector3( - 0.365, 0.492, 0.202), GOLD, 0.55)
	earring.rotation.x = PI * 0.5
	for i in range(3):
		var bolt: = Art.box(torso, Vector3([0.03, - 0.015, - 0.066][i], 0.115 - i * 0.082, 0.405), Vector3(0.069, 0.135, 0.026), GOLD, 0.35)
		bolt.rotation.z = [ - 0.46, 1.23, - 0.43][i]
	return {"torso": torso, "head": head, "arms": hands, "feet": hooves.duplicate(), "eyes": eyes, "crest": crest}
