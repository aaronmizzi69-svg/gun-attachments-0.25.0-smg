extends SceneTree
## -- file.glb out.png <middle> <wide> [part=x,y,z metres or part=deg:y,z (turned about x there)] ... : side, other side, 3/4 from behind above
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); var d := GLTFDocument.new(); var st := GLTFState.new(); d.append_from_file(a[0], st); var s := d.generate_scene(st) as Node3D
	var W := 800; var H := 500; var vp := SubViewport.new(); vp.size = Vector2i(W, H); vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(vp); vp.add_child(s); await process_frame
	for x in a.slice(4):
		var kv := x.split("="); var n := s.find_child(kv[0] + "*", true, false) as Node3D
		if ":" in kv[1]:
			var q := kv[1].split(":"); var c := q[1].split(","); var p := Vector3(0, float(c[0]), float(c[1])); n.transform = Transform3D(Basis(), p) * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(float(q[0]))), Vector3.ZERO) * Transform3D(Basis(), -p) * n.transform
		else: var c := kv[1].split(","); n.position += Vector3(float(c[0]), float(c[1]), float(c[2]))
	for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count(): (m.get_active_material(i) as BaseMaterial3D).metallic = 0.0
	var c := a[2].split(","); var at := Vector3(float(c[0]), float(c[1]), float(c[2])); var k := float(a[3])
	var cam := Camera3D.new(); vp.add_child(cam); cam.current = true; cam.near = k * 0.01; cam.far = k * 50; cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = k * H / W
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.25, 0.4, 0.5); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.5; we.environment = e; vp.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, 40, 0); vp.add_child(sun); sun.light_energy = 0.8
	var img := Image.create(W * 3, H, false, Image.FORMAT_RGB8); var i := 0
	for v: Vector3 in [Vector3(-1, 0.05, 0), Vector3(-0.5, 0.6, -0.7), Vector3(-0.5, 0.55, 0.8)]:
		cam.position = at + v.normalized() * k * 5; cam.look_at(at); for z in 2: await process_frame
		await RenderingServer.frame_post_draw
		var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); img.blit_rect(im, Rect2i(0, 0, W, H), Vector2i(i * W, 0)); i += 1
	img.save_png(a[1]); quit()
