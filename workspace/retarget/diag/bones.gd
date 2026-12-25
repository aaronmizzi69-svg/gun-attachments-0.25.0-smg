extends SceneTree
func _initialize() -> void:
	var d := GLTFDocument.new(); var s := GLTFState.new(); d.append_from_file("src_m4.glb", s); var n := d.generate_scene(s) as Node3D; root.add_child(n); await process_frame
	var ap := n.find_child("AnimationPlayer", true, false) as AnimationPlayer; var sk: Skeleton3D
	for k in n.find_children("*", "Skeleton3D", true, false): if k.get_bone_count() > 20: sk = k
	ap.play("Reload")
	for t in [0.05, 0.7, 0.95, 1.1, 1.2, 1.3, 1.45, 1.6, 1.8, 2.0, 2.2, 3.6]:
		ap.seek(t, true); ap.advance(0); var l := "%.2f " % t
		for i in range(48, sk.get_bone_count()):
			var x := sk.global_transform * sk.get_bone_global_pose(i); l += "%s %s | " % [sk.get_bone_name(i), (x.origin * 100).round()]
		print(l)
	for i in range(48, sk.get_bone_count()): print(sk.get_bone_name(i), " par ", sk.get_bone_name(sk.get_bone_parent(i)), " ", (sk.global_transform * sk.get_bone_global_pose(i)).basis)
	for nm in ["Mag1","Mag2","Main"]:
		var q := n.find_child(nm, true, false) as Node3D; print(nm, " par ", q.get_parent(), " ", q.get_parent().get_class(), " ", q.transform)
		for m in q.find_children("*", "MeshInstance3D", true, false): print("  ", m.name, m.mesh.get_aabb())
	quit()
