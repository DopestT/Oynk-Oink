extends RefCounted

static func shape(parent: Node3D, mesh: Mesh, spot: Vector3, color: Color, metallic: float = 0.0, glow: float = 0.0) -> MeshInstance3D:
	var viz: = MeshInstance3D.new()
	viz.mesh = mesh
	var mat: = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metallic
	mat.roughness = 0.48
	if glow > 0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = glow
	viz.material_override = mat
	parent.add_child(viz)
	viz.position = spot
	return viz

static func box(parent: Node3D, spot: Vector3, size: Vector3, color: Color, metallic: float = 0.0) -> MeshInstance3D:
	var m: = BoxMesh.new()
	m.size = size
	return shape(parent, m, spot, color, metallic)

static func oval(parent: Node3D, spot: Vector3, size: Vector3, color: Color, metallic: float = 0.0, glow: float = 0.0) -> MeshInstance3D:
	var m: = SphereMesh.new()
	m.radial_segments = 24
	m.rings = 12
	var v: = shape(parent, m, spot, color, metallic, glow)
	v.scale = size * 2.0
	return v

static func cylinder(parent: Node3D, spot: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
	var m: = CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = 24
	return shape(parent, m, spot, color, 0.25)
