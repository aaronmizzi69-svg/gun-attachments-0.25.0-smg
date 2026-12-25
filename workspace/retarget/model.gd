extends SceneTree
## Looks at ga_smg.glb: left side, right side and top, 1 cm marks every 5 cm; and the source's hand on its magazine / bolt.
func _initialize() -> void:
	var doc := GLTFDocument.new(); var st := GLTFState.new(); doc.append_from_file("res://ga_smg.glb", st)
	var m := doc.generate_scene(st) as Node3D
	var vp := SubViewport.new(); vp.size = Vector2i(1200, 600); vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(vp)
	vp.add_child(m)
	for n in m.find_children("*", "MeshInstance3D", true, false): print("M ", n.name, " ", (n as MeshInstance3D).get_aabb())
	var env := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.5, 0.55, 0.6)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 2.0; env.environment = e; vp.add_child(env)
	for i in 12:
		var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.001, 0.01, 0.001) if i % 2 else Vector3(0.001, 0.03, 0.001); b.mesh = bm; b.position = Vector3(0, 0.07, i * 0.05); vp.add_child(b)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-40, -60, 0); vp.add_child(sun)
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 0.3; vp.add_child(cam); cam.current = true; cam.near = 0.01
	var mid := Vector3(0, -0.06, 0.26)
	var k := 0
	for d in [Vector3(-1, 0, 0), Vector3(1, 0, 0), Vector3(0, 1, 0)]:
		cam.transform = Transform3D(Basis.looking_at(-d, Vector3.UP if absf(d.y) < 0.5 else Vector3(1, 0, 0)), mid + d)
		for f in 3: await process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("res://model_%d.png" % k); k += 1
	quit()
