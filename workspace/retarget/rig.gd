extends "res://retarget.gd"
## Twist of each left arm joint (degrees) from the skin's bind pose, about the bone.
var bind := {}
func _tw(p: Transform3D, c: Transform3D, pn: int, cn: int, ax: Vector3) -> float:
	var br: Basis = (bind[pn] as Transform3D).basis.orthonormalized().inverse() * (bind[cn] as Transform3D).basis.orthonormalized()
	var lr := p.basis.orthonormalized().inverse() * c.basis.orthonormalized()
	var q := (lr * br.inverse()).get_rotation_quaternion()
	return rad_to_deg(wrapf(2.0 * atan2(Vector3(q.x, q.y, q.z).dot(p.basis.orthonormalized().inverse() * ax), q.w), -PI, PI))
func _diag() -> void:
	var mi := game.find_child("ArmsMesh", true, false) as MeshInstance3D
	for i in mi.skin.get_bind_count():
		var b := mi.skin.get_bind_bone(i)
		if b < 0: b = ts.find_bone(mi.skin.get_bind_name(i))
		bind[b] = mi.skin.get_bind_pose(i).affine_inverse()
	var hb := ts.find_bone("hand_L"); var fb := ts.find_bone("forearm_L"); var ub := ts.find_bone("upper_arm_L")
	for side in ["L", "R"]:
		var h := ts.find_bone("hand_" + side); var f := ts.find_bone("forearm_" + side); var u := ts.find_bone("upper_arm_" + side)
		print("D idle ", side, " wrist %.0f elbow %.0f" % [_tw(idle_g[f], idle_g[h], f, h, ((idle_g[h] as Transform3D).origin - (idle_g[f] as Transform3D).origin).normalized()), _tw(idle_g[u], idle_g[f], u, f, ((idle_g[f] as Transform3D).origin - (idle_g[u] as Transform3D).origin).normalized())])
	for clip in ["Rifle_Reload", "Rifle_Draw"]:
		var sc := _load("res://" + clip + ".glb"); var ap := sc.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var an := _remap(ap.get_animation(ap.get_animation_list()[0])); var gp := AnimationPlayer.new(); game.add_child(gp); gp.root_node = gp.get_path_to(game)
		var l := AnimationLibrary.new(); l.add_animation("a", an); gp.add_animation_library("", l); gp.play("a")
		for k in 8:
			gp.seek(an.length * k / 7.0, true); gp.advance(0)
			var u := ts.get_bone_global_pose(ub); var f := ts.get_bone_global_pose(fb); var h := ts.get_bone_global_pose(hb)
			print("D game ", clip, " %.2f wrist %.0f elbow %.0f" % [an.length * k / 7.0, _tw(f, h, fb, hb, (h.origin - f.origin).normalized()), _tw(u, f, ub, fb, (f.origin - u.origin).normalized())])
	for i in 100:
		var t := 0.2 + i * 0.027 if i < 50 else 5.4 + (i - 50) * 0.03
		var p := _pose(t); var B: Dictionary = p.bones
		var u: Transform3D = B[ub]; var f: Transform3D = B[fb]; var h: Transform3D = B[hb]
		print("D ours %.2f wrist %.0f elbow %.0f" % [t, _tw(f, h, fb, hb, (h.origin - f.origin).normalized()), _tw(u, f, ub, fb, (f.origin - u.origin).normalized())])
