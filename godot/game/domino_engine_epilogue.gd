extends Node3D

const Art = preload("res://game/art.gd")
const SIGNAL_HOLD: = 0.34
const FLIGHT: = 1.38
const TRAIL_HOLD: = 0.36
const DIRECTIONS: Array[Vector2] = [
	Vector2(-1.0, - 0.19), Vector2( - 0.77, 0.48), Vector2( - 0.54, - 0.79), Vector2( - 0.21, -1.0), 
	Vector2(0.21, 0.98), Vector2(0.54, - 0.79), Vector2(0.77, 0.48), Vector2(1.0, - 0.19)]
var state: = "waiting"
var elapsed: = 0.0
var low_motion: = false
var members: Array[Node3D] = []
var origins: Array[Vector3] = []
var trails: Array[Array] = []

func prepare(cast: Array[Node3D], colors: Array[Color]) -> void :
	members.assign(cast)
	for i in range(cast.size()):
		origins.append(cast[i].position)
		var wake: Array[MeshInstance3D] = []
		for k in range(6):
			var size: = lerpf(0.085, 0.035, float(k) / 5.0)
			var bead: = Art.box(self, Vector3.ZERO, Vector3.ONE * size, colors[i], 0.1)
			var material: = bead.material_override as StandardMaterial3D
			material.emission_enabled = true
			material.emission = colors[i]
			material.emission_energy_multiplier = 0.45
			bead.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bead.hide()
			wake.append(bead)
		trails.append(wake)

func begin(reduced: bool) -> void :
	if state != "waiting": return
	low_motion = reduced
	elapsed = 0.0
	state = "signal"

func path(i: int, t: float) -> Vector3:
	var heading: = DIRECTIONS[i].normalized()
	var ease: = t * t * (1.7 - 0.7 * t)
	var distance: = lerpf(14.0, 17.0, absf(heading.x)) * ease
	return origins[i] + Vector3(heading.x * distance, 11.1 * pow(t, 1.65) + sin(t * PI) * 1.35, heading.y * distance)

func settle() -> void :
	state = "settled"
	for rig in members: rig.hide()
	for ribbon in trails:
		for bead in ribbon: bead.hide()

func step(delta: float) -> void :
	if state == "waiting" or state == "settled": return
	elapsed += delta
	if elapsed < SIGNAL_HOLD: return
	var age: = elapsed - SIGNAL_HOLD
	if age > FLIGHT + TRAIL_HOLD:
		settle()
		return
	state = "flight"
	for i in range(members.size()):
		var member: = members[i]
		var t: = clampf((age - float(i % 3) * 0.028) / FLIGHT, 0.0, 1.0)
		if low_motion:

			member.hide()
			for k in range(trails[i].size()):
				var bead: MeshInstance3D = trails[i][k]
				bead.position = path(i, 0.28 + float(k) * 0.056)
				bead.show()
			continue
		member.position = path(i, t)
		member.rotation.z = DIRECTIONS[i].x * minf(0.24, t * 0.7)
		member.visible = t < 1.0
		for k in range(trails[i].size()):
			var bead: MeshInstance3D = trails[i][k]
			var sample: float = (age - 0.06 - float(i % 3) * 0.028 - float(k) * 0.038) / FLIGHT
			bead.visible = sample > 0.0 and sample < 1.0
			if bead.visible: bead.position = path(i, sample)
