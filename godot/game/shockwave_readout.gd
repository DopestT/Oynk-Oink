extends Node3D

const Art = preload("res://game/art.gd")
const LENGTH: = 0.31
var ring: MeshInstance3D
var material: StandardMaterial3D
var age: = LENGTH
var reach: = 0.0

func _ready() -> void :
	var outline: = TorusMesh.new()
	outline.inner_radius = 0.92
	outline.outer_radius = 1.0
	outline.rings = 42
	outline.ring_segments = 8
	ring = Art.shape(self, outline, Vector3.ZERO, Color("#ffe1a1"))
	material = ring.material_override as StandardMaterial3D
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	reset()

func strike(at: Vector3, range_limit: float, reduced: bool) -> void :
	age = 0.0
	reach = range_limit
	position = Vector3(at.x, 0.065, at.z)
	ring.show()
	draw_pose(reduced)

func reset() -> void :
	age = LENGTH
	ring.hide()

func advance(delta: float, reduced: bool) -> void :
	if not ring.visible:
		return
	age += delta
	if age >= LENGTH:
		reset()
		return
	draw_pose(reduced)

func draw_pose(reduced: bool) -> void :
	var t: = clampf(age / LENGTH, 0.0, 1.0)
	var radius: = reach if reduced else lerpf(0.64, reach, 1.0 - pow(1.0 - t, 2.3))
	ring.scale = Vector3(radius, 0.35, radius)
	material.albedo_color = Color(0.99, 0.79, 0.37, (0.39 if reduced else 0.9) * (1.0 - smoothstep(0.23, 1.0, t)))
