extends SceneTree
func _initialize() -> void:
	var doc := GLTFDocument.new(); var st := GLTFState.new(); doc.append_from_file("src_lmg.glb", st); var s := doc.generate_scene(st) as Node3D; root.add_child(s); await process_frame
	var ap := s.find_child("AnimationPlayer", true, false) as AnimationPlayer; ap.play("allanims")
	var l := s.find_child("lid_2", true, false) as Node3D; var g := s.find_child("LMG", true, false) as Node3D; var m := s.find_child("mag", true, false) as Node3D
	var t := 1.2
	while t < 4.95:
		ap.seek(t, true); ap.advance(0); var x := g.global_transform.affine_inverse() * l.global_transform
		print("%.2f lid %.0f  mag %s" % [t, rad_to_deg(x.basis.orthonormalized().get_euler().x), (g.global_transform.affine_inverse() * m.global_transform).origin]); t += 0.1
	quit()
