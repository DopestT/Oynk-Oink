extends Node3D

const Art = preload("res://game/art.gd")
const LENGTH: = 0.145
var age: = LENGTH
var slash: Node3D
var shards: Array[MeshInstance3D] = []
var material: StandardMaterial3D
var sound: AudioStreamPlayer
var camera: Camera3D
var direction: = Vector3.RIGHT
var strikes: = 0

func setup(view: Camera3D) -> void :
	camera = view
	slash = Node3D.new()
	add_child(slash)
	material = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for i in range(3):
		var size: = Vector3(0.085, 0.055, 0.56 if i == 0 else 0.36)
		var piece: = Art.box(slash, Vector3(0, 0, 0), size, Color.WHITE)
		piece.material_override = material
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.rotation.y = (i - 1) * 0.78
		shards.append(piece)
	sound = AudioStreamPlayer.new()
	sound.stream = make_strike()
	sound.volume_db = -3.5
	add_child(sound)
	reset()

func make_strike() -> AudioStreamWAV:
	var wav: = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 44100
	var data: = PackedByteArray()
	data.resize(int(wav.mix_rate * 0.22) * 2)
	var rng: = RandomNumberGenerator.new()
	rng.seed = 5403
	var old_noise: = 0.0
	for i in range(data.size() / 2):
		var t: = float(i) / wav.mix_rate
		var onset: = minf(1.0, t / 0.0015)
		var noise: = rng.randf_range(-1, 1)
		var click: = (noise - old_noise) * 0.21 * exp( - t * 215.0)
		old_noise = noise
		var phase: = TAU * (98.0 * t + 103.0 * (1.0 - exp( - t * 62.0)) / 62.0)
		var weight: = (0.59 * sin(phase) + 0.22 * sin(phase * 2.0)) * exp( - t * 32.0)
		var steel: = (0.12 * sin(TAU * 812 * t) + 0.08 * sin(TAU * 1237 * t)) * exp( - t * 42.0)
		data.encode_s16(i * 2, int(clampf(onset * (click + weight + steel), - 0.93, 0.93) * 32767))
	wav.data = data
	return wav

func hit(point: Vector3, heading: Vector3) -> void :
	strikes += 1
	direction = heading
	slash.global_position = point + Vector3(0, 0.06, 0)
	slash.rotation.y = atan2(heading.x, heading.z)
	age = 0.0
	sound.play()
	draw(0.0)

func tick(delta: float, motion: bool) -> void :
	age = minf(LENGTH, age + delta)
	var left: = 1.0 - age / LENGTH
	draw(1.0 - left)
	if motion and age < LENGTH:
		var sweep: = sin(TAU * age / LENGTH * 0.76) * left * left
		camera.h_offset = - 0.26 * direction.x * sweep
		camera.v_offset = 0.16 * sweep
	else:
		camera.h_offset = 0.0
		camera.v_offset = 0.0

func draw(fraction: float) -> void :
	slash.visible = age < LENGTH
	if not slash.visible:
		return
	material.albedo_color = Color(1.0, 0.84, 0.41, (1.0 - fraction) * (1.0 - fraction))
	for i in range(shards.size()):
		var dir: = Basis(Vector3.UP, shards[i].rotation.y) * Vector3.FORWARD
		shards[i].position = dir * (0.1 + 0.45 * fraction)
		shards[i].scale = Vector3.ONE * (0.78 + 0.9 * fraction)

func reset() -> void :
	age = LENGTH
	strikes = 0
	slash.hide()
	sound.stop()
	camera.h_offset = 0.0
	camera.v_offset = 0.0
