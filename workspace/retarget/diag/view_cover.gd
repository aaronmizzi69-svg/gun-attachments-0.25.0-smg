extends SceneTree
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); var doc := GLTFDocument.new(); var st := GLTFState.new(); doc.append_from_file(a[0], st); var s := doc.generate_scene(st) as Node3D
	var W := 1200; var H := 640; var vp := SubViewport.new(); vp.size = Vector2i(W, H); vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(vp); vp.add_child(s)
	var ap := s.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var at := Vector3(0, 0.03, 0.6); var k := 1.0; var inv := Transform3D(); var ts := [0.0]
	await process_frame
	if ap:
		ap.play("allanims"); ts = [0.0, float(a[2])]
	var cam := Camera3D.new(); vp.add_child(cam); cam.current = true; cam.near = 0.01; cam.far = 2000; cam.fov = 26
	var C := s.find_child("Cover", true, false) as Node3D; var hp := Vector3(0, 0.0308, 0.5053); C.transform = Transform3D(Basis(), hp) * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(float(a[2]))), Vector3()) * Transform3D(Basis(), -hp)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.55, 0.6, 0.65); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 2.5; we.environment = e; vp.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, 40, 0); vp.add_child(sun); sun.light_energy = 2.0
	var img := Image.create(W * 2, H * 2, false, Image.FORMAT_RGB8); var i := 0
	var list := [[Vector3(-0.9, 0.05, 0.0), 0.0], [Vector3(-0.35, 0.7, 0.35), 0.0], [Vector3(0.45, 0.6, 0.45), 0.0], [Vector3(-0.02, 0.9, 0.01), 0.0]]
	if ap: list = [[Vector3(-0.9, 0.05, 0.0), ts[0]], [Vector3(-0.35, 0.7, 0.35), ts[0]], [Vector3(-0.9, 0.05, 0.0), ts[1]], [Vector3(-0.35, 0.7, 0.35), ts[1]]]
	for q in list:
		var x := Transform3D()
		if ap:
			ap.seek(q[1], true); ap.advance(0)
			for mi in s.find_children("Object_7*", "MeshInstance3D", true, false): mi.visible = false
			var l := s.find_child("lid_2", true, false) as Node3D; var g := s.find_child("LMG", true, false) as Node3D
			x = g.global_transform.orthonormalized() * Transform3D(Basis(Vector3.UP, PI), Vector3()); var u := g.global_transform.basis.get_scale().x
			print(q[1], " lid in gun ", g.global_transform.affine_inverse() * l.global_transform)
			var c: Vector3 = g.global_transform * (g.global_transform.affine_inverse() * l.global_transform.origin); at = Vector3(); k = u * 135.0
			if q[1] == 0.0: inv = g.global_transform.affine_inverse() * Transform3D(Basis(), l.global_transform.origin)
			x.origin = g.global_transform * inv.origin
		var from: Vector3 = x * (at + (q[0] as Vector3) * k)
		cam.global_position = from; cam.look_at(x * at, x.basis.y if absf((q[0] as Vector3).x) > 0.1 else x.basis * Vector3(1, 0, 0))
		for z in 2: await process_frame
		await RenderingServer.frame_post_draw
		var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); img.blit_rect(im, Rect2i(0, 0, W, H), Vector2i(i % 2 * W, i / 2 * H)); i += 1
	img.save_png(a[1]); quit()
