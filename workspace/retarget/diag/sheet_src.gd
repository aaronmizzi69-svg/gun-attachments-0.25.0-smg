extends SceneTree
## Contact sheet, lit about like the game's guns: -- out.png <columns> <tile w> file.glb[:only] ...   (barrel along -z or +z, seen from the left and a bit above)
const SH := "shader_type spatial; render_mode cull_back; uniform sampler2D t: source_color, filter_nearest_mipmap, repeat_enable; uniform vec4 c: source_color = vec4(1.0); void fragment(){ ALBEDO = texture(t, UV).rgb * c.rgb; ROUGHNESS = 0.85; SPECULAR = 0.2; EMISSION = ALBEDO * 0.18; }"
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); var cols := int(a[1]); var W := int(a[2]); var H := W * 5 / 8; var fs := a.slice(3)
	var vp := SubViewport.new(); vp.size = Vector2i(W, H); vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(vp)
	var cam := Camera3D.new(); vp.add_child(cam); cam.current = true; cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.42, 0.45, 0.5); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.85, 0.9, 1); e.ambient_light_energy = 0.55; we.environment = e; vp.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-48, -50, 0); vp.add_child(sun); sun.light_energy = 1.5
	var sh := Shader.new(); sh.code = SH; var img := Image.create(W * cols, H * ceili(float(fs.size()) / cols), false, Image.FORMAT_RGB8); var i := 0
	for f in fs:
		var q := f.split(":"); print(f); var d := GLTFDocument.new(); var st := GLTFState.new(); d.append_from_file(q[0], st); var s := d.generate_scene(st) as Node3D; vp.add_child(s); await process_frame
		var box := AABB(); var have := false; var ms: Array[MeshInstance3D] = []
		for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
			if q.size() > 1 and not Array(q[1].split("+")).any(func(w: String) -> bool: return String(m.name).to_lower().contains(w)) or (q.size() == 1 and q[0].contains("Base") and (String(m.name).to_lower().contains("arm") or String(m.name).to_lower().contains("hand"))): m.visible = false; continue
			m.skin = null; m.skeleton = NodePath(); ms.append(m); var b := m.global_transform * m.get_aabb(); box = box.merge(b) if have else b; have = true
			for k in m.mesh.get_surface_count():
				var src := m.get_active_material(k) as BaseMaterial3D; if src == null or src.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED: continue
				var mm := ShaderMaterial.new(); mm.shader = sh
				if src.albedo_texture == null: var w := Image.create(2, 2, false, Image.FORMAT_RGB8); w.fill(Color.WHITE); mm.set_shader_parameter("t", ImageTexture.create_from_image(w)); mm.set_shader_parameter("c", src.albedo_color)
				else: mm.set_shader_parameter("t", src.albedo_texture)
				m.set_surface_override_material(k, mm)
		if not have: print("nothing in ", f)
		var L := box.get_longest_axis_index(); var c := box.get_center(); var r := box.size.length() * 0.5
		var dir := Vector3(-1, 0.42, 0.45) if L != 0 else Vector3(0.45, 0.42, 1); cam.position = c + dir.normalized() * r * 4; cam.look_at(c); cam.near = r * 0.05; cam.far = r * 10
		var hw := 0.0; var hh := 0.0; var inv := cam.global_transform.affine_inverse()
		for k in 8: var p := inv * box.get_endpoint(k); hw = maxf(hw, absf(p.x)); hh = maxf(hh, absf(p.y))
		cam.size = maxf(hh * 2, hw * 2 * H / W) * 1.05
		for z in 2: await process_frame
		await RenderingServer.frame_post_draw
		var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); img.blit_rect(im, Rect2i(0, 0, W, H), Vector2i(i % cols * W, i / cols * H)); i += 1; s.free()
	img.save_png(a[0]); quit()
