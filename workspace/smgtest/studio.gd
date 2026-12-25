extends "res://menu.gd"
## Promo stills: one gun, clear background. GUN SKIN PSKIN ROW OUT YAW PITCH W H N (N>1: a turn of SPAN degrees)
func _craft() -> void: pass
func _env(k: String, d: String) -> String: return OS.get_environment(k) if OS.get_environment(k) != "" else d
func _gun(g: String) -> void:
	var item := _setup(g); if item == null: return
	var row: Dictionary = JSON.parse_string(_env("ROW", "{}")); var W := int(_env("W", "1920")); var H := int(_env("H", "1080"))
	win.visible = false; var vp := SubViewport.new(); vp.size = Vector2i(W, H); vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_4X; vp.transparent_bg = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_CLEAR_COLOR; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.75, 0.82, 1); e.ambient_light_energy = 0.5
	var sm := ProceduralSkyMaterial.new(); sm.sky_top_color = Color(0.9, 0.95, 1); sm.sky_horizon_color = Color(0.25, 0.28, 0.35); sm.ground_bottom_color = Color(0.05, 0.05, 0.07); sm.ground_horizon_color = Color(0.3, 0.22, 0.14); var sky := Sky.new(); sky.sky_material = sm; e.sky = sky; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	we.environment = e; vp.add_child(we)
	var cam := Camera3D.new(); vp.add_child(cam); cam.current = true; cam.fov = 22
	for l: Array in [[Vector3(-0.5, 0.9, 1.0), Color(1, 0.96, 0.9), 1.5], [Vector3(0.9, 0.5, -0.8), Color(1.0, 0.62, 0.25), 2.2], [Vector3(-1.0, 0.35, -0.7), Color(0.4, 0.65, 1.0), 2.0]]:
		var d := DirectionalLight3D.new(); cam.add_child(d); d.transform.basis = Basis.looking_at(-(l[0] as Vector3).normalized()); d.light_color = l[1]; d.light_energy = l[2]
	var gun_node := item.hand_scene.instantiate() as Node3D; vp.add_child(gun_node); gun_node.transform = Transform3D.IDENTITY; ga._apply(gun_node, false, item.id, item, row); await frames(3)
	for k in 300:
		ga.extras.skins.paint(gun_node, item, OS.get_environment("SKIN"), true, OS.get_environment("PSKIN")); await get_tree().process_frame
		if k > 2 and gun_node.get_meta(&"ga_skin") != "..." and gun_node.get_meta(&"ga_part_skin") != "...": break
	var pts := PackedVector3Array()
	for m: MeshInstance3D in gun_node.find_children("*", "MeshInstance3D", true, false): if m.is_visible_in_tree() and m.mesh != null: for p: Vector3 in m.mesh.get_faces(): pts.append(m.global_transform * p)
	var box := AABB(pts[0], Vector3.ZERO); for p in pts: box = box.expand(p)
	var c := box.get_center(); var r := box.size.length() * 0.5; var n := int(_env("N", "1")); var side := -90.0 if box.size.z > box.size.x else 0.0
	for i in n:
		var yaw := deg_to_rad(side + float(_env("YAW", "25")) + float(_env("SPAN", "50")) * i / n); var pit := deg_to_rad(float(_env("PITCH", "12")))
		var dir := Vector3(sin(yaw) * cos(pit), sin(pit), cos(yaw) * cos(pit)); var far := r / tan(deg_to_rad(11.0)) * (0.62 if W > H else 1.0)
		var look := c
		if n == 1:      # fits the picture exactly
			for go in 4:
				cam.position = look + dir * far; cam.look_at(look); var lo := Vector2(9e9, 9e9); var hi := -lo
				for p in pts: var q := cam.unproject_position(p); lo = lo.min(q); hi = hi.max(q)
				look = look + cam.basis.x * (((lo.x + hi.x) / 2 - W / 2.0) / H * 2 * far * tan(deg_to_rad(11.0))) - cam.basis.y * (((lo.y + hi.y) / 2 - H / 2.0) / H * 2 * far * tan(deg_to_rad(11.0)))
				far *= maxf((hi.x - lo.x) / (W * 0.94), (hi.y - lo.y) / (H * 0.94))
		cam.position = look + dir * far; cam.look_at(look); cam.near = 0.02; cam.far = 50
		await get_tree().process_frame; await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png(OS.get_environment("OUT") + ("" if n == 1 else "_%03d.png" % i))
	print("STUDIO ", g, " ", gun_node.get_meta(&"ga_skin"), "/", gun_node.get_meta(&"ga_part_skin"))
