extends SceneTree
## When and how far a DJMaesen source's bolt moves, and how far the hands are from it: -- src.glb gun_node
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); var doc := GLTFDocument.new(); var st := GLTFState.new(); doc.append_from_file(a[0], st); var s := doc.generate_scene(st) as Node3D; root.add_child(s); await process_frame
	var ap := s.find_child("AnimationPlayer", true, false) as AnimationPlayer; ap.play("allanims"); var L := ap.get_animation("allanims").length
	var g := s.find_child(a[1], true, false) as Node3D; var b := s.find_child("bolt", true, false) as Node3D; var sk: Skeleton3D
	for q in s.find_children("*", "Skeleton3D", true, false): if (q as Skeleton3D).get_bone_count() > 20: sk = q
	var fi := {}; for i in sk.get_bone_count(): for n in ["L_wrist", "R_wrist", "L_point2", "R_point2"]: if sk.get_bone_name(i).begins_with(n): fi[n] = i
	var t := 0.0; var b0 := Transform3D(); var g0 := g.global_transform; print("len ", L)
	while t < L:
		ap.seek(t, true); ap.advance(0); var gi := g.global_transform.affine_inverse(); var x := gi * b.global_transform; if t == 0.0: b0 = x
		var at := func(n: String) -> Vector3: return gi * (sk.global_transform * sk.get_bone_global_pose(fi[n])).origin
		var mv := x.origin - b0.origin; var rot := rad_to_deg((x.basis.orthonormalized() * b0.basis.orthonormalized().inverse()).get_rotation_quaternion().get_angle())
		if mv.length() > 0.05 or rot > 1.0 or fmod(t + 0.001, 0.5) < 0.034: print("%.2f move (%.1f %.1f %.1f) rot %.0f  L %s R %s  mag-ish gun turn %.0f" % [t, mv.x, mv.y, mv.z, rot, (at.call("L_point2") as Vector3).round(), (at.call("R_point2") as Vector3).round(), rad_to_deg((g.global_transform.basis.orthonormalized() * g0.basis.orthonormalized().inverse()).get_rotation_quaternion().get_angle())])
		t += 1.0 / 30.0
	print("bolt at ", b0.origin); quit()
