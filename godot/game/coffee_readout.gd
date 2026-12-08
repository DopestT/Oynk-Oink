extends Node3D

const Art = preload("res://game/art.gd")
const INACTIVE: = Color("#6e4940")
const ACTIVE: = Color("#72ecd6")
var plates: Array[MeshInstance3D] = []
var primed: = false
var marker: Node3D
var left: MeshInstance3D
var right: MeshInstance3D
var lit: = 0

func build() -> void :
	marker = Node3D.new()
	add_child(marker)
	var tint: = Color("#ffe0a1")
	left = Art.box(marker, Vector3( - 0.13, 0, - 0.1), Vector3(0.065, 0.028, 0.33), tint)
	right = Art.box(marker, Vector3(0.13, 0, - 0.1), Vector3(0.065, 0.028, 0.33), tint)
	for tip in [left, right]:
		var ink: = tip.material_override as StandardMaterial3D
		ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	left.rotation.y = 0.55
	right.rotation.y = - 0.55
	left.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	right.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in range(7):
		var plate: = Art.box(self, Vector3(-1.0 + i * 0.67, 0.071, 0.61), Vector3(0.28, 0.033, 0.16), INACTIVE)
		var mat: = plate.material_override as StandardMaterial3D
		mat.emission = ACTIVE
		mat.emission_enabled = false
		plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		plates.append(plate)
	reset()

func wind(at: Vector3, heading: Vector3) -> void :
	var floor_at: = at + heading * 0.59
	marker.position = Vector3(floor_at.x, 0.104, floor_at.z)
	marker.rotation.y = atan2(heading.x, heading.z)
	marker.show()
	primed = true

func contact() -> void :
	marker.hide()
	primed = false

func fall(index: int) -> void :

	var mat: = plates[index].material_override as StandardMaterial3D
	if not mat.emission_enabled:
		lit += 1
		mat.albedo_color = ACTIVE
		mat.emission_enabled = true
		mat.emission_energy_multiplier = 1.15

func reset() -> void :
	contact()
	lit = 0
	for plate in plates:
		var mat: = plate.material_override as StandardMaterial3D
		mat.albedo_color = INACTIVE
		mat.emission_enabled = false
