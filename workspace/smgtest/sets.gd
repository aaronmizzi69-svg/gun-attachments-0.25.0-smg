extends "res://menu.gd"
## 0.39.0: attachments with skins on: SETS="gunskin+partskin,...", ROW=json, GUN, OUT=png, COLS. RETRO=1: with the stand-in for the game's shader.
func _craft() -> void: pass
func _gun(g: String) -> void:
	var item := _setup(g); if item == null: return
	var row: Dictionary = JSON.parse_string(OS.get_environment("ROW")); var L := OS.get_environment("SETS").split(","); var cols := int(OS.get_environment("COLS")); var W := 640; var H := 300 if item.long_gun else 420
	win.visible = false; var vp := SubViewport.new(); vp.size = Vector2i(W, H); vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.13, 0.14, 0.16); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.85, 0.9, 1); e.ambient_light_energy = 0.7; we.environment = e; vp.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-48, -50, 0); vp.add_child(sun); sun.light_energy = 1.3; var cam := Camera3D.new(); vp.add_child(cam); cam.current = true; cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var gun_node := item.hand_scene.instantiate() as Node3D; vp.add_child(gun_node); gun_node.transform = Transform3D.IDENTITY; ga._apply(gun_node, false, item.id, item, row); await frames(3)
	var box := AABB(); var have := false
	for m: MeshInstance3D in gun_node.find_children("*", "MeshInstance3D", true, false): if m.is_visible_in_tree() and m.mesh != null: var b := m.global_transform * m.get_aabb(); box = box.merge(b) if have else b; have = true
	var c := box.get_center(); var r := box.size.length() * 0.5; var ax := 0 if box.size.x > box.size.z else 2; var side := (Vector3(0.18, 0.28, 1) if ax == 0 else Vector3(-1, 0.28, 0.18)) * (-1.0 if OS.get_environment("SIDE") == "R" else 1.0); side.y = absf(side.y); cam.position = c + side.normalized() * r * 4; cam.look_at(c); cam.near = r * 0.05; cam.far = r * 10; cam.size = maxf(box.size.y * 1.25, box.size[ax] * 1.04 * H / W)
	if OS.get_environment("ZOOM") != "": cam.size /= float(OS.get_environment("ZOOM")); cam.position += cam.basis.x * float(OS.get_environment("DX")) * r
	var img := Image.create(W * cols, H * ceili(L.size() / float(cols)), false, Image.FORMAT_RGB8); var i := 0; var t0 := Time.get_ticks_msec()
	for s: String in L:
		var a := s.split("+"); for k in 200:
			ga.extras.skins.paint(gun_node, item, a[0], true, a[1]); await get_tree().process_frame
			if k > 2 and gun_node.get_meta(&"ga_skin") != "..." and gun_node.get_meta(&"ga_part_skin") != "...": break
		await RenderingServer.frame_post_draw; var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); img.blit_rect(im, Rect2i(0, 0, W, H), Vector2i(i % cols * W, i / cols * H)); i += 1
		print(s, " -> ", gun_node.get_meta(&"ga_skin"), " / ", gun_node.get_meta(&"ga_part_skin"), " set ", ga.extras.skins.set_of(a[0], a[1]), " ms ", Time.get_ticks_msec() - t0)
	img.save_png(OS.get_environment("OUT"))
