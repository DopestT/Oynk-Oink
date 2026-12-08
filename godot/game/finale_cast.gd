extends RefCounted
const Art = preload("res://game/art.gd")
const Base = preload("res://game/snort_art.gd")
const Truffle = preload("res://game/truffle_art.gd")
const Nibbles = preload("res://game/nibbles_art.gd")
const Grumble = preload("res://game/grumble_art.gd")
const TEAL: = Color("#24aa9b")
const GOLD: = Color("#eab052")
const NAVY: = Color("#262d46")

static func build(pig: Node3D, feet: Array[MeshInstance3D], index: int) -> Dictionary:
	pig.scale = Vector3.ONE
	if index == 5:
		return Truffle.build(pig, feet)
	if index == 6:
		return Nibbles.build(pig, feet)
	if index == 7:
		return Grumble.build(pig, feet)
	var b: = Base.build(pig, feet)
	if index == 4:
		return b
	for m in b.crest:
		m.hide()
	var vests: = [TEAL, Color("#41777b"), Color("#824f51"), NAVY]
	for m in b.torso.get_children():
		if m is MeshInstance3D and m.position.z < 0.29:
			m.material_override.albedo_color = vests[index]
	match index:
		0:
			var sash: = Art.box(b.torso, Vector3(0, 0.035, 0.37), Vector3(0.585, 0.18, 0.083), TEAL)
			sash.rotation.z = 0.59
			Art.box(b.torso, Vector3(0.09, 0.09, 0.422), Vector3(0.112, 0.125, 0.042), GOLD, 0.46)
		1:
			for i in range(6):
				var t: = float(i) / 5
				Art.oval(b.head, Vector3( - 0.18 + t * 0.36, 0.633 + sin(t * PI) * 0.034, 0.224 - t * 0.097), Vector3(0.105, 0.11, 0.216), GOLD, 0.2)
			for s in [-1, 1]:
				Art.oval(b.head, Vector3(s * 0.294, 0.443, 0.205), Vector3(0.102, 0.18, 0.106), GOLD, 0.22)
		2:
			pig.scale = Vector3(1.13, 1.02, 1.12)
			for s in [-1, 1]:
				Art.oval(b.torso, Vector3(s * 0.385, 0.037, 0.13), Vector3(0.168, 0.185, 0.172), Color("#7d4545"))
			Art.oval(b.head, Vector3(0, 0.633, 0.257), Vector3(0.125, 0.151, 0.263), Color("#873a52"))
		3:
			Art.box(b.head, Vector3(0, 0.436, 0.502), Vector3(0.47, 0.138, 0.082), NAVY, 0.41)
			Art.box(b.head, Vector3(0, 0.439, 0.549), Vector3(0.388, 0.065, 0.033), Color("#79caff"), 0.3)
			for s in [-1, 1]:
				Art.oval(b.head, Vector3(s * 0.285, 0.436, 0.262), Vector3(0.097, 0.142, 0.103), NAVY, 0.34)
	return b
