extends SceneTree
## bones with parents and rest places: -- src.glb [anim t]
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); var doc := GLTFDocument.new(); var st := GLTFState.new(); doc.append_from_file("res://" + a[0], st); var s := doc.generate_scene(st) as Node3D; root.add_child(s); await process_frame
	var ap := s.find_child("AnimationPlayer", true, false) as AnimationPlayer
	for x in ap.get_animation_list(): if a.size() > 1 and x.contains(a[1]): ap.play(x); ap.seek(float(a[2]), true); ap.advance(0)
	for sk: Skeleton3D in s.find_children("*", "Skeleton3D", true, false):
		print("SK ", sk.name, " ", sk.global_transform.basis.get_scale())
		for i in sk.get_bone_count(): var g := sk.global_transform * sk.get_bone_global_pose(i); print("%s <%s %s" % [sk.get_bone_name(i), sk.get_bone_name(sk.get_bone_parent(i)) if sk.get_bone_parent(i) >= 0 else "", g.origin.snappedf(0.001)])
	quit()
