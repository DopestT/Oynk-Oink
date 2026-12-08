extends Node3D

const Art = preload("res://game/art.gd")
const NIGHT: = Color("#211933")
const BRASS: = Color("#e4a76d")
const CREAM: = Color("#ffe0a7")
const BERRY: = Color("#bc496e")
const PLUM: = Color("#714363")
const HUES: = [Color("#fcb368"), Color("#68dbd0"), Color("#ef86ca")]

var crowd: Array[Node3D] = []
var arms: Array[Node3D] = []
var lanes: Array[MeshInstance3D] = []
var marquee: Label3D
var movement: = 0.0
var cue: = "idle"
var cue_age: = 3.0
var cue_origin: = 0.0
var linked: = 0
var finished: = false
var last_hit: = -1
var wheel: Node3D

func build() -> void :
	name = "FestivalArt"
	Art.box(self, Vector3(0, - 0.62, - 0.52), Vector3(18.7, 0.46, 11.7), Color("#2b2234"))
	Art.box(self, Vector3(0, - 0.37, 4.6), Vector3(16.32, 0.32, 0.23), Color("#493045"))
	Art.box(self, Vector3(0, - 0.15, 4.58), Vector3(16.38, 0.088, 0.22), BRASS, 0.35)
	for x in [-6.65, -4.43, -2.21, 0, 2.21, 4.43, 6.65]:
		lantern(Vector3(x, - 0.25, 4.72), 0.82)
	for wing in [-1, 1]:
		for z in [-2.81, 2.85]:
			var p: = Vector3(7.89 * wing, 0.03, z)
			Art.box(self, p + Vector3.UP * 0.21, Vector3(0.32, 0.47, 0.29), NIGHT)
			lantern(p + Vector3.UP * 0.57, 0.79)
		Art.box(self, Vector3(8.05 * wing, - 0.15, 0), Vector3(0.12, 0.27, 9.43), BRASS, 0.41)
	make_wheel()
	Art.box(self, Vector3(0, 0.82, -4.4), Vector3(15.9, 1.62, 0.72), NIGHT)
	Art.box(self, Vector3(0, 0.24, -3.88), Vector3(15.8, 0.42, 1.04), PLUM)
	Art.box(self, Vector3(0, 0.45, -3.43), Vector3(15.9, 0.11, 0.14), BRASS, 0.43)
	for wing in [-1, 1]:
		for j in range(2):
			booth(wing * (4.78 + j * 1.88), [BERRY, Color("#427d81")][j])
		for i in range(3):
			guest(Vector3(wing * (1.94 + i * 0.9), 0.44, -3.53 - 0.15 * (i % 2)), HUES[(i + wing + 3) % 3], i + wing * 2)
		for i in range(8):
			var p: = Vector3(wing * (1.99 + i * 0.74), 2.3 + sin(i * 0.49) * 0.3, -3.83)
			Art.oval(self, p, Vector3(0.085, 0.11, 0.079), CREAM, 0.24, 0.68)
			var x: = float(wing) * (0.9 + i * 0.88)
			Art.box(self, Vector3(x, 0.41, 4.28), Vector3(0.65, 0.25, 0.09), PLUM)
			Art.oval(self, Vector3(x, 0.61, 4.28), Vector3(0.074, 0.067, 0.066), BRASS, 0.35, 0.3)
	Art.box(self, Vector3(0, 1.45, -4.05), Vector3(3.16, 2.21, 0.55), NIGHT)
	Art.box(self, Vector3(0, 2.63, -3.93), Vector3(3.44, 0.19, 0.76), BERRY)
	Art.box(self, Vector3(0, 2.53, -3.53), Vector3(3.14, 0.044, 0.047), BRASS, 0.53)
	Art.box(self, Vector3(0, 1.64, -3.7), Vector3(2.4, 1.3, 0.29), PLUM, 0.3)
	Art.box(self, Vector3(0, 0.86, -3.67), Vector3(2.91, 0.13, 0.37), BRASS, 0.38)
	for i in range(3):
		var p: = Vector3((i - 1) * 0.71, 1.52, -3.511)
		Art.box(self, p, Vector3(0.59, 1.16, 0.1), NIGHT)
		lanes.append(Art.box(self, p + Vector3(0, 0, 0.057), Vector3(0.35, 0.92, 0.025), HUES[i].darkened(0.66)))
		for y in [1.15, 1.88]:
			Art.oval(self, Vector3(p.x, y, -3.407), Vector3(0.068, 0.061, 0.05), BRASS, 0.48)
	for x in [-1.45, 1.45]:
		Art.box(self, Vector3(x, 1.44, -3.65), Vector3(0.12, 2.0, 0.16), BRASS, 0.46)
		Art.oval(self, Vector3(x, 2.54, -3.56), Vector3(0.115, 0.13, 0.11), CREAM, 0.14, 0.55)
	marquee = Label3D.new()
	marquee.font_size = 55
	marquee.pixel_size = 0.0067
	marquee.outline_size = 6
	marquee.modulate = CREAM
	add_child(marquee)
	marquee.position = Vector3(0, 2.34, -3.43)
	reset()

