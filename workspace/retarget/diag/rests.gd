extends SceneTree
## how far the gun bones are off their rest in the game's own clips
func _initialize() -> void:
	for g in [["game/Base_Pistol.glb", ["pistol_idle_loop", "pistol_aimIdle_loop", "pistol_walk_loop", "pistol_aimStart", "pistol_draw", "pistol_fire", "pistol_aimFire"], ["Slide", "Magazine", "Hammer"]], ["game/BaseShotgun.glb", ["Shotgun_Idle", "Shotgun_AimLoop", "Shotgun_Walk", "Shotgun_Fire", "Shotgun_Draw", "Shotgun_Reload"], ["LoadingPort", "BulletInChamber", "Forearm"]]]:
		var b := (func(p: String) -> Node3D: var d := GLTFDocument.new(); var s := GLTFState.new(); d.append_from_file("res://" + p, s); return d.generate_scene(s)).call(g[0]) as Node3D; root.add_child(b); var gk: Skeleton3D
		for s: Skeleton3D in b.find_children("*", "Skeleton3D", true, false): if s.get_bone_count() < 20: gk = s
		for c: String in g[1]:
			var d := GLTFDocument.new(); var st := GLTFState.new(); d.append_from_file("res://game/%s.glb" % c, st); var x := d.generate_scene(st); var ap := x.find_child("AnimationPlayer", true, false) as AnimationPlayer; var an := ap.get_animation(ap.get_animation_list()[0]); var out := c + " "
			for bn: String in g[2]:
				var i := gk.find_bone(bn); var lo := INF; var hi := 0.0; var at0 := 0.0; var par := gk.get_bone_name(gk.get_bone_parent(i))
				for t in an.get_track_count():
					if str(an.track_get_path(t)).ends_with(bn) and an.track_get_type(t) == Animation.TYPE_POSITION_3D:
						for k in 40: var v := an.position_track_interpolate(t, an.length * k / 39.0).distance_to(gk.get_bone_rest(i).origin); lo = minf(lo, v); hi = maxf(hi, v); if k == 0: at0 = v
				out += "%s(<%s) %.4f..%.4f start %.4f  " % [bn, par, lo, hi, at0]
			print(out)
	quit()
