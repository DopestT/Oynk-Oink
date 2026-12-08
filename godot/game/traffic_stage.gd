extends "res://game/district_set.gd"

const COPPER: = Color("#cb8e62")
const NIGHT_INK: = Color("#253047")
const CREAM: = Color("#f3d6ab")
const HOLD: = Color("#e58b7c")
const CLEAR: = Color("#7be0d5")
const AMBER_WAIT: = Color("#f4c27e")
var wheels: Array[Node3D] = []
var tram_nose: Array[MeshInstance3D] = []
var gate_arms: Array[Node3D] = []
var wheel_clock: = 0.0
var last_coordinate: = 2.9
var previous_state: = -1
var bell: AudioStreamPlayer
var set_clock: = 0.0
var gate_angle: = 0.0

func dress(map_id: int) -> void :
	for i in range(7):
		var x: = -5.91 + i * 1.96
		var height: = 0.99 + float((i * 7) % 4) * 0.22
		var facade: Color = [Color("#445973"), Color("#76556b"), Color("#426367")][i % 3]
		box(Vector3(x, height * 0.5, -3.85), Vector3(1.87, height, 0.58), facade)
		box(Vector3(x, height + 0.055, -3.79), Vector3(1.92, 0.1, 0.69), COPPER, self, 0.34)
		for off in [ - 0.47, 0.0, 0.47]:
			box(Vector3(x + off, height * 0.6, -3.551), Vector3(0.3, 0.32, 0.045), NIGHT_INK)
			box(Vector3(x + off, height * 0.6, -3.522), Vector3(0.23, 0.246, 0.022), CREAM, self, 0.05, 0.14)
		for off in [ - 0.61, - 0.31, 0.0, 0.31, 0.61]:
			var stripe: = box(Vector3(x + off, 0.55, -3.495), Vector3(0.25, 0.075, 0.23), CREAM if posmod(int(off * 100), 2) == 0 else facade.lightened(0.17))
			stripe.rotation.x = - 0.24
	for x in [-5.7, -3.4, -1.12, 1.0, 3.5, 5.86]:
		box(Vector3(x, 0.046, 3.37), Vector3(1.81, 0.037, 0.32), Color("#838189"))
		box(Vector3(x, 0.086, 3.54), Vector3(1.8, 0.057, 0.095), COPPER, self, 0.4)
		if absf(x - 0.57) > 0.56:
			cylinder(Vector3(x, 0.32, 3.55), 0.057, 0.62, NIGHT_INK, self, 0.41)
			round_piece(Vector3(x, 0.65, 3.55), Vector3(0.115, 0.145, 0.115), CREAM, self, 0.12, 0.21)
	for at in [Vector3(-6.35, 0.057, - 0.49), Vector3(6.21, 0.056, - 0.7), Vector3(5.84, 0.056, 2.55)]:
		box(at, Vector3(0.37, 0.031, 0.24), NIGHT_INK, self, 0.37)
		for j in range(4):
			box(at + Vector3( - 0.12 + j * 0.08, 0.026, 0), Vector3(0.029, 0.019, 0.169), COPPER, self, 0.36)
	if map_id == 2:
		bell = AudioStreamPlayer.new()
		add_child(bell)
		bell.stream = passing_bell()
		bell.volume_db = -16.0

func populate_route(map_id: int) -> void :
	var marks = [Vector3(-5.8, 0, -2.58), Vector3( - 0.97, 0, 2.57), Vector3(5.54, 0, 1.66)] if map_id == 2 else [Vector3(-5.9, 0, 1.03), Vector3(0.02, 0, -2.59), Vector3(5.55, 0, 2.24)]
	for i in range(marks.size()):
		var patron: Node3D = NPC.new()
		add_child(patron)
		patron.position = marks[i]
		patron.scale = Vector3.ONE * 1.02
		patron.build(self, i + 1, false, false)
		patron.name = ["DepotClerk", "Commuter", "StreetVendor"][i]
		cast.append(patron)

