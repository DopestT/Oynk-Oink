extends RefCounted
# Gear changes for the runner levels, made on a copy of a pig's mesh so the
# model files stay as they are. Truffle runs without the cane (the long brass
# stick in the left hand) and carries a small horseshoe magnet there instead,
# so the magnet trick still has something in hand. The other seven pigs run
# as they are.

const TRUFFLE := 5
# Truffle's cane: the parts in these two paints that follow the left hand.
const CANE_PAINTS := ["Satin brass", "Gold-copper edge"]
const CANE_BONE := "Hand_L"

static var stripped := {}

static func strip(model: Node3D, index: int) -> void:
	if index != TRUFFLE: return
	var mi := model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var skeleton := mi.get_node(mi.skeleton) as Skeleton3D
	var bone := skeleton.find_bone(CANE_BONE)
	if bone < 0: return
	if not stripped.has(mi.mesh.resource_path + str(mi.mesh.get_instance_id())):
		stripped[mi.mesh.resource_path + str(mi.mesh.get_instance_id())] = without_cane(mi.mesh, bone)
	mi.mesh = stripped[mi.mesh.resource_path + str(mi.mesh.get_instance_id())]
	add_magnet(skeleton, CANE_BONE)

# A copy of the mesh with the cane's triangles left out.
static func without_cane(source: Mesh, bone: int) -> ArrayMesh:
	var out := ArrayMesh.new()
	for i in range(source.get_surface_count()):
		var arrays := source.surface_get_arrays(i)
		var mat := source.surface_get_material(i)
		var name: String = mat.resource_name if mat else ""
		if name in CANE_PAINTS and arrays[Mesh.ARRAY_INDEX] != null:
			var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			var per: int = bones.size() / (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var kept := PackedInt32Array()
			for t in range(0, idx.size(), 3):
				var on_hand := 0
				for k in range(3):
					var v := idx[t+k]
					if bones[v*per] == bone and weights[v*per] > 0.5: on_hand += 1
				if on_hand < 3:
					kept.append(idx[t]); kept.append(idx[t+1]); kept.append(idx[t+2])
			arrays[Mesh.ARRAY_INDEX] = kept
		var flags: int = source.surface_get_format(i) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		out.add_surface_from_arrays(source.surface_get_primitive_type(i), arrays, [], {}, flags)
		out.surface_set_material(out.get_surface_count()-1, mat)
	return out

# A small red horseshoe magnet with silver tips, held in the left hand.
static func add_magnet(skeleton: Skeleton3D, bone_name: String) -> void:
	var hold := BoneAttachment3D.new()
	hold.bone_name = bone_name
	skeleton.add_child(hold)
	var magnet := Node3D.new()
	magnet.name = "RunnerMagnet"
	hold.add_child(magnet)
	var red := StandardMaterial3D.new()
	red.albedo_color = Color("e0434f")
	red.roughness = 0.45
	var silver := StandardMaterial3D.new()
	silver.albedo_color = Color("e8ecf4")
	silver.metallic = 0.7
	silver.roughness = 0.3
	var arc := TorusMesh.new()
	arc.inner_radius = 0.045
	arc.outer_radius = 0.085
	arc.rings = 16
	arc.ring_segments = 8
	var bend := MeshInstance3D.new()
	bend.mesh = arc
	bend.material_override = red
	bend.rotation.x = PI/2
	magnet.add_child(bend)
	for s: int in [-1,1]:
		var leg := CylinderMesh.new()
		leg.top_radius = 0.02
		leg.bottom_radius = 0.02
		leg.height = 0.09
		leg.radial_segments = 8
		var l := MeshInstance3D.new()
		l.mesh = leg
		l.material_override = red
		l.position = Vector3(s*0.065, 0.0, -0.045)
		l.rotation.x = PI/2
		magnet.add_child(l)
		var tip := MeshInstance3D.new()
		var tm := CylinderMesh.new()
		tm.top_radius = 0.021
		tm.bottom_radius = 0.021
		tm.height = 0.03
		tm.radial_segments = 8
		tip.mesh = tm
		tip.material_override = silver
		tip.position = Vector3(s*0.065, 0.0, -0.1)
		tip.rotation.x = PI/2
		magnet.add_child(tip)
	magnet.position = Vector3(0, -0.06, 0.05)
