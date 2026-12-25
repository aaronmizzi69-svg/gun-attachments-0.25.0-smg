extends SceneTree
## Sizes of the source guns and ours: godot --headless --path . -s measure.gd
func load_(p: String) -> Node3D:
	var d := GLTFDocument.new(); var s := GLTFState.new(); d.append_from_file(p, s); return d.generate_scene(s) as Node3D
func bx(n: Node3D, inv: Transform3D, filt := "") -> AABB:
	var b := AABB(); var first := true
	for m in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
		if filt != "" and not String(m.name).to_lower().contains(filt): continue
		var a: AABB = inv * m.global_transform * m.mesh.get_aabb()
		b = a if first else b.merge(a); first = false
	return b
func skinbox(sk: Skeleton3D, bone: String) -> void:
	for m in sk.get_parent().find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.skin == null: continue
		var bi := -1
		for i in mi.skin.get_bind_count():
			var nm := String(mi.skin.get_bind_name(i)); if nm == "": nm = sk.get_bone_name(mi.skin.get_bind_bone(i))
			if nm.begins_with(bone): bi = i; break
		if bi < 0: continue
		var bp := mi.skin.get_bind_pose(bi); var lo := Vector3.INF; var hi := -Vector3.INF; var n := 0
		for s in mi.mesh.get_surface_count():
			var ar := mi.mesh.surface_get_arrays(s); var v: PackedVector3Array = ar[0]; var b: PackedInt32Array = ar[Mesh.ARRAY_BONES]; var w: PackedFloat32Array = ar[Mesh.ARRAY_WEIGHTS]; var k := b.size() / v.size()
			for i in v.size():
				for j in k:
					if b[i * k + j] == bi and w[i * k + j] > 0.5: var p := bp * v[i]; lo = lo.min(p); hi = hi.max(p); n += 1
		if n: print("   skin ", mi.name, " bone ", bone, " n ", n, " lo ", lo, " hi ", hi)
func _initialize() -> void:
	for q in [["src_lmg.glb", "LMG", "mag"], ["src_sniper.glb", "sniper", "mag"], ["src_rifle.glb", "rifle", "mag"], ["src_m4.glb", "Main", "Mag1"]]:
		var s := load_(q[0]); root.add_child(s); await process_frame
		var ap := s.find_child("AnimationPlayer", true, false) as AnimationPlayer; ap.play(ap.get_animation_list()[ap.get_animation_list().size()-1] if q[0] != "src_m4.glb" else "Reload"); ap.seek(0.03, true); ap.advance(0)
		var g := s.find_child(q[1], true, false) as Node3D; var inv := g.global_transform.affine_inverse()
		print(q[0], " gun ", bx(g, inv), " basis ", g.global_transform.basis)
		for m in ["mag", "Mag1", "Mag2", "bolt", "Bolt", "lid", "lid_2", "BoltCatch"]:
			var n := s.find_child(m, true, false) as Node3D
			if n: print("   ", m, " ", bx(n, inv), " org ", inv * n.global_transform.origin)
		s.queue_free()
	var a := load_("src_ar15.glb"); root.add_child(a); await process_frame
	var ap2 := a.find_child("AnimationPlayer", true, false) as AnimationPlayer; ap2.play("Reload"); ap2.seek(2.5, true); ap2.advance(0)
	var sk := a.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for b in ["body_", "mag_0171", "mag_2", "charging_handle_0172", "bolt_0167", "silencer"]: skinbox(sk, b)
	for i in sk.get_bone_count():
		var nm := sk.get_bone_name(i)
		if nm.begins_with("body_") or nm.begins_with("mag_") or nm.begins_with("charging") or nm.begins_with("bolt"): print("   ", nm, " par ", sk.get_bone_name(sk.get_bone_parent(i)), " ", sk.global_transform * sk.get_bone_global_pose(i))
	for f in ["ga_lmg.glb", "ga_ar15.glb", "ga_sniper.glb"]:
		var s := load_(f); root.add_child(s); await process_frame
		print(f, " all ", bx(s, Transform3D()), " mag ", bx(s, Transform3D(), "mag"))
		for m in s.find_children("*", "MeshInstance3D", true, false):
			var nm := String(m.name).to_lower()
			if nm.contains("mag") or nm.contains("bullet") or nm.contains("charg") or nm.contains("bolt") or f == "ga_lmg.glb": print("    ", m.name, " ", bx(m, Transform3D()))
	quit()
