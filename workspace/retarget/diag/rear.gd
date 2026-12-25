extends SceneTree
## The rear sight as the eye sees it: -- file.glb out.png y z   (looking down the barrel, 5 cm wide, lines every 5 mm from y)
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); var d := GLTFDocument.new(); var st := GLTFState.new(); d.append_from_file(a[0], st); var s := d.generate_scene(st) as Node3D
	var vp := SubViewport.new(); vp.size = Vector2i(600, 600); vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(vp); vp.add_child(s); await process_frame
	for m: Node in s.find_children("Bow_*", "", true, false): (m as Node3D).visible = false
	var cam := Camera3D.new(); vp.add_child(cam); cam.current = true; cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 0.05; cam.near = 0.001; cam.far = 3.0; cam.position = Vector3(0, float(a[2]), float(a[3]))
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.8, 0.3, 0.8); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 1.5; we.environment = e; vp.add_child(we)
	for z in 3: await process_frame
	await RenderingServer.frame_post_draw
	var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8)
	for k in range(-4, 5): im.fill_rect(Rect2i(0, 300 - k * 60, 12 if k else 40, 1), Color.YELLOW)
	im.save_png(a[1]); quit()
