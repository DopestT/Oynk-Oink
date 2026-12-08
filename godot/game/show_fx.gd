extends Node3D

const Art = preload("res://game/art.gd")
var sparks: Array[MeshInstance3D] = []
var velocity: Array[Vector3] = []
var lifetime: Array[float] = []
var ring: MeshInstance3D
var ring_time: = 0.0
var spawn_index: = 0

func _ready() -> void :
	for i in range(32):
		var color: = [Color("#80f1e1"), Color("#ffcb75"), Color("#ec8dac")][i % 3] as Color
		var v: = Art.box(self, Vector3.ZERO, Vector3(0.11, 0.09, 0.24), color, 0.27)
		var mat: = v.material_override as StandardMaterial3D
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 0.55
		v.hide()
		sparks.append(v)
		lifetime.append(0.0)
		velocity.append(Vector3.ZERO)
	var ripple: = TorusMesh.new()
	ripple.inner_radius = 0.91
	ripple.outer_radius = 1.0
	ripple.rings = 24
	ripple.ring_segments = 8
	ring = Art.shape(self, ripple, Vector3.ZERO, Color("#fcca86"), 0.2, 0.8)
	ring.hide()

func fire(spot: Vector3, amount: int, power: float, ripple: = false) -> void :
	for i in range(amount):
		var j: = spawn_index
		spawn_index = (spawn_index + 1) % sparks.size()
		var angle: = (i * 2.399963) + float(spawn_index) * 0.14
		sparks[j].position = spot
		sparks[j].show()
		sparks[j].scale = Vector3.ONE
		velocity[j] = Vector3(cos(angle) * power, (0.7 + float(i % 4) * 0.23) * power, sin(angle) * power)
		lifetime[j] = 0.47 + (i % 5) * 0.08
	if ripple:
		ring.position = Vector3(spot.x, 0.15, spot.z)
		ring.scale = Vector3.ONE * 0.15
		ring_time = 0.52
		ring.show()

func tick(delta: float) -> void :
	for i in range(sparks.size()):
		if lifetime[i] <= 0.0:
			continue
		lifetime[i] -= delta
		if lifetime[i] <= 0.0:
			sparks[i].hide()
			continue
		sparks[i].position += velocity[i] * delta
		velocity[i].y -= 7.0 * delta
		sparks[i].rotation.y += delta * 7.0
		sparks[i].scale = Vector3.ONE * minf(lifetime[i] * 3.5, 1.0)
	if ring_time > 0.0:
		ring_time -= delta
		ring.scale = Vector3.ONE * (0.15 + (1.0 - ring_time / 0.52) * 2.1)
		if ring_time <= 0.0:
			ring.hide()

func reset() -> void :
	for i in range(sparks.size()):
		sparks[i].hide()
		lifetime[i] = 0.0
	ring.hide()
	ring_time = 0.0