func lantern(p: Vector3, scale_factor: float) -> void :
	Art.box(self, p, Vector3(0.32, 0.32, 0.24) * scale_factor, NIGHT)
	var glow: = Art.box(self, p + Vector3(0, 0, 0.12) * scale_factor, Vector3(0.218, 0.227, 0.027) * scale_factor, BRASS, 0.28)
	var mat: = glow.material_override as StandardMaterial3D
	mat.emission_enabled = true
	mat.emission = Color("#ffac53")
	mat.emission_energy_multiplier = 0.85
	Art.box(self, p + Vector3(0, 0.19, 0) * scale_factor, Vector3(0.39, 0.064, 0.31) * scale_factor, BRASS, 0.5)
	Art.box(self, p + Vector3(0, 0, 0.151) * scale_factor, Vector3(0.028, 0.24, 0.023) * scale_factor, NIGHT)

func make_wheel() -> void :
	var anchor: = Vector3(0, 2.16, -5.49)
	for side in [-1, 1]:
		var brace: = Art.box(self, anchor + Vector3(side * 0.66, - 0.97, - 0.05), Vector3(0.12, 2.25, 0.16), Color("#936347"), 0.48)
		brace.rotation.z = - side * 0.43
	wheel = Node3D.new()
	add_child(wheel)
	wheel.position = anchor
	var rim: = TorusMesh.new()
	rim.inner_radius = 1.29
	rim.outer_radius = 1.34
	rim.rings = 32
	rim.ring_segments = 8
	var rail: = Art.shape(wheel, rim, Vector3.ZERO, BRASS, 0.42, 0.12)
	rail.rotation.x = PI * 0.5
	Art.oval(wheel, Vector3.ZERO, Vector3(0.17, 0.17, 0.12), CREAM, 0.26, 0.4)
	for i in range(12):
		var angle: = i * TAU / 12
		var r: = Vector3(cos(angle), sin(angle), 0)
		var arm: = Art.box(wheel, r * 0.64, Vector3(1.24, 0.032, 0.031), Color("#bb8550"), 0.46)
		arm.rotation.z = angle
		Art.oval(wheel, r * 1.33 + Vector3(0, 0, 0.06), Vector3(0.071, 0.071, 0.05), CREAM, 0.2, 0.65)
	for i in range(6):
		var angle: = i * TAU / 6
		var r: = Vector3(cos(angle), sin(angle), 0)
		Art.oval(wheel, r * 1.36 + Vector3(0, 0, 0.075), Vector3(0.158, 0.116, 0.112), HUES[i % 3], 0.29, 0.25)

func booth(x: float, tone: Color) -> void :
	Art.box(self, Vector3(x, 0.97, -4.03), Vector3(1.61, 1.12, 0.76), tone.darkened(0.15))
	Art.box(self, Vector3(x, 1.14, -3.59), Vector3(1.28, 0.62, 0.06), NIGHT)
	Art.box(self, Vector3(x, 0.83, -3.49), Vector3(1.72, 0.13, 0.26), BRASS, 0.29)
	for j in range(7):
		var strip: = Art.box(self, Vector3(x - 0.72 + float(j) * 0.24, 1.7, -3.91), Vector3(0.221, 0.085, 0.99), tone if j % 2 == 0 else CREAM)
		strip.rotation.x = 0.24
	for j in range(3):
		Art.oval(self, Vector3(x - 0.44 + j * 0.44, 0.98, -3.53), Vector3(0.093, 0.115, 0.078), CREAM, 0.17, 0.18)

