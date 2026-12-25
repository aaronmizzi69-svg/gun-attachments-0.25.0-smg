extends "res://menu.gd"
## 0.39.0: films the range as it runs by itself; start with --fixed-fps 30 (OUT GUN SKIN PSKIN ROW SECS, INSP=1: the inspect only).
func _craft() -> void: pass
func _gun(g: String) -> void:
	var id: StringName = G[g]; _setup(g); win.visible = false; UIManager.focus = false
	for w: Array in [["SKIN", String(id)], ["PSKIN", String(id) + "+"]]:
		if OS.get_environment(w[0]) != "": ga.extras.mine.skins[w[1]] = OS.get_environment(w[0])
	var row: Dictionary = JSON.parse_string(OS.get_environment("ROW"))
	var r: Control = (load("res://mods/gun_attachments/gun_range.gd") as Script).new(); r.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(r); r.size = get_viewport().get_visible_rect().size; r.mod = ga
	ga.row = row; r.show_gun(id, row); ok(r._hands != null, g + ": arms and gun")
	if ga.inspect == null: ga.inspect = (load("res://mods/gun_attachments/guns/inspect.gd") as Script).new(); ga.inspect.mod = ga; add_child(ga.inspect); ga.inspect.key = KEY_N
	r.choose(OS.get_environment("GAME") if OS.get_environment("GAME") != "" else "popup"); await frames(20); r.start()
	for i in 200:
		await frames(1); if i > 60 and ga.extras.skins._queue.is_empty() and not ga.extras.skins._busy: break
	await frames(4); var insp := OS.get_environment("INSP") != ""; var on: Variant = null; var wait := 14; var n := 0; var tail := 10
	if insp: r._hands.inspect()
	if OS.get_environment("RELOAD") != "": r._left = 0; r._hands.rounds = 0
	for frame in 400 if insp else int(OS.get_environment("SECS")) * 30:
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/%03d.png" % [out, n]); n += 1; await get_tree().process_frame
		if insp:
			if r._hands._look._t < 0.0: tail -= 1
			if tail <= 0: break
			continue
		r._aiming = frame > 40 and r._reload <= 0.0; var best: Dictionary = {}
		for t: Dictionary in r._targets: if t.want > 0.5 and t.up > 0.6 and (best.is_empty() or is_same(t, on)): best = t
		if not best.is_empty():
			if on == null or not is_same(best, on): on = best; wait = 13
			wait -= 1; var to: Vector3 = (best.node.position + Vector3(0, 1.05, 0) - r._cam.position).normalized(); r._look = r._look.lerp(Vector2(atan2(-to.x, -to.z), asin(to.y)) - r._kick, 0.26)
			if wait <= 0 and r._reload <= 0.0: r._try_shot()
		if r._left == 0 and r._reload <= 0.0: r._start_reload()
	print("FILM ", g, " ", n, " score ", r.score); r.step_out(); r.queue_free(); await frames(3)
