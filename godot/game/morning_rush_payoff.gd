extends Node3D

const Art = preload("res://game/art.gd")
const INK: = Color("#342934")
const AMBER: = Color("#ffd28a")
const MINT: = Color("#88edd5")
const CREAM: = Color("#ffe4b0")
const WAITING: = Color("#6b5050")
var kitchen: Array[MeshInstance3D] = []
var route: Array[MeshInstance3D] = []
var board: Label3D
var completed: = false
var arrival: = false
var lit_tiles: = 0
var lit_track: = 0
var route_is_express: = false

func build(rail_start: Vector3, rail_end: Vector3, sign: Label3D) -> void :
	board = sign
	for i in range(5):
		kitchen.append(Art.box(self, Vector3(-3.02 + i * 0.62, 0.065, - 0.12), Vector3(0.38, 0.035, 0.11), WAITING))
	var across: = (rail_end - rail_start).normalized().cross(Vector3.UP) * 0.34
	for i in range(8):
		var at: = rail_start.lerp(rail_end, float(i + 1) / 8.0) + across + Vector3.UP * 0.055
		var marker: = Art.box(self, at, Vector3(0.11, 0.075, 0.11), WAITING)
		marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		route.append(marker)
	reset_show()

func lamp(mesh: MeshInstance3D, active: bool, tint: Color) -> void :
	var mat: = mesh.material_override as StandardMaterial3D
	mat.albedo_color = tint if active else WAITING
	mat.emission_enabled = active
	mat.emission = tint
	mat.emission_energy_multiplier = 0.35

func set_board(words: String, tint: Color) -> void :
	board.text = words
	board.modulate = tint
	board.outline_modulate = INK

func set_chain(count: int) -> void :
	var next: = clampi(count, 0, kitchen.size())
	if next == lit_tiles: return
	lit_tiles = next
	for i in range(kitchen.size()):
		lamp(kitchen[i], i < lit_tiles, AMBER)

func follow_route(fraction: float, express: bool) -> void :
	var next: = mini(route.size(), int(clampf(fraction, 0.0, 1.0) * route.size()))
	if next == lit_track and express == route_is_express: return
	lit_track = next
	route_is_express = express
	var tint: = AMBER if express else MINT
	for i in range(route.size()):
		lamp(route[i], i < lit_track, tint)
	if not arrival: set_board("EXPRESS EN ROUTE" if express else "ON THE WAY", tint)

func delivery_arrived(express: bool) -> void :
	arrival = true
	follow_route(1.0, express)
	set_board("EXPRESS ARRIVED" if express else "PICKUP READY", AMBER if express else MINT)

func pickup_banked(express: bool) -> void :
	completed = true
	set_board("EXPRESS EARNED" if express else "CORE RECOVERED", AMBER if express else MINT)

func reset_show() -> void :
	arrival = false
	completed = false
	lit_tiles = -1
	lit_track = -1
	route_is_express = false
	set_chain(0)
	follow_route(0.0, false)
	set_board("PICKUP WINDOW", CREAM)
