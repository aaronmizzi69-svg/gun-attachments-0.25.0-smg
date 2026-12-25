extends SceneTree
func _initialize() -> void:
	for f in ["pistol_reload","pistol_fire","pistol_aimFire","pistol_draw","Shotgun_Reload","Shotgun_Draw","Shotgun_Fire"]:
		var d := GLTFDocument.new(); var s := GLTFState.new(); d.append_from_file("res://game/%s.glb" % f, s); var n := d.generate_scene(s)
		var ap := n.find_child("AnimationPlayer", true, false) as AnimationPlayer; var a := ap.get_animation(ap.get_animation_list()[0]); print("== ", f, " ", a.length)
		for k in a.get_track_count():
			var p := str(a.track_get_path(k))
			if not p.contains("_Rig") : continue
			var row := []
			if a.track_get_type(k) == Animation.TYPE_POSITION_3D:
				for i in 15: var v := a.position_track_interpolate(k, a.length * i / 14.0); row.append("%.2f,%.2f,%.2f" % [v.x, v.y, v.z])
			elif a.track_get_type(k) == Animation.TYPE_ROTATION_3D:
				for i in 15: row.append("%d" % rad_to_deg(a.rotation_track_interpolate(k, a.length * i / 14.0).get_angle()))
			else: continue
			print("  ", p.split("/")[-1], " ", row)
	quit()
