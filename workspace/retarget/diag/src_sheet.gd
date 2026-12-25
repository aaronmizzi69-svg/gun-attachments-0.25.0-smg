extends SceneTree
## What a source animation does: -- src.glb <anim> <t0> <t1> <n> <out.png> <gun node or bone> <dist> [side|left|fp]; the camera is fixed to the world, aimed at the gun at t0
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); var doc := GLTFDocument.new(); var st := GLTFState.new(); doc.append_from_file("res://" + a[0], st); var s := doc.generate_scene(st) as Node3D
	var W := 400; var H := 280; var vp := SubViewport.new(); vp.size = Vector2i(W, H); vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(vp); vp.add_child(s); await process_frame
	var ap := s.find_child("AnimationPlayer", true, false) as AnimationPlayer; ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; var an := ""
	for x in ap.get_animation_list(): if x.contains(a[1]): an = x
	ap.play(an); ap.seek(float(a[2]), true); ap.advance(0)
	var g: Transform3D; var nd := s.find_child(a[6], true, false) as Node3D
	if nd: g = nd.global_transform
	else: for sk: Skeleton3D in s.find_children("*", "Skeleton3D", true, false): for i in sk.get_bone_count(): if sk.get_bone_name(i).begins_with(a[6]): g = sk.global_transform * sk.get_bone_global_pose(i)
	print("gun ", g.basis.orthonormalized(), g.origin, " scale ", g.basis.get_scale())
	var d := float(a[7]); var at := g.origin; var cam := Camera3D.new(); vp.add_child(cam); cam.current = true; cam.near = d * 0.01; cam.far = d * 100; cam.fov = 55
	var from: Vector3 = {"side": Vector3(1, 0.15, 0.1), "left": Vector3(-1, 0.15, 0.1), "fp": Vector3(0.1, 0.35, -1), "fp2": Vector3(0.1, 0.35, 1)}[a[8] if a.size() > 8 else "side"]
	cam.position = at + from * d; cam.look_at(at, Vector3.UP)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.55, 0.6, 0.65); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 1.5; we.environment = e; vp.add_child(we)
	var n := int(a[4]); var img := Image.create(W * 6, H * ceili(n / 6.0), false, Image.FORMAT_RGB8)
	for k in n:
		ap.seek(lerpf(float(a[2]), float(a[3]), k / float(n - 1)), true); ap.advance(0); for i in 2: await process_frame
		await RenderingServer.frame_post_draw
		var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); img.blit_rect(im, Rect2i(0, 0, W, H), Vector2i(k % 6 * W, k / 6 * H))
	img.save_png(a[5]); quit()
