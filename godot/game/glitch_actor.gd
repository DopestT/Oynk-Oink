extends "res://game/porkchop_actor.gd"

const GlitchAsset = preload("res://art/Glitch.glb")
const IDLE_COLOR: = Color("#46c0db")
const PASS_COLOR: = Color("#74fae7")
const WARN_COLOR: = Color("#f4a38c")
var visor: Array[StandardMaterial3D] = []
var tint_clock: = 0.0
var tint: = IDLE_COLOR
var pulses: = 0
var interrupts: = 0

func actor_model() -> PackedScene:
	return GlitchAsset

func _ready() -> void :
	super._ready()
	for member in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: = member as MeshInstance3D
		for i in range(mesh.mesh.get_surface_count()):
			var material: = mesh.mesh.surface_get_material(i) as StandardMaterial3D
			if is_instance_valid(material) and material.resource_name.begins_with("Visor Channel Pixels"):
				var local: = material.duplicate() as StandardMaterial3D
				mesh.set_surface_override_material(i, local)
				visor.append(local)
	reset_signal()

func reset_signal() -> void :
	tint_clock = 0.0
	tint = IDLE_COLOR
	pulses = 0
	interrupts = 0
	reset_pose()
	paint_visor(0.0)

func confirmed_link() -> void :
	pulses += 1
	tint = PASS_COLOR
	tint_clock = 0.57
	action(&"Link", 0.66)
	paint_visor(1.0)

func lost_link() -> void :
	interrupts += 1
	tint = WARN_COLOR
	tint_clock = 0.4
	action(&"SignalLost", 0.53)
	paint_visor(1.0)

func tick_visor(delta: float) -> void :
	if tint_clock <= 0.0: return
	tint_clock = maxf(0.0, tint_clock - delta)
	paint_visor(tint_clock / 0.57)

func paint_visor(mix: float) -> void :
	for m in visor:
		m.albedo_color = IDLE_COLOR.lerp(tint, mix)
		m.emission = IDLE_COLOR.lerp(tint, mix)
		m.emission_enabled = true
		m.emission_energy_multiplier = 0.26 + 0.63 * mix
