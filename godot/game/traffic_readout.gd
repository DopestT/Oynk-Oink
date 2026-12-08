extends Node3D

const Art = preload("res://game/art.gd")
enum Cue{NONE, SELECTED, BLOCKED, ROUTED, DOCKED, CLEARED}
const MINT: = Color("#79fae1")
const AMBER: = Color("#ffdc91")
const RED: = Color("#ff8d98")
var cue: = Cue.NONE
var board: Node3D
var arrow: Node3D
var cross: Node3D
var dock_ring: MeshInstance3D
var panel: PanelContainer
var label: Label
var style: = StyleBoxFlat.new()

func build(junction: Vector3, receiver: Vector3) -> void :
	board = Node3D.new()
	add_child(board)
	board.position = junction + Vector3(0.16, 0.077, 1.02)
	var backdrop: = Art.box(board, Vector3(0, 0, 0), Vector3(1.16, 0.035, 0.72), Color("#162431"))
	backdrop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arrow = Node3D.new()
	board.add_child(arrow)
	arrow.rotation.y = atan2(junction.z - receiver.z, receiver.x - junction.x)
	bar(arrow, Vector3( - 0.12, 0.035, 0), Vector3(0.53, 0.04, 0.105), 0.0, AMBER)
	bar(arrow, Vector3(0.2, 0.035, 0.098), Vector3(0.35, 0.04, 0.105), 0.66, AMBER)
	bar(arrow, Vector3(0.2, 0.035, - 0.098), Vector3(0.35, 0.04, 0.105), - 0.66, AMBER)
	cross = Node3D.new()
	board.add_child(cross)
	bar(cross, Vector3(0, 0.035, 0), Vector3(0.64, 0.04, 0.12), PI / 4, RED)
	bar(cross, Vector3(0, 0.035, 0), Vector3(0.64, 0.04, 0.12), - PI / 4, RED)
	dock_ring = MeshInstance3D.new()
	var ring: = TorusMesh.new()
	ring.inner_radius = 0.61
	ring.outer_radius = 0.76
	ring.rings = 24
	ring.ring_segments = 8
	dock_ring.mesh = ring
	dock_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material: = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = MINT
	dock_ring.material_override = material
	add_child(dock_ring)
	dock_ring.position = receiver + Vector3.UP * 0.084
	present(Cue.NONE)

func bar(parent: Node3D, at: Vector3, dims: Vector3, angle: float, color: Color) -> void :
	var line: = Art.box(parent, at, dims, color)
	line.rotation.y = angle
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(line.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

func mount(hud: VBoxContainer) -> void :
	var row: = HBoxContainer.new()
	hud.add_child(row)
	hud.move_child(row, 2)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel = PanelContainer.new()
	row.add_child(panel)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	style.bg_color = Color("#192a3e")
	style.set_corner_radius_all(8)
	style.set_border_width_all(2)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	panel.add_theme_stylebox_override("panel", style)
	label = Label.new()
	label.add_theme_font_size_override("font_size", 20)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(label)
	present(cue)

func present(next: Cue) -> void :
	cue = next
	board.visible = next in [Cue.SELECTED, Cue.BLOCKED, Cue.ROUTED]
	arrow.visible = next in [Cue.SELECTED, Cue.ROUTED]
	cross.visible = next == Cue.BLOCKED
	dock_ring.visible = next in [Cue.DOCKED, Cue.CLEARED]
	for strip in arrow.get_children():
		(strip.material_override as StandardMaterial3D).albedo_color = MINT if next == Cue.ROUTED else AMBER
	if panel == null:
		return
	panel.visible = next != Cue.NONE
	var tint: = AMBER
	match next:
		Cue.NONE: label.text = ""
		Cue.SELECTED: label.text = "JUNCTION SET"
		Cue.BLOCKED:
			label.text = "STRAIGHT TRACK BLOCKED"
			tint = RED
		Cue.ROUTED:
			label.text = "CARGO REDIRECTED"
			tint = MINT
		Cue.DOCKED:
			label.text = "RECEIVER ONLINE"
			tint = MINT
		Cue.CLEARED:
			label.text = "CORE RECOVERED"
			tint = MINT
	style.border_color = tint
	label.add_theme_color_override("font_color", tint)
