extends SceneTree
## Hand to gun/magazine distance over time.
func load_(p: String) -> Node3D:
	var d := GLTFDocument.new(); var s := GLTFState.new(); d.append_from_file(p, s); return d.generate_scene(s) as Node3D
func _initialize() -> void:
	for q in [["src_lmg.glb","allanims",0.0,14.1,0.15,"LMG",["mag","lid_2","bolt"],0.01], ["src_sniper.glb","allanims",1.6,6.8,0.1,"sniper",["mag","bolt"],0.01], ["src_m4.glb","Reload",0.03,3.67,0.1,"Main",["Mag1","Mag2"],1.0], ["src_m4.glb","Draw",8.97,10.0,0.1,"Main",["Mag1"],1.0], ["src_ar15.glb","Reload",0.0,2.5,0.08,"body_",["mag_0171","mag_2"],0.44], ["src_ar15.glb","Draw_2",0.0,0.72,0.08,"body_",["mag_0171"],0.44]]:
		var s := load_(q[0]); root.add_child(s); await process_frame
		var ap := s.find_child("AnimationPlayer", true, false) as AnimationPlayer; ap.play(q[1])
		var sk: Skeleton3D
		for k in s.find_children("*", "Skeleton3D", true, false): if k.get_bone_count() > 20: sk = k
		var get := func(n: String) -> Transform3D:
			var nd := s.find_child(n, true, false) as Node3D
			if nd and not nd is Skeleton3D and not n.begins_with("body") and not n.begins_with("mag_"): return nd.global_transform
			for i in sk.get_bone_count(): if sk.get_bone_name(i).begins_with(n): return sk.global_transform * sk.get_bone_global_pose(i)
			return Transform3D()
		var hn := "L_wrist" if q[0] in ["src_lmg.glb","src_sniper.glb"] else ("LeftHand_" if q[0] == "src_m4.glb" else "hand_l")
		print("== ", q[0], " ", q[1])
		var t: float = q[2]
		while t <= q[3] + 0.001:
			ap.seek(t, true); ap.advance(0)
			var g: Transform3D = get.call(q[5]); var gi := g.affine_inverse(); var h: Transform3D = get.call(hn); var u: float = q[7]
			var line := "%.2f gun %s fwdtilt %s  hand(cm,gun) %s" % [t, (g.origin * u * 100).round(), (g.basis.orthonormalized().get_euler() * 57.3).round(), (g.basis.orthonormalized().inverse() * (h.origin - g.origin) * u * 100).round()]
			for m: String in q[6]:
				var x: Transform3D = get.call(m); line += "  %s %s d%.0f r%.0f" % [m, (g.basis.orthonormalized().inverse() * (x.origin - g.origin) * u * 100).round(), x.origin.distance_to(h.origin) * u * 100, rad_to_deg((gi.basis.orthonormalized() * x.basis.orthonormalized()).get_rotation_quaternion().get_angle())]
			print(line); t += q[4]
		s.queue_free()
	quit()
