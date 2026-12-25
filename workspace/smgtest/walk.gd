extends "res://menu_shot.gd"
## 0.38.0: the walkthrough: the first card, the tour, the last card, once only; and inspecting a gun on the range. OUT=dir: pictures.
func _gun(g: String) -> void:
	if g != "smg": return
	var id: StringName = G[g]; var gun: Node = (load("res://mods/gun_attachments/guns/smg/main.gd") as Script).new(); add_child(gun); gun.set_process(false); gun._mod_init(null, {"id": g})
	if gun._scene == null: gun._scene = gun._build_held_scene()
	var item := ItemDB.get_item(id); item.gun = true; item.long_gun = true; item.display_name = "SMG"; item.hand_scene = gun._scene; item.long_gun = true
	me.held = item; ga.row = {}; win.is_open = false; win.visible = false; UIManager.focus = true; ga._window = win
	ga.inspect = (load("res://mods/gun_attachments/guns/inspect.gd") as Script).new(); ga.inspect.mod = ga; add_child(ga.inspect); ga.inspect.key = KEY_N
	var pf: RefCounted = (load("res://mods/gun_attachments/player_file.gd") as Script).new(); pf.file = "user://walk_test.json"; if FileAccess.file_exists(pf.file): DirAccess.remove_absolute(pf.file)
	var w: Node = (load("res://mods/gun_attachments/walkthrough.gd") as Script).new(); w.mod = ga; w.file = pf; ga.walkthrough = w; add_child(w)
	await frames(80); ok(w._card != null and w._card.visible, "first gun: the card shows"); await shot("walk_0")
	win.is_open = true; win.visible = true; UIManager.focus = false; win.show_gun(id); await frames(90)
	var t: Control = win._face.get_node_or_null("Tour"); ok(t != null and w._card == null, "the tour starts when the gunsmith opens"); if t == null: return
	for i in 5:
		await frames(60); await shot("walk_%d" % (i + 1)); var r: Rect2 = t._box.get_rect(); ok(Rect2(Vector2.ZERO, t.size).encloses(r) and not r.grow(-2).intersects(t._target()), "step %d: on the screen, beside what it is about" % (i + 1))
		await click(t._next.get_global_rect().get_center())
	await frames(5); ok(win._face.get_node_or_null("Tour") == null and pf.seen.has("tour"), "over after the last one, and kept")
	await click(win._help.get_global_rect().get_center()); await frames(5); t = win._face.get_node_or_null("Tour"); ok(t != null, "HOW IT WORKS plays it again"); await click(t._box.find_child("Skip", true, false).get_global_rect().get_center()); await frames(5); ok(win._face.get_node_or_null("Tour") == null, "skipped")
	win.is_open = false; win.visible = false; UIManager.focus = true; await frames(60); ok(w._card != null, "back in the game: the keys"); await shot("walk_6")
	pf.save_if_needed(); var p2: RefCounted = pf.get_script().new(); p2.file = pf.file; p2.load_file(); ok(p2.seen.has("tour"), "kept in the player's own file"); w.queue_free()
	var w2: Node = (load("res://mods/gun_attachments/walkthrough.gd") as Script).new(); w2.mod = ga; w2.file = p2; add_child(w2); await frames(40); ok(w2._card == null, "not again another day"); w2.queue_free(); ga.walkthrough = null
	# the hover text and the key list
	ok(ga._u_hint().contains("N to inspect"), "hover text: " + ga._u_hint())
	var seen := []; var kh := Hints.new(); add_child(kh); ga._key_hints = kh; ga._tick_hints(); for r: Dictionary in kh.rows: seen.append(r.text)
	ok("Inspect" in seen, "key list: %s" % [seen]); ga._key_hints = null
	gun.queue_free()
class Hints extends Node:
	var rows := []
	func set_rows(r: Array) -> void: rows = r
func _craft() -> void: pass
