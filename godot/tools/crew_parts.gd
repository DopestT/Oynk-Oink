extends SceneTree
# Lists the mesh parts of each crew model and which bone each follows.
func _initialize(): go.call_deferred()
func go():
	for n in ["Oynk","Porkchop","Glitch","Penny","Snort","Truffle","Nibbles","Grumble"]:
		var s: Node = load("res://art/%s.glb" % n).instantiate()
		root.add_child(s)
		print("== ", n)
		for m in s.find_children("*","MeshInstance3D",true,false):
			var mi := m as MeshInstance3D
			var ab := mi.get_aabb()
			var surf := ""
			for i in range(mi.mesh.get_surface_count()):
				var mat := mi.mesh.surface_get_material(i)
				surf += " [%d:%s]" % [i, mat.resource_name if mat else "-"]
			print("  ", mi.name, " parent=", mi.get_parent().name, " skin=", mi.skin != null, " aabb=", ab.size.snapped(Vector3.ONE*0.01), surf)
		for b in s.find_children("*","BoneAttachment3D",true,false):
			print("  attach ", b.name, " bone=", b.bone_name)
		s.queue_free()
	quit()
