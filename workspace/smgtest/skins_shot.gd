extends Node
## Every skin on a gun: GUN=glb path (from guns/), OUT=png, LONG=0/1
func _ready() -> void:
	var sk: Node = (load("res://mods/gun_attachments/skins.gd") as Script).new(); add_child(sk)
	var it := ItemData.new(); it.long_gun = OS.get_environment("LONG") != "0"
	var ids: Array = ([""] + sk.SKINS.keys()) if OS.get_environment("SK") == "" else Array(OS.get_environment("SK").split(",")); var W := 640; var H := 250; var cols := 3; var img := Image.create(W * cols, H * ceili(ids.size() / float(cols)), false, Image.FORMAT_RGB8)
	var vp := SubViewport.new(); vp.size = Vector2i(W, H); vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.24, 0.26, 0.29); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.85, 0.9, 1); e.ambient_light_energy = 0.7; we.environment = e; vp.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-48, -50, 0); vp.add_child(sun); sun.light_energy = 1.4
	var cam := Camera3D.new(); vp.add_child(cam); cam.current = true; cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var d := GLTFDocument.new(); var st := GLTFState.new(); d.append_from_file(ProjectSettings.globalize_path(("res://mods/gun_attachments/guns/" + OS.get_environment("GUN")) if not OS.get_environment("GUN").begins_with("/") else OS.get_environment("GUN")), st); var s := d.generate_scene(st) as Node3D; vp.add_child(s)
	var box := AABB(); var have := false
	for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false): var b := m.global_transform * m.get_aabb(); box = box.merge(b) if have else b; have = true
	var c := box.get_center(); var r := box.size.length() * 0.5; cam.position = c + Vector3(-1, 0.35, 0.25).normalized() * r * 4; cam.look_at(c); cam.near = r * 0.05; cam.far = r * 10; cam.size = maxf(box.size.y * 1.35, box.size.z * 1.02 * H / W)
	for i in ids.size():
		for k in 90:
			sk.paint(s, it, ids[i]); await get_tree().process_frame
			if k > 3 and String(s.get_meta(&"ga_skin", "")) == ids[i]: break
		await RenderingServer.frame_post_draw
		var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); img.blit_rect(im, Rect2i(0, 0, W, H), Vector2i(i % cols * W, i / cols * H)); print(ids[i], " ", s.get_meta(&"ga_skin", "-"))
	img.save_png(OS.get_environment("OUT")); get_tree().quit()
