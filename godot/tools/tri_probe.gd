extends SceneTree
func _initialize(): go.call_deferred()
func count(m: Mesh) -> int:
	var t := 0
	for i in range(m.get_surface_count()):
		var a := m.surface_get_arrays(i)
		var idx = a[Mesh.ARRAY_INDEX]
		t += (idx.size() if idx != null and idx.size() > 0 else a[Mesh.ARRAY_VERTEX].size())/3
	return t
var groups := {}
func walk(n: Node, tag: String):
	var t := tag
	if n.get_parent() and n.get_parent().name == "world_placeholder": pass
	if n is MeshInstance3D and n.mesh:
		var k: String = tag + ":" + str(n.material_override.get_instance_id() if n.material_override else 0)
		groups[k] = groups.get(k,0) + count(n.mesh)
	if n is MultiMeshInstance3D and n.multimesh:
		var k2: String = tag + ":multimesh"
		groups[k2] = groups.get(k2,0) + count(n.multimesh.mesh)*n.multimesh.instance_count
	if n is CPUParticles3D and n.mesh:
		groups[tag+":particles"] = groups.get(tag+":particles",0) + count(n.mesh)*n.amount
	for c in n.get_children(): walk(c, tag)
func go():
	var p: Node = load("res://three/rush_run.tscn").instantiate()
	root.add_child(p)
	for i in range(6): await process_frame
	for c in p.get_children():
		var tag := "world" if c == p.world else ("look" if c == p.look else ("hero" if c == p.hero else "other:"+c.get_class()))
		walk(c, tag)
	var keys := groups.keys()
	keys.sort_custom(func(a,b): return groups[a] > groups[b])
	for k in keys.slice(0,14): print(groups[k], "  ", k)
	quit()
