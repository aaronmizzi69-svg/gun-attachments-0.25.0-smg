extends SceneTree
func _load(p: String) -> Node:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_file(p, st) != OK:
		push_error("load " + p); return null
	return doc.generate_scene(st)
func _initialize() -> void:
	var sc := _load("res://smg_src.glb")
	root.add_child(sc)
	await process_frame
	var ap := sc.find_child("AnimationPlayer", true, false) as AnimationPlayer
	print("anims ", ap.get_animation_list())
	var an := ap.get_animation(ap.get_animation_list()[0])
	print("length ", an.length)
	ap.play(ap.get_animation_list()[0])
	ap.pause()
	var smg := sc.find_child("smg", true, false) as Node3D
	var mag := sc.find_child("mag", true, false) as Node3D
	var bolt := sc.find_child("bolt", true, false) as Node3D
	var trig := sc.find_child("trigger", true, false) as Node3D
	var skel := sc.find_child("*", true, false)
	for s in sc.find_children("*", "Skeleton3D", true, false): skel = s
	var sk := skel as Skeleton3D
	var lw := sk.find_bone("L_wrist_04"); var rw := sk.find_bone("R_wrist_027")
	var mag0 := mag.position; var bolt0 := bolt.position; var trig0 := trig.quaternion
	var t := 0.0
	while t <= an.length + 0.001:
		ap.seek(t, true)
		ap.advance(0)
		var g := smg.global_transform
		var lwp := sk.global_transform * sk.get_bone_global_pose(lw).origin
		var rwp := sk.global_transform * sk.get_bone_global_pose(rw).origin
		print("T %.2f smg(%.2f,%.2f,%.2f) rotY %.0f mag %.3f bolt %.3f trig %.1f  Lhand-gun %.2f Rhand-gun %.2f" % [t, g.origin.x, g.origin.y, g.origin.z, rad_to_deg(g.basis.get_euler().y), (mag.position - mag0).length(), (bolt.position - bolt0).length(), rad_to_deg(trig.quaternion.angle_to(trig0)), (g.affine_inverse() * lwp).length(), (g.affine_inverse() * rwp).length()])
		t += 0.1
	quit()
