extends "res://game/cafe_set.gd"

const STONE: = Color("#b18a81")
const MINT: = Color("#478e8d")
const NIGHT: = Color("#233354")
const AMBER: = Color("#efae61")
const RUST: = Color("#986146")
const CHROME: = Color("#91a8c4")
const NEON: = Color("#73baf5")
const PLUM: = Color("#8c668a")
const GLASS: = Color("#f3c68a")
const DARK_BLUE: = Color("#19233e")
const WIRE: = Color("#627c98")

func _ready() -> void :
	pass

func _process(_delta: float) -> void :
	pass

func trim_hud(hud: VBoxContainer, score: Label, status: Label) -> void :
	for label in [hud.get_child(0), score, status]:
		label.add_theme_color_override("font_outline_color", Color("#171a2b"))
		label.add_theme_constant_override("outline_size", 7)

func beacon(at: Vector3, tone: Color, width: = 0.23) -> void :
	box(at, Vector3(width, 0.17, 0.14), DARK_BLUE)
	box(at + Vector3(0, 0, 0.08), Vector3(width * 0.78, 0.095, 0.044), tone, self, 0.1, 0.52)

func street(tram: Node3D) -> void :
	name = "TrafficArt"
	box(Vector3(0, - 0.13, 0), Vector3(17.4, 0.23, 9.72), Color("#423342"))

	for side_z in [-2.0, 1.54, 4.03]:
		for i in range(14):
			var x: = -7.25 + float(i) * 1.1
			if side_z == -2.0 and x > - 0.7:
				continue
			var clay: = Color("#856f74").lerp(Color("#53617b"), float((i * 13) % 8) / 13.0)
			box(Vector3(x, 0.016, side_z), Vector3(1.07, 0.042, 0.91), clay)

	for i in range(9):
		var x: = -7.1 + float(i) * 1.03
		var slate: = Color("#8a747a").lerp(Color("#73728a"), float(i % 3) * 0.21)
		box(Vector3(x, 0.016, -2.742), Vector3(1.021, 0.042, 0.595), slate)
	for x in [-7.25, 7.21]:
		for z in [-3.45, 2.06]:
			cylinder(Vector3(x, 0.16, z), 0.245, 0.32, Color("#625779"), self, 0.16, 0.0, 0.77)
			for i in range(4):
				var a: = TAU * float(i) / 4
				var leaves: = round_piece(Vector3(x + cos(a) * 0.15, 0.4 + sin(a) * 0.07, z + sin(a) * 0.14), Vector3(0.25, 0.35, 0.24), Color("#527966").lightened(float(i) * 0.035))
				leaves.rotation.z = cos(a) * 0.44

	for s in [-1, 1]:
		var z: = float(s) * 0.99
		box(Vector3(-3.88, 0.09, z), Vector3(7.7, 0.1, 0.18), STONE)
	for i in range(10):
		var x: = -7.15 + 1.59 * float(i)
		var h: = 1.47 + 0.29 * float((i * 7) % 5)
		var c: = [MINT, Color("#aa6467"), PLUM][i % 3] as Color
		box(Vector3(x, h * 0.5, -4.6), Vector3(1.51, h, 0.64), c)
		box(Vector3(x, h + 0.02, -4.56), Vector3(1.53, 0.12, 0.74), c.lightened(0.24))
		box(Vector3(x, h + 0.15, -4.61), Vector3(1.33, 0.14, 0.62), DARK_BLUE)
		for j in [-1, 1]:
			for floor_no in range(2):
				var p: = Vector3(x + 0.33 * float(j), 0.44 + float(floor_no) * 0.68, -4.25)
				box(p, Vector3(0.45, 0.4, 0.093), c.darkened(0.35))
				box(p + Vector3(0, 0, 0.057), Vector3(0.34, 0.3, 0.015), GLASS, self, 0.0, 0.36)
				box(p + Vector3(0, 0, 0.064), Vector3(0.026, 0.32, 0.022), c.darkened(0.24))
		if i % 2 == 0:
			box(Vector3(x, 0.42, -4.19), Vector3(0.63, 0.14, 0.26), STONE, self, 0.22)
		else:
			box(Vector3(x, 1.28, -4.17), Vector3(1.26, 0.17, 0.37), c.lightened(0.23))
		box(Vector3(x, 0.44, -3.36), Vector3(0.83, 0.72, 0.07), c.darkened(0.41))
		box(Vector3(x, 0.44, -3.317), Vector3(0.7, 0.58, 0.02), GLASS, self, 0.09, 0.28)
		box(Vector3(x, 0.39, -3.3), Vector3(0.041, 0.62, 0.027), c.darkened(0.27))


	for i in range(6):
		var x: = -6.6 + 2.6 * float(i)
		var h: = 1.2 + (i % 3) * 0.42
		var body: = [Color("#394871"), Color("#603f63"), Color("#385a66")][i % 3] as Color
		var canvas: = [Color("#a85b65"), Color("#427a85"), Color("#7f526d")][i % 3] as Color
		var word: = ["RAIL OFFICE", "THE COPPER CUP", "TINKER & SON", "CORNER PRESS", "TRAM DEPOT", "PAWN & PIG"][i] as String
		box(Vector3(x, 0.34, -3.37), Vector3(1.33, 0.66, 0.06), body)
		for edge in [ - 0.62, 0.62]:
			box(Vector3(x + edge, h * 0.44, -3.349), Vector3(0.095, h * 0.88, 0.065), body.lightened(0.15))
		box(Vector3(x, h * 0.52, -3.32), Vector3(1.22, 0.246, 0.08), body.darkened(0.3))
		box(Vector3(x, h * 0.52 + 0.12, -3.275), Vector3(1.25, 0.03, 0.04), GOLD)
		box(Vector3(x, h * 0.52 - 0.12, -3.275), Vector3(1.25, 0.03, 0.04), GOLD.darkened(0.22))
		var sign_text: = Label3D.new()
		add_child(sign_text)
		sign_text.text = word
		sign_text.font_size = 32
		sign_text.pixel_size = 0.0048
		sign_text.outline_size = 2
		sign_text.modulate = Color("#f7d5a3")
		sign_text.position = Vector3(x, h * 0.52, -3.266)
		for lane in range(8):
			var at: = Vector3(x - 0.56 + 0.16 * lane, 0.541, -3.221)
			var rag: = box(at, Vector3(0.158, 0.036, 0.294), canvas if lane % 2 == 0 else canvas.lightened(0.23))
			rag.rotation.x = - 0.26
			box(at + Vector3(0, - 0.042, 0.139), Vector3(0.158, 0.066, 0.026), canvas if lane % 2 == 0 else canvas.lightened(0.23))
		for u in [ - 0.358, 0.358]:
			box(Vector3(x + u, 0.276, -3.294), Vector3(0.374, 0.324, 0.033), GOLD.darkened(0.35))
			box(Vector3(x + u, 0.276, -3.273), Vector3(0.309, 0.259, 0.019), GLASS, self, 0.44, 0.18)
			box(Vector3(x + u, 0.276, -3.256), Vector3(0.02, 0.279, 0.017), body)
		box(Vector3(x, 0.252, -3.282), Vector3(0.244, 0.462, 0.061), body.darkened(0.3))
		box(Vector3(x + 0.075, 0.238, -3.237), Vector3(0.031, 0.046, 0.026), GOLD)
		box(Vector3(x, 0.049, -3.238), Vector3(1.24, 0.089, 0.23), body.lightened(0.2))
	for x in [-6.82, -4.28, - 0.67, 2.35, 6.25]:
		var z: = 1.94
		box(Vector3(x, 0.028, z), Vector3(0.7, 0.044, 0.18), Color("#626179"))
		for a in [ - 0.24, 0.24]:
			cylinder(Vector3(x + a, 0.186, z), 0.047, 0.33, DARK_BLUE, self, 0.5)
		for b in range(3):
			box(Vector3(x, 0.328, z - 0.13 + float(b) * 0.093), Vector3(0.75, 0.051, 0.073), RUST.lightened(0.1), self, 0.55)
		box(Vector3(x, 0.482, z + 0.138), Vector3(0.75, 0.13, 0.051), RUST, self, 0.57)
	for x in [-7.2, -4.8, 1.1, 6.85]:
		var p: = Vector3(x, 0, -3.0)
		cylinder(p + Vector3.UP * 0.68, 0.055, 1.34, DARK_BLUE, self, 0.25)
		round_piece(p + Vector3(0, 1.45, 0), Vector3(0.3, 0.25, 0.3), GLASS, self, 0.1, 0.63)
		cylinder(p + Vector3.UP * 0.13, 0.137, 0.23, MINT, self, 0.15)
	for side in [-1, 1]:
		box(Vector3(0, 0.054, 3.03 + float(side) * 0.34), Vector3(15.17, 0.05, 0.065), BRONZE, self, 0.47)
	box(Vector3(0, 0.237, 0), Vector3(2.31, 0.15, 0.73), DARK_BLUE, tram, 0.28)
	for axle in [ - 0.74, 0.74]:
		for side in [-1, 1]:
			var w: = cylinder(Vector3(axle, 0.15, float(side) * 0.35), 0.145, 0.082, DARK_BLUE, tram, 0.46)
			w.rotation.x = PI / 2
	for x in [-1.15, 1.15]:
		round_piece(Vector3(x, 0.39, 0), Vector3(0.115, 0.18, 0.18), GLASS, tram, 0.12, 0.5)
	box(Vector3(0, 0.69, 0.358), Vector3(2.16, 0.045, 0.025), GOLD, tram, 0.29)

