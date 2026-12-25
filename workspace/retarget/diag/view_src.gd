extends SceneTree
## Contact sheet of a source file: godot ... -s view_src.gd -- file.glb anim t0 t1 n out.png side|fp
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var doc := GLTFDocument.new(); var st := GLTFState.new(); doc.append_from_file(a[0], st)
	var s := doc.generate_scene(st) as Node3D
	var W := 480; var H := 300
	var vp := SubViewport.new(); vp.size = Vector2i(W, H); vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(vp)
	vp.add_child(s)
	var ap := s.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var sk: Skeleton3D
	for q in s.find_children("*", "Skeleton3D", true, false): if (q as Skeleton3D).get_bone_count() > 20: sk = q
	await process_frame
	ap.play(a[1]); ap.seek(float(a[2]), true); ap.advance(0)
	var f := func(names: Array) -> Vector3:
		for i in sk.get_bone_count():
			for n: String in names:
				if sk.get_bone_name(i).begins_with(n): return (sk.global_transform * sk.get_bone_global_pose(i)).origin
		return Vector3.ZERO
	var L: Vector3 = f.call(["L_wrist", "hand_l", "LeftHand_"]); var R: Vector3 = f.call(["R_wrist", "hand_r", "RightHand_"])
	var ls: Vector3 = f.call(["L_arm", "upperarm_l_", "LeftArm_"]); var rs: Vector3 = f.call(["R_arm", "upperarm_r_", "RightArm_"])
	var u := ls.distance_to(f.call(["L_elbow", "lowerarm_l_", "LeftForeArm_"])) / 0.28
	print("hands L %s R %s shoulders %s %s unit %s len %s" % [L, R, ls, rs, u, ap.get_animation(a[1]).length])
	var fwd := Vector3.UP.cross(rs - ls).normalized() * -1.0
	fwd.y = 0; fwd = fwd.normalized()
	if fwd.dot((L + R) / 2 - (ls + rs) / 2) < 0: fwd = -fwd
	var left := Vector3.UP.cross(fwd)
	var cam := Camera3D.new(); vp.add_child(cam); cam.current = true; cam.near = 0.02 * u; cam.far = 100 * u
	var at := R + fwd * 0.15 * u
	if a[6] == "side": cam.position = at + left * 0.85 * u + Vector3.UP * 0.1 * u; cam.look_at(at)
	else: cam.position = R - fwd * 0.42 * u + left * 0.1 * u + Vector3.UP * 0.2 * u; cam.look_at(cam.position + fwd + Vector3.DOWN * 0.2); cam.fov = 70
	var sun := DirectionalLight3D.new(); sun.look_at_from_position(Vector3.ZERO, -left * 1.0 + Vector3.DOWN + fwd * 0.4); vp.add_child(sun)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.4, 0.43, 0.47); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.8; we.environment = e; vp.add_child(we)
	var n := int(a[4]); var cols := 6; var sheet := Image.create(W * cols, H * ceili(n / float(cols)), false, Image.FORMAT_RGB8)
	for k in n:
		var t := lerpf(float(a[2]), float(a[3]), k / float(n - 1)); ap.seek(t, true); ap.advance(0)
		await process_frame; await RenderingServer.frame_post_draw
		var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(im, Rect2i(0, 0, W, H), Vector2i(k % cols * W, k / cols * H))
	sheet.save_png(a[5]); quit()
