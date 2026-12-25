extends "res://menu.gd"
## 0.38.0: on the range: a reload straight after a reload moves the arms, and N looks the gun over (for every gun of the mod).
func _craft() -> void: pass
func _gun(g: String) -> void:
	var id: StringName = G[g]; _setup(g); win.visible = false; UIManager.focus = false
	if ga.inspect == null: ga.inspect = (load("res://mods/gun_attachments/guns/inspect.gd") as Script).new(); ga.inspect.mod = ga; add_child(ga.inspect); ga.inspect.key = KEY_N
	var r: Control = (load("res://mods/gun_attachments/gun_range.gd") as Script).new(); r.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(r); r.size = Vector2(1280, 720); r.mod = ga
	ga.row = {}; r.show_gun(id, {}); r.choose("free"); r.start(); await frames(80); if r._hands == null: ok(false, g + ": hands"); return
	var h: Node3D = r._hands; var v: Node3D = h.view; ok(r.running and v.is_equipped(), g + ": drawn")
	ok(r._look_key() == KEY_N, g + ": the range knows the key"); for w in 200:
		if not v._busy and not bool(v._tree.get(&"parameters/shot/active")): break
		await frames(1)
	h.inspect(); await get_tree().create_timer(0.35).timeout; var lk: Node = h._look; ok(lk != null and lk._t > 0.0 and lk._w > 0.5, "%s: N looks it over" % g)
	r._cool = 0.0; r._try_shot(); await frames(25); ok(lk._t < 0.0, g + ": a shot ends that")
	r.set_process(false); await frames(2); r._left = 0; h.reload(1.0)
	for i in 200:
		h.tick(1.0 / 60.0, false, false, false)
		if h._reload_left <= 0.0: break
	h.rounds = 1; h.fired(0); h.reload(1.0); h.tick(1.0 / 60.0, false, false, false)
	ok(v._oneshot == &"reload" and v._busy and v._t > v.clip_length(&"reload") - 0.1, "%s: reloads again right after a reload" % g)
	r.set_process(true); r.step_out(); r.queue_free(); await frames(3)