func warehouse() -> void :
	name = "WarehouseArt"
	box(Vector3(0, - 0.13, 0), Vector3(17.3, 0.23, 9.9), Color("#242536"))
	var steel: = Color("#5a5570")
	var brick: = Color("#5c4d60")
	box(Vector3(0, 1.79, -4.62), Vector3(16.35, 3.54, 0.26), brick)
	box(Vector3(0, 3.43, -4.4), Vector3(16.4, 0.23, 0.64), steel, self, 0.25)
	for i in range(5):
		var x: = -6.38 + 3.19 * float(i)
		box(Vector3(x, 2.6, -4.39), Vector3(2.7, 1.35, 0.22), DARK_BLUE, self, 0.36)
		box(Vector3(x, 2.57, -4.25), Vector3(2.49, 1.14, 0.06), Color("#6588ad"), self, 0.0, 0.32)
		for u in [ - 0.8, 0, 0.8]:
			box(Vector3(x + u, 2.57, -4.2), Vector3(0.07, 1.16, 0.088), steel)
		box(Vector3(x, 2.55, -4.2), Vector3(2.5, 0.066, 0.11), steel)
		box(Vector3(x + 1.47, 1.7, -4.29), Vector3(0.21, 3.36, 0.27), RUST, self, 0.32)
		for y in [0.55, 1.26, 1.99, 2.74, 3.31]:
			round_piece(Vector3(x + 1.47, y, -4.12), Vector3(0.11, 0.11, 0.08), AMBER, self, 0.48)
	for i in range(4):
		var x: = -5.55 + float(i) * 3.7
		box(Vector3(x, 2.88, -3.33), Vector3(2.42, 0.18, 0.29), RUST, self, 0.31)
		beacon(Vector3(x, 2.72, -3.22), AMBER, 1.77)
		for j in range(3):
			var xx: = x + float(j - 1) * 0.72
			box(Vector3(xx, 0.62, -3.12), Vector3(0.38, 0.14, 0.035), Color("#bfaa96"))
			box(Vector3(xx + 0.08, 0.618, -3.09), Vector3(0.15, 0.029, 0.026), RUST)
	box(Vector3(0, 0.045, 2.91), Vector3(14.32, 0.045, 0.34), DARK_BLUE)
	for i in range(11):
		var x: = -6.6 + 1.32 * float(i)
		box(Vector3(x, 0.072, 2.91), Vector3(0.75, 0.02, 0.041), RUST, self, 0.44)