func guest(at: Vector3, jacket: Color, index: int) -> void :
	var actor: = Node3D.new()
	add_child(actor)
	actor.position = at
	actor.rotation.y = index * 0.077
	actor.set_meta("rest", at)
	var skin: = Color("#d49b9c").lerp(Color("#f8b59e"), float(posmod(index, 4)) * 0.22)
	Art.oval(actor, Vector3(0, 0.26, 0), Vector3(0.23, 0.25, 0.18), jacket)
	Art.oval(actor, Vector3(0, 0.57, 0.018), Vector3(0.21, 0.18, 0.16), skin)
	Art.oval(actor, Vector3(0, 0.522, 0.162), Vector3(0.099, 0.074, 0.077), skin.lightened(0.15))
	for s in [-1, 1]:
		var ear: = Art.oval(actor, Vector3(s * 0.144, 0.71, 0.005), Vector3(0.073, 0.108, 0.068), skin)
		ear.rotation.z = - float(s) * 0.29
		Art.oval(actor, Vector3(s * 0.077, 0.588, 0.158), Vector3(0.023, 0.028, 0.022), NIGHT)
	var wave: = Node3D.new()
	actor.add_child(wave)
	var wave_side: = float(-1 if index % 2 == 0 else 1)
	wave.position = Vector3(0.17 * wave_side, 0.35, 0.04)
	wave.scale.x = wave_side
	wave.set_meta("side", wave_side)
	Art.oval(wave, Vector3(0.1, - 0.025, 0), Vector3(0.13, 0.066, 0.071), jacket)
	Art.oval(wave, Vector3(0.209, - 0.025, 0.015), Vector3(0.064, 0.062, 0.064), skin)
	crowd.append(actor)
	arms.append(wave)

func reset() -> void :
	linked = 0
	finished = false
	last_hit = -1
	cue = "idle"
	cue_age = 3.0
	cue_origin = 0.0
	marquee.text = "OYNKOPOLIS FEST"
	for i in range(lanes.size()):
		var mat: = lanes[i].material_override as StandardMaterial3D
		mat.albedo_color = HUES[i].darkened(0.66)
		mat.emission_enabled = false

func react(pad: int, world_x: = 0.0) -> void :
	cue = "brace" if pad < 0 else "cheer"
	cue_age = 0.0
	cue_origin = world_x
	if pad < 0:
		return
	last_hit = pad
	linked += 1
	var mat: = lanes[pad].material_override as StandardMaterial3D
	mat.albedo_color = HUES[pad]
	mat.emission = HUES[pad]
	mat.emission_enabled = true
	mat.emission_energy_multiplier = 0.64
	if linked == 3:
		marquee.text = "ENCORE!"
		cue = "encore"

func curtain_call() -> void :
	finished = true
	marquee.text = "FESTIVAL CLEARED"
	cue = "clear"
	cue_age = 0.0

func animate(delta: float, reduced: bool) -> void :
	movement += delta
	if not reduced:
		wheel.rotation.z += delta * (0.27 if linked == 3 else 0.12)
	cue_age += delta
	for i in range(crowd.size()):
		var actor: = crowd[i]
		var at: Vector3 = actor.get_meta("rest")
		var side: float = arms[i].get_meta("side")
		var offset: = float(i) * 0.61
		var pulse_dist: = absf(at.x - cue_origin)
		var t: = cue_age - 0.035 * pulse_dist - float(i % 3) * 0.065
		var lift: = 0.0
		var lean: = 0.0
		var wave: = 0.12 * side
		if not reduced:
			lift = 0.005 * sin(movement * 2.1 + offset)
			lean = 0.032 * sin(movement * 1.45 + offset)
			if cue == "brace" and t >= 0.0 and t < 0.58:
				var flinch: = sin(PI * clampf(t / 0.58, 0.0, 1.0)) * maxf(0.28, 1.0 - pulse_dist * 0.11)
				lean -= 0.22 * flinch
				lift -= 0.075 * flinch
				wave += side * 0.35 * flinch
			elif cue in ["cheer", "encore", "clear"] and t >= 0.0 and t < 1.48:
				var envelope: = minf(t * 13.0, 1.0) * (1.0 - smoothstep(0.52, 1.48, t))
				var upbeat: = maxf(0.0, sin(t * 14.2 + offset))
				lift += envelope * upbeat * (0.105 if cue == "cheer" else 0.15)
				wave += side * envelope * (0.53 + upbeat * 0.31)
				lean += envelope * 0.11 * sin(t * 12.0 + offset)
		actor.position = at + Vector3.UP * lift
		actor.rotation.x = lean
		arms[i].rotation.z = wave
