extends SceneTree
## Pictures of a model: -- file.glb out.png <middle x,y,z> <how wide, in its units> [barrel axis: -z (default) or +x]
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); var doc := GLTFDocument.new(); var st := GLTFState.new(); doc.append_from_file(a[0], st); var s := doc.generate_scene(st) as Node3D
	var W := 1200; var H := 640; var vp := SubViewport.new(); vp.size = Vector2i(W, H); vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(vp); vp.add_child(s); await process_frame
	var c := a[2].split(","); var at := Vector3(float(c[0]), float(c[1]), float(c[2])); var k := float(a[3])
	var cam := Camera3D.new(); vp.add_child(cam); cam.current = true; cam.near = k * 0.01; cam.far = k * 50; cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = k * H / W
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.55, 0.6, 0.65); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.9; we.environment = e; vp.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, 40, 0); vp.add_child(sun); sun.light_energy = 1.6
	var img := Image.create(W * 2, H * 2, false, Image.FORMAT_RGB8); var i := 0
	var turn := Basis(Vector3.UP, PI) if a.size() > 4 and a[4] == "+z" else Basis() if a.size() < 5 or a[4] == "-z" else Basis(Vector3.UP, -PI / 2)   # +x barrel -> -z
	for d: Vector3 in [Vector3(-1, 0.05, 0), Vector3(1, 0.05, 0), Vector3(0, 1, 0.01), Vector3(0.8, 0.6, 0.7)]:
		cam.position = at + turn.inverse() * d.normalized() * k * 5; cam.look_at(at, Vector3.UP if absf(d.y) < 0.9 else turn.inverse() * Vector3(1, 0, 0))
		for z in 2: await process_frame
		await RenderingServer.frame_post_draw
		var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); img.blit_rect(im, Rect2i(0, 0, W, H), Vector2i(i % 2 * W, i / 2 * H)); i += 1
	img.save_png(a[1]); quit()