func crate_trim(crate: Node3D) -> void :
	for s in [-1, 1]:
		var metal_plate: = box(Vector3(0, 0.04, float(s) * 0.554), Vector3(0.33, 0.52, 0.036), RUST, crate, 0.49)
		metal_plate.rotation.z = 0.62 * float(s)
		for i in [-1, 1]:
			for j in [-1, 1]:
				round_piece(Vector3(0.213 * float(i), 0.38 * float(j), float(s) * 0.58), Vector3(0.095, 0.095, 0.035), GOLD, crate, 0.44)

func cyber(level: Node3D) -> void :
	name = "CyberArt"
	box(Vector3(0, - 0.14, 0), Vector3(17.5, 0.26, 9.9), DARK_BLUE)
	box(Vector3(0, 1.77, -4.56), Vector3(16.3, 3.44, 0.21), Color("#272b56"))
	for i in range(7):
		var x: = -6.93 + float(i) * 2.27
		var h: = 1.32 + float(i % 3) * 0.4
		box(Vector3(x, h + 0.17, -3.74), Vector3(1.43, 0.16, 0.8), WIRE, self, 0.44)
		box(Vector3(x, h + 0.27, -3.74), Vector3(1.27, 0.07, 0.58), DARK_BLUE)
		for j in range(3):
			box(Vector3(x, h + 0.312, -3.92 + 0.16 * float(j)), Vector3(0.77, 0.034, 0.043), CHROME, self, 0.46)
		box(Vector3(x - 0.62, h * 0.51, -3.326), Vector3(0.064, h - 0.13, 0.061), CHROME, self, 0.43)
		box(Vector3(x + 0.62, h * 0.51, -3.326), Vector3(0.064, h - 0.13, 0.061), CHROME, self, 0.43)
		for j in range(3):
			beacon(Vector3(x, h - 0.257 - float(j) * 0.28, -3.306), NEON if i % 2 == 0 else Color("#c082ee"), 0.72)
		box(Vector3(x, 3.2, -4.64), Vector3(1.6, 0.2, 0.12), Color("#595ca9"))
		var p: = Vector3(x + 0.24, 2.98, -4.34)
		box(p, Vector3(0.58, 0.14, 0.067), Color("#ed86ba"), self, 0.13, 0.48)
	for p in level.TERMINALS:
		box(p + Vector3(0, 0.58, 0.286), Vector3(0.57, 0.57, 0.067), DARK_BLUE)
		for s in [-1, 1]:
			box(p + Vector3(0.3 * float(s), 0.55, 0.25), Vector3(0.065, 0.76, 0.075), CHROME, self, 0.35)
		for i in range(4):
			box(p + Vector3( - 0.176 + 0.116 * float(i), 0.6, 0.332), Vector3(0.078, 0.064, 0.017), Color("#a49db5"), self, 0.13)
		box(p + Vector3(0, 0.39, 0.34), Vector3(0.46, 0.075, 0.03), WIRE, self, 0.33)
	for s in [-1, 1]:
		var z: = 1.28 * float(s)
		box(Vector3(level.GATE_X - 0.24, 1.03, z), Vector3(0.12, 2.04, 0.323), DARK_BLUE)
		box(Vector3(level.GATE_X - 0.314, 1.02, z), Vector3(0.036, 1.68, 0.099), PLUM, self, 0.31)
		for j in range(3):
			round_piece(Vector3(level.GATE_X - 0.344, 0.47 + float(j) * 0.5, z), Vector3(0.035, 0.089, 0.089), CHROME, self, 0.35)
	for s in [-1, 1]:
		var z: = float(s) * 4.45
		box(Vector3(0, 0.48, z), Vector3(16.3, 0.083, 0.31), WIRE, self, 0.27)
		for i in range(7):
			box(Vector3(-7.1 + float(i) * 2.36, 0.3, z + float(s) * 0.129), Vector3(0.43, 0.112, 0.039), NEON, self, 0.12, 0.44)
