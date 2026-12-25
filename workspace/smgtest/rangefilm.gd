extends "res://menu.gd"
## 0.37.0: films a run on the gun range (OUT=dir GUN=smg SKIN=magma ROW='{"optic":"reflex"}'), 30 pictures a second.
func _craft() -> void: pass
func _gun(g: String) -> void:
	var id: StringName = G[g]; _setup(g); win.visible = false; UIManager.focus = false
	if OS.get_environment("SKIN") != "": ga.extras.mine.skins[String(id)] = OS.get_environment("SKIN"); ga.extras.mine.kills[String(id)] = 999
	if OS.get_environment("PSKIN") != "": ga.extras.mine.skins[String(id) + "+"] = OS.get_environment("PSKIN")
	var row: Dictionary = JSON.parse_string(OS.get_environment("ROW")) if OS.get_environment("ROW") != "" else {}
	var r: Control = (load("res://mods/gun_attachments/gun_range.gd") as Script).new(); r.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(r); r.size = get_viewport().get_visible_rect().size; r.mod = ga
	ga.row = row; r.show_gun(id, row); ok(r._hands != null, g + ": arms and gun"); for i in 240: await get_tree().process_frame; if i > 30 and ga.extras.skins._queue.is_empty() and not ga.extras.skins._busy: break
	if ga.inspect == null: ga.inspect = (load("res://mods/gun_attachments/guns/inspect.gd") as Script).new(); ga.inspect.mod = ga; add_child(ga.inspect); ga.inspect.key = KEY_N
	r.choose("popup"); await frames(40); r.start(); await frames(20); r._count = 0.001; r.set_process(false); var wait := 20; var on: Variant = null; var n := 0
	if OS.get_environment("INSP") != "":
		var v2: Node3D = r._hands.view
		for i in 120:
			v2._process(1.0 / 60.0); v2._tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; v2._tree.advance(1.0 / 60.0); r._process(1.0 / 60.0)
			if i % 20 == 0: await frames(1)
		r._hands.inspect(); var lk: Node = r._hands._look; lk.set_process(false); ok(lk._t >= 0.0, "started"); var tail := 14
		for i in 500:
			v2._process(1.0 / 60.0); v2._tree.advance(1.0 / 60.0); r._process(1.0 / 60.0); lk._process(1.0 / 60.0); r._hud._process(1.0 / 60.0)
			if lk._t < 0.0: tail -= 1
			if tail <= 0: break
			if i % 2 == 0: r._hud.queue_redraw(); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/n_%s_%03d.png" % [out, g, n]); n += 1
		print("FILM ", g, " ", n); r.step_out(); r.queue_free(); await frames(3); return
	for frame in int(OS.get_environment("SECS") if OS.get_environment("SECS") != "" else "9") * 60:
		var v: Node3D = r._hands.view; v._process(1.0 / 60.0); v._tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; v._tree.advance(1.0 / 60.0); r._process(1.0 / 60.0); r._hud._process(1.0 / 60.0); r._aiming = frame > 80 and r._reload <= 0.0; var best: Dictionary = {}
		for t: Dictionary in r._targets: if t.want > 0.5 and t.up > 0.6 and (best.is_empty() or is_same(t, on)): best = t
		if not best.is_empty():
			if on == null or not is_same(best, on): on = best; wait = 26
			wait -= 1; var to: Vector3 = (best.node.position + Vector3(0, 1.05, 0) - r._cam.position).normalized(); var want: Vector2 = Vector2(atan2(-to.x, -to.z), asin(to.y)) - r._kick
			r._look = r._look.lerp(want, 0.14)
			if wait <= 0 and r._reload <= 0.0: r._try_shot()
		if r._left == 0 and r._reload <= 0.0: r._start_reload()
		if frame % 2 == 0:
			r._hud.queue_redraw(); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/r_%s_%03d.png" % [out, g, n]); n += 1
	print("FILM ", g, " ", n, " score ", r.score); r.step_out(); r.queue_free(); await frames(3)
