extends RefCounted
# Chunky, hand-made looking meshes built in code: rounded boxes with bevelled
# edges, a slight lean and wobble, and painted vertex colour (lighter on top,
# darker toward the bottom). All original, no imported assets.

static func painted(roughness := 0.78) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = roughness
	m.albedo_texture = brush()
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE*0.35
	return m

static var _brush: NoiseTexture2D
static func brush() -> NoiseTexture2D:
	if _brush: return _brush
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.03
	n.fractal_octaves = 3
	n.seed = 3
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.88,0.88,0.9))
	ramp.set_color(1, Color(1.04,1.03,1.0))
	_brush = NoiseTexture2D.new()
	_brush.width = 256
	_brush.height = 256
	_brush.seamless = true
	_brush.noise = n
	_brush.color_ramp = ramp
	return _brush

# A box of `size` with edges rounded by `r`. `lean` shears the top sideways,
# `taper` shrinks the top, `wobble` jitters vertices for a hand-built feel.
# Detail: 1 = a two-step round bevel (300 triangles), 0 = one chamfer step
# (108), -1 = a plain box (12). The default picks by size so small trim stays
# cheap. `cull` lists outward directions whose faces nobody sees (the bottom,
# the back of a building); those triangles are left out.
static var _cache := {}

static func rounded(size: Vector3, r: float, top: Color, side: Color, lean := Vector2.ZERO,
		taper := 0.0, wobble := 0.0, seed := 1, detail := 9, cull: Array = []) -> ArrayMesh:
	var small := minf(size.x, minf(size.y, size.z))
	var big := maxf(size.x, maxf(size.y, size.z))
	if detail == 9:
		detail = -1 if big < 0.45 else (0 if small < 0.25 or r < 0.08 else 1)
	var key := ""
	if lean == Vector2.ZERO and taper == 0.0 and wobble == 0.0:
		key = "%s|%s|%s|%s|%d|%s" % [size, r, top, side, detail, cull]
		if _cache.has(key): return _cache[key]
	r = minf(r, small*0.49)
	var box := BoxMesh.new()
	box.size = size
	var subdivisions := 4 if detail == 1 else (2 if detail == 0 else 0)
	box.subdivide_width = subdivisions
	box.subdivide_height = subdivisions
	box.subdivide_depth = subdivisions
	if detail < 0: r = 0.0
	var arrays := box.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var flat_normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	var colors := PackedColorArray()
	colors.resize(verts.size())
	var h := size*0.5
	var inner := h - Vector3.ONE*r
	var rng := RandomNumberGenerator.new()
	for i in range(verts.size()):
		var p := verts[i]
		if detail >= 0:
			p = Vector3(remap_edge(p.x, h.x, inner.x, r, detail), remap_edge(p.y, h.y, inner.y, r, detail), remap_edge(p.z, h.z, inner.z, r, detail))
		# Points past the flat middle are pushed onto a quarter circle.
		var q := Vector3(clampf(p.x,-inner.x,inner.x), clampf(p.y,-inner.y,inner.y), clampf(p.z,-inner.z,inner.z))
		var d := p - q
		var n := d.normalized() if d.length() > 0.0001 else flat_normals[i]
		var out := q + n*r
		var t := (out.y + h.y)/size.y
		out.x *= 1.0 - taper*t
		out.z *= 1.0 - taper*t
		out.x += lean.x*t
		out.z += lean.y*t
		if wobble > 0:
			rng.seed = hash(Vector3i(roundi(p.x*50), roundi(p.y*50), roundi(p.z*50))) + seed
			out += Vector3(rng.randf_range(-1,1), rng.randf_range(-1,1), rng.randf_range(-1,1))*wobble
		verts[i] = out
		normals[i] = n
		var shade := lerpf(0.62, 1.0, clampf(t*1.15, 0.0, 1.0))
		var c := top if n.y > 0.55 else side
		colors[i] = Color(c.r*shade, c.g*shade, c.b*shade) if n.y <= 0.55 else c
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TANGENT] = null
	if cull.size() > 0:
		var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var kept := PackedInt32Array()
		for t in range(0, idx.size(), 3):
			var n := (normals[idx[t]] + normals[idx[t+1]] + normals[idx[t+2]]).normalized()
			var hidden := false
			for d: Vector3 in cull:
				if n.dot(d) > 0.6: hidden = true
			if not hidden:
				kept.append(idx[t]); kept.append(idx[t+1]); kept.append(idx[t+2])
		arrays[Mesh.ARRAY_INDEX] = kept
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if key != "": _cache[key] = mesh
	return mesh

# Detail 1 has six rows per side (subdivide 4), detail 0 four (subdivide 2):
# the outer rows move to the edge and bevel, the middle ones mark where the
# flat face ends.
static func remap_edge(v: float, h: float, inner: float, r: float, detail: int) -> float:
	var s := absf(v)/h
	var out := inner
	if s > 0.99: out = h
	elif detail == 1 and s > 0.5: out = inner + 0.5*r
	return out*signf(v)

# A rounded cylinder-ish blob (barrels, planters, tanks), painted the same way.
static func barrel(radius: float, height: float, top: Color, side: Color, sides := 14) -> ArrayMesh:
	var key := "b%s|%s|%s|%s|%d" % [radius, height, top, side, sides]
	if _cache.has(key): return _cache[key]
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius*1.04
	cyl.height = height
	cyl.radial_segments = sides
	cyl.rings = 2
	var arrays := cyl.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var colors := PackedColorArray()
	colors.resize(verts.size())
	for i in range(verts.size()):
		var t := (verts[i].y + height*0.5)/height
		# A gentle bulge in the middle.
		var bulge := 1.0 + 0.06*sin(PI*t)
		verts[i].x *= bulge
		verts[i].z *= bulge
		var shade := lerpf(0.66, 1.0, t)
		var c := top if normals[i].y > 0.6 else side
		colors[i] = c if normals[i].y > 0.6 else Color(c.r*shade, c.g*shade, c.b*shade)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TANGENT] = null
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_cache[key] = mesh
	return mesh

static func place(parent: Node3D, mesh: Mesh, at: Vector3, mat: Material, yaw := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	parent.add_child(m)
	m.position = at
	m.rotation.y = yaw
	return m
