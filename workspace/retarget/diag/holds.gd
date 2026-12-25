extends SceneTree
## Where the left hand is, on the game's own reloads and on the SMG's baked handle pull: hand place/turn on the gun bone, and the pinch spot
func ld(p: String) -> Node3D:
	var d := GLTFDocument.new(); var s := GLTFState.new(); d.append_from_file("res://" + p, s); return d.generate_scene(s)
func _initialize() -> void:
	for q in [["game/Base_Pistol.glb", "game/pistol_reload.glb", [0.0,0.2,0.27,0.33,0.8,0.93,1.07,1.2,1.33,1.6]], ["game/BaseShotgun.glb", "game/Shotgun_Reload.glb", [0.0,0.3,0.45,0.55,0.65,0.75,0.85,1.3]]]:
		var g := ld(q[0]); root.add_child(g); await process_frame; var ts: Skeleton3D; var gk: Skeleton3D
		for s: Skeleton3D in g.find_children("*", "Skeleton3D", true, false):
			if s.get_bone_count() < 20: gk = s
			else: ts = s
		var c := ld(q[1]); var x := c.find_child("AnimationPlayer", true, false) as AnimationPlayer; var an := x.get_animation(x.get_animation_list()[0]).duplicate(true) as Animation
		for k in an.get_track_count():
			var p := str(an.track_get_path(k)); if p.contains(":"): continue
			var w := p.split("/"); an.track_set_path(k, NodePath("%s/Skeleton3D:%s" % [w[0], w[-1]]))
		var ap := AnimationPlayer.new(); g.add_child(ap); ap.root_node = ap.get_path_to(g); var lib := AnimationLibrary.new(); lib.add_animation("c", an); ap.add_animation_library("", lib); ap.play("c")
		var mb := gk.find_bone("Main"); print("== ", q[1], " skeletons at ", ts.global_transform.origin, gk.global_transform.origin)
		for i in gk.get_bone_count(): print("   rest on Main ", gk.get_bone_name(i), " ", gk.get_bone_global_rest(mb).affine_inverse() * gk.get_bone_global_rest(i).origin)
		for t in q[2]:
			ap.seek(t, true); ap.advance(0); var inv := (gk.global_transform * gk.get_bone_global_pose(mb)).affine_inverse(); var h := inv * ts.global_transform * ts.get_bone_global_pose(ts.find_bone("hand_L"))
			var mid := inv * ts.global_transform * ((ts.get_bone_global_pose(ts.find_bone("f_index_02_L")).origin + ts.get_bone_global_pose(ts.find_bone("thumb_03_L")).origin) * 0.5)
			print("  t%.2f hand %s pinch %s fingers dir %s palm %s  main %s" % [t, h.origin, mid, (inv * ts.global_transform * ts.get_bone_global_pose(ts.find_bone("f_middle_01_L")).origin - h.origin).normalized(), h.basis.z.normalized(), (gk.global_transform * gk.get_bone_global_pose(mb)).origin])
		if q[0].contains("Pistol"):
			var mm := g.find_child("Mag_Mesh", true, false) as MeshInstance3D; print("  mag bind ", mm.skin.get_bind_name(0), " box ", mm.mesh.get_aabb(), " in Main ", gk.get_bone_global_rest(mb).affine_inverse() * gk.get_bone_global_rest(gk.find_bone("Magazine")) * mm.skin.get_bind_pose(range(mm.skin.get_bind_count()).filter(func(i: int) -> bool: return String(mm.skin.get_bind_name(i)) == "Magazine" or mm.skin.get_bind_bone(i) == gk.find_bone("Magazine"))[0]) * mm.mesh.get_aabb())
	quit()
