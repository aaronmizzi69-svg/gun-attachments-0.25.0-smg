extends SceneTree
## Sheets of the game's own pistol or shotgun clips with one of our guns fitted as mod_gun.gd _fit_fp does.
## -- <pistol|shotgun> <clip glb> <gun glb or -> <hand x,y,z> <n> <out.png> <fp|side|right>
const B := {"pistol": ["game/Base_Pistol.glb", Vector3(-0.12483715, 0.027988687, 0.74006546), "game/pistol_idle_loop.glb"], "shotgun": ["game/BaseShotgun.glb", Vector3(-0.133, -0.032, 0.91), "game/Shotgun_Idle.glb"]}
const FIT := {"pistol": [0.19075036, 0.0, 0.19], "shotgun": [0.64722794, 0.0, 0.95]}
func ld(p: String) -> Node3D:
	var d := GLTFDocument.new(); var s := GLTFState.new(); d.append_from_file("res://" + p, s); return d.generate_scene(s)
func remap_(a: Animation) -> Animation:
	var an := a.duplicate(true) as Animation
	for k in an.get_track_count():
		var p := str(an.track_get_path(k))
		if p.contains(":"): continue
		var q := p.split("/"); an.track_set_path(k, NodePath("%s/Skeleton3D:%s" % [q[0], q[-1]]))
	return an
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); var b: Array = B[a[0]]; var W := 480; var H := 300
	var vp := SubViewport.new(); vp.size = Vector2i(W, H); vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(vp)
	var g := ld(b[0]); vp.add_child(g); await process_frame
	var gk: Skeleton3D
	for s: Skeleton3D in g.find_children("*", "Skeleton3D", true, false): if s.get_bone_count() < 20: gk = s
	var ap := AnimationPlayer.new(); g.add_child(ap); ap.root_node = ap.get_path_to(g); var lib := AnimationLibrary.new()
	for k in [["idle", b[2]], ["clip", "game/" + a[1]]]:
		var c := ld(k[1]); var x := c.find_child("AnimationPlayer", true, false) as AnimationPlayer; lib.add_animation(k[0], remap_(x.get_animation(x.get_animation_list()[0])))
	ap.add_animation_library("", lib); ap.play("idle"); ap.seek(0, true); ap.advance(0)
	var mi_i := gk.find_bone("Main"); var bi := (gk.global_transform * gk.get_bone_global_pose(mi_i)).affine_inverse()
	print(a[0], " skeleton bones ", range(gk.get_bone_count()).map(func(i: int) -> String: return "%s %s" % [gk.get_bone_name(i), bi * gk.global_transform * gk.get_bone_global_pose(i).origin]))
	var box := AABB(); var have := false
	for m: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
		if String(m.name).to_lower().contains("arm") and not String(m.name).begins_with("Forearm_"): continue
		if m.skin == null: continue
		for i in m.skin.get_bind_count():
			if m.skin.get_bind_bone(i) == mi_i or String(m.skin.get_bind_name(i)) == "Main":
				if String(m.name).to_lower().contains("arm"): break
				for k in 8:
					var pt := m.skin.get_bind_pose(i) * m.mesh.get_aabb().get_endpoint(k); box = box.expand(pt) if have else AABB(pt, Vector3.ZERO); have = true
				break
	var mz := bi * (b[1] as Vector3); print("box ", box, " muzzle ", mz)
	if a[2] != "-":
		var L := box.get_longest_axis_index(); var up_i := -1
		for i in 3: if i != L and (up_i < 0 or box.size[i] > box.size[up_i]): up_i = i
		var f := Vector3.ZERO; f[L] = 1.0 if mz[L] >= box.get_center()[L] else -1.0; var up := Vector3.ZERO; up[up_i] = 1.0 if mz[up_i] >= box.get_center()[up_i] else -1.0
		var F: Array = FIT[a[0]]; var s := box.size[L] / float(F[2]); var bs := Basis(up.cross(-f), up, -f).scaled(Vector3.ONE * s); var h := a[3].split(","); var hand := Vector3(float(h[0]), float(h[1]), float(h[2]))
		var hz := float(OS.get_environment("HZ")) if OS.get_environment("HZ") != "" else 0.0
		var t := mz - f * (float(F[0]) - hz) * s + up * hand.y * s; var model := ld("../../ga/gun_attachments/guns/" + a[2]) if false else null
		var d := GLTFDocument.new(); var st := GLTFState.new(); d.append_from_file("/home/user/ga/gun_attachments/guns/" + a[2], st); model = d.generate_scene(st)
		var bt := BoneAttachment3D.new(); gk.add_child(bt); bt.bone_name = "Main"; bt.add_child(model); model.transform = Transform3D(bs, t - bs * hand); print("scale ", s, " fit ", model.transform)
		for m: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false): if m.skin != null and m.name != &"ArmsMesh" and not (OS.get_environment("SHOWFORE") == "1" and String(m.name).begins_with("Forearm_")): m.visible = false
	var cam := Camera3D.new(); cam.near = 0.01; vp.add_child(cam); cam.current = true; var vw := a[6]
	if vw == "fp": cam.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.08, 0)); cam.fov = 75
	else:
		var at := Vector3(-0.12, -0.08, 0.45); var fr := at + (Vector3(0.75, 0.1, 0.05) if vw == "side" else Vector3(-0.75, 0.2, -0.1)); cam.transform = Transform3D(Basis.looking_at(at - fr, Vector3.UP), fr); cam.fov = 50
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, 150, 0); vp.add_child(sun)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.42, 0.45, 0.5); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.8; we.environment = e; vp.add_child(we)
	var n := int(a[4]); var img := Image.create(W * 5, H * ceili(n / 5.0), false, Image.FORMAT_RGB8); var an := ap.get_animation("clip"); ap.play("clip"); ap.speed_scale = 0
	for k in n:
		ap.seek(an.length * 0.999 * k / (n - 1), true); await process_frame; await process_frame; await RenderingServer.frame_post_draw
		var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); img.blit_rect(im, Rect2i(0, 0, W, H), Vector2i(k % 5 * W, k / 5 * H))
	img.save_png(a[5]); quit()
