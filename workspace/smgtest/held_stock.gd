extends Node3D
## 0.33.0: stocks on guns in other players' hands: the game's shotgun (its mesh without bones) and the AR-15.
func _ready() -> void:
	var gs := load("res://mods/gun_attachments/ga_test.gd") as GDScript; var ga: Node = gs.new(); add_child(ga)
	for id: String in ga.BUILTIN_PROFILES: ga._profiles[id] = (ga.BUILTIN_PROFILES[id] as Dictionary).duplicate(true)
	ga._load_mag_models(); ga._load_attachment_model("heavy_stock"); ga._load_attachment_model("silencer"); var bad := 0
	for g: String in ["shotgun", "ar15"]:
		var it := ItemData.new(); it.id = StringName(g); it.gun = true; it.long_gun = true; it.pellet_count = 8 if g == "shotgun" else 1; ItemDB.items[g] = it
		var host := Node3D.new(); add_child(host); var tris0 := 0; var mi: MeshInstance3D
		if g == "shotgun":
			var sc := RifleViewmodel.glb("game/BaseShotgun.glb"); add_child(sc); var m := Node3D.new(); m.name = "Model"; host.add_child(m)
			for q: MeshInstance3D in sc.find_children("Main*", "MeshInstance3D", true, false):
				var st := SurfaceTool.new(); st.append_from(q.mesh, 0, q.skin.get_bind_pose(0) if false else Transform3D.IDENTITY); var am := ArrayMesh.new(); var arr := q.mesh.surface_get_arrays(0); arr[Mesh.ARRAY_BONES] = null; arr[Mesh.ARRAY_WEIGHTS] = null; am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); am.surface_set_material(0, q.mesh.surface_get_material(0)); mi = MeshInstance3D.new(); mi.name = "Shotgun"; mi.mesh = am; m.add_child(mi)
			sc.queue_free(); var b := mi.get_aabb(); print(b); var mk := Marker3D.new(); mk.name = "Muzzle"; host.add_child(mk); mk.position = Vector3(b.get_center().x, -0.161, b.end.z + 0.02)
		else:
			var d := GLTFDocument.new(); var s := GLTFState.new(); d.append_from_file(ProjectSettings.globalize_path("res://mods/gun_attachments/guns/ar15/ar15.glb"), s); var m := d.generate_scene(s); m.name = "Model"; m.scale = Vector3.ONE * 0.05; host.add_child(m)
		await get_tree().process_frame; ga._apply(host, false, it.id, it, {"stock": "heavy_stock", "muzzle": "silencer"} if g == "shotgun" else {"stock": "heavy_stock"}); await get_tree().process_frame
		var sn := host.find_child("GAStock", true, false) as Node3D; var good := sn != null
		if g == "shotgun": good = good and mi.mesh.has_meta(&"ga_end"); print("cut end ", mi.mesh.get_meta(&"ga_end", null), " stock at ", mi.to_local(sn.global_position) if sn else null, " mesh now ", mi.get_aabb())
		else: var hid := 0; for q: MeshInstance3D in host.find_children("*", "MeshInstance3D", true, false): hid += 0 if q.visible else 1
		if g == "ar15": var hid := host.find_children("*", "MeshInstance3D", true, false).filter(func(q): return not q.visible).size(); print("hidden parts ", hid); good = good and hid >= 8
		var mz := host.find_child("GAMuzzle", true, false) as Node3D; if mz: print("muzzle device at ", mz.global_position)
		print("ok    " if good else "FAIL  ", g, " in the hand"); bad += 0 if good else 1
	print("RESULT ", bad, " failed"); get_tree().quit(bad)
