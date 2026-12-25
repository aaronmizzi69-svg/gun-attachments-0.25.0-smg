extends SceneTree
## any glb from three sides: -- in.glb out.png
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); var d := GLTFDocument.new(); var st := GLTFState.new(); d.append_from_file(a[0], st); var s := d.generate_scene(st) as Node3D
	var vp := SubViewport.new(); vp.size = Vector2i(960, 540); vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(vp); vp.add_child(s)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.4, 0.42, 0.45); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.8; we.environment = e; vp.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-48, -50, 0); vp.add_child(sun); var cam := Camera3D.new(); vp.add_child(cam); cam.current = true; cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	await process_frame
	var box := AABB(); var have := false
	for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false): var b := m.global_transform * m.get_aabb(); box = box.merge(b) if have else b; have = true
	for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count(): (m.get_active_material(i) as BaseMaterial3D).metallic = 0.0
	print("BOX ", box); var c := box.get_center(); var r := box.size.length() * 0.5; var out := Image.create(1920, 1080, false, Image.FORMAT_RGB8); var i := 0
	for v: Vector3 in [Vector3(-1, 0.02, 0), Vector3(0, 0.02, 1), Vector3(0.01, 1, 0), Vector3(-1, 0.5, 0.7)]:
		cam.position = c + v.normalized() * r * 4; cam.look_at(c); cam.near = r * 0.05; cam.far = r * 10; cam.size = r * 1.25
		for k in 4: await process_frame
		await RenderingServer.frame_post_draw
		var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); out.blit_rect(im, Rect2i(0, 0, 960, 540), Vector2i(i % 2 * 960, i / 2 * 540)); i += 1
	out.save_png(a[1]); quit()