func install_tram(root: Node3D, x: float, crossing: float) -> void :
	box(Vector3(0, 0.41, 0), Vector3(0.87, 0.68, 1.51), Color("#923e58"), root, 0.32)
	box(Vector3(0, 0.77, 0), Vector3(0.92, 0.14, 1.61), CREAM, root, 0.38)
	box(Vector3(0, 0.225, 0), Vector3(0.91, 0.114, 1.57), NIGHT_INK, root, 0.39)
	for side in [-1, 1]:
		box(Vector3(0.443 * side, 0.31, 0), Vector3(0.031, 0.04, 1.48), COPPER, root, 0.57)
		for j in range(3):
			var z: = - 0.46 + float(j) * 0.45
			box(Vector3(0.441 * side, 0.515, z), Vector3(0.038, 0.35, 0.37), NIGHT_INK, root, 0.39)
			box(Vector3(0.464 * side, 0.524, z), Vector3(0.028, 0.235, 0.277), Color("#dbac7a"), root, 0.08, 0.15)
		for zz in [ - 0.47, 0.47]:
			var w: = Node3D.new()
			root.add_child(w)
			w.position = Vector3(0.349 * side, 0.12, zz)
			var tire: = cylinder(Vector3.ZERO, 0.125, 0.08, NIGHT_INK, w, 0.42)
			tire.rotation.z = PI * 0.5
			box(Vector3(side * 0.046, 0, 0), Vector3(0.017, 0.175, 0.028), COPPER, w, 0.56)
			wheels.append(w)
	for face_dir in [-1, 1]:
		var face: = round_piece(Vector3(0, 0.4, face_dir * 0.766), Vector3(0.16, 0.168, 0.049), CREAM, root, 0.24, 0.22)
		tram_nose.append(face)
		box(Vector3(0, 0.551, face_dir * 0.768), Vector3(0.54, 0.2, 0.023), NIGHT_INK, root, 0.19)
		box(Vector3(0, 0.66, face_dir * 0.784), Vector3(0.31, 0.078, 0.017), COPPER, root, 0.46)
	for at_x in [x - 0.76, x + 0.76]:
		var stand: = Vector3(at_x, 0.45, crossing + 0.5)
		cylinder(stand - Vector3.UP * 0.23, 0.074, 0.45, NIGHT_INK, self, 0.43)
		var arm: = Node3D.new()
		add_child(arm)
		arm.position = stand
		var facing: = 1.0 if at_x < x else -1.0
		for j in range(4):
			box(Vector3(facing * (0.081 + j * 0.135), 0, 0), Vector3(0.134, 0.061, 0.066), CREAM if j % 2 == 0 else HOLD, arm, 0.25)
		gate_arms.append(arm)

func reset_stage() -> void :
	reset_cast()
	wheel_clock = 0
	last_coordinate = 2.9
	previous_state = -1
	gate_angle = 0
	set_clock = 0
	if is_instance_valid(bell): bell.stop()

func update_stage(delta: float) -> void :
	set_clock += delta
	for npc in cast: npc.animate(delta)

func show_crossing(z: float, state: int, delta: float) -> void :
	var movement: = z - last_coordinate
	wheel_clock += movement / 0.125
	last_coordinate = z
	for w in wheels: w.rotation.x = wheel_clock
	if absf(movement) > 0.0003:
		for j in range(tram_nose.size()):
			var active: = (movement > 0) == (j == 1)
			var material: = tram_nose[j].material_override as StandardMaterial3D
			material.emission_enabled = active
			material.emission = CREAM
			material.emission_energy_multiplier = 0.58
	var angle: = 0.0 if state == 2 else (0.52 if state == 1 else 1.4)
	gate_angle = move_toward(gate_angle, angle, delta * 6.0)
	for i in range(gate_arms.size()): gate_arms[i].rotation.z = (1.0 if i == 0 else -1.0) * gate_angle
	if state != previous_state and state == 1: bell.play()
	previous_state = state

func passing_bell() -> AudioStreamWAV:
	var wav: = AudioStreamWAV.new()
	wav.mix_rate = 22050
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	var data: = PackedByteArray()
	data.resize(13000)
	for i in range(data.size() / 2):
		var t: = i / 22050.0
		var v: = 0.55 * sin(TAU * 686 * t) * exp( - t * 15.0) + 0.2 * sin(TAU * 1230 * t) * exp( - t * 28.0)
		data.encode_s16(i * 2, int(v * minf(1.0, t * 980) * 31000))
	wav.data = data
	return wav
