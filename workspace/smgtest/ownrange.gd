extends "res://menu.gd"
## 0.37.0: the gun range with the game's own Rifle, Pistol and Shotgun: their own views, clips, shots and reloads. OUT=dir: pictures.
func _craft() -> void: pass
func _gun(_g: String) -> void:
	if ga.has_meta(&"done"): return
	ga.set_meta(&"done", true); ItemDB.items["rifle"].id = &"rifle"; ItemDB.items["rifle"].gun = true; ItemDB.items["rifle"].long_gun = true; ItemDB.items["rifle"].automatic = true; _setup("smg"); win.visible = false; UIManager.focus = false
	for g: String in ["rifle", "pistol", "shotgun"]:
		if not OS.get_environment("OWN") in ["", g]: continue
		var r: Control = (load("res://mods/gun_attachments/gun_range.gd") as Script).new(); r.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(r); r.size = get_viewport().get_visible_rect().size; r.mod = ga
		var row := {"optic": "reflex"} if g != "shotgun" else {}; var opts: Array = ga.options_for(StringName(g), "magazine"); if not opts.is_empty(): row["magazine"] = opts[0]
		ga.row = row; r.show_gun(StringName(g), row); ok(r._hands != null and r._hands._gun == null, g + ": its own view is made")
		if r._hands == null:
			var hh: Node3D = (load("res://mods/gun_attachments/range_hands.gd") as Script).new(); add_child(hh); print("DBG ", ResourceLoader.exists("res://scenes/weapons/rifle_fp.tscn"), " ", hh.setup(ga, ItemDB.get_item(StringName(g)), row, r._cam, me), " ", hh.view, " ", hh.view.get("_model") if hh.view else "", " ", hh.view.get("_tree") if hh.view else ""); r.free(); continue
		if false: pass
		r.choose("free"); r.start(); await frames(70); var v: Node3D = r._hands.view; ok(r.running and v.is_equipped(), g + ": drawn"); await shot(g + "_hip")
		r._try_shot(); await frames(2); ok(v._oneshot == &"fire" and r._left == r._mag - 1, g + ": shoots"); await frames(40)
		r._aiming = true; await frames(50); print(g, " aimed ", r._aim); await shot(g + "_aim"); r._aiming = false; r._start_reload(); await frames(int(r._reload * 20)); ok(v._oneshot == &"reload", "%s: reloads (%.2f s)" % [g, r._reload_all]); await shot(g + "_reload"); await frames(130); ok(r._left == r._mag and r._reload <= 0.0, g + ": full again")
		r.step_out(); r.queue_free(); await frames(5)
