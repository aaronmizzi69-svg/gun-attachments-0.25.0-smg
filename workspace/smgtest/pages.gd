extends "res://menu.gd"
## 0.37.0: the gunsmith's new pages: skins, builds, range and the upgrade path, driven by clicks like a player would.
class H extends Node:
	var perks := {}; var bought := []; var rows: Array = []
	func hood_mod_unlocks() -> int: return 4
	func hmu_row(id: StringName) -> Dictionary:
		for r: Dictionary in Engine.get_meta(&"hood_mod_unlocks").perks: if StringName(r.id) == id: return r
		return {}
	func hmu_craft_missing(id: StringName) -> Array: return ["x"] if hmu_row(id).has("craft") and not perks.has(String(id)) else []
	func perk_unlocked(id: StringName) -> bool: return perks.has(String(id)) or bool(hmu_row(id).get("default", false))
	func perk_blocker(id: StringName) -> String:
		var a := StringName(hmu_row(id).get("after", &"")); return "Craft the home-made parts first." if not hmu_craft_missing(id).is_empty() else ("Unlock %s first." % a if a != &"" and not perk_unlocked(a) else ("Need $60,000 in the family bank." if int(hmu_row(id).get("price", 0)) > 30000 else ""))
	func _server_unlock_perk(id: StringName, _p: Variant) -> void: perks[String(id)] = true; bought.append(id)
func _craft() -> void: pass
func _btn(path: String) -> Button: return win.find_child(path, true, false) as Button
func _gun(g: String) -> void:
	var item := _setup(g); if item == null: return
	var id := item.id; var ex: Node = ga.extras; me.held = item; ga.row = {}; me.inventory.n = {}
	if ga.guard == null:
		var h := H.new(); h.name = "Heists"; for n: Node in get_tree().root.get_children(): if n.name == "Heists": n.free()
		get_tree().root.add_child.call_deferred(h); await frames(2)
		for gid: String in ["pistol", "shotgun", "rifle"]: if ItemDB.get_item(StringName(gid)) == null: var it := ItemData.new(); it.id = StringName(gid); it.display_name = gid; it.gun = true; ItemDB.items[gid] = it
		ga._register_unlocks(); ga.guard = ga.PathGuard.new(); ga.guard.mod = ga; ga.add_child(ga.guard); ga._guard_path()
	win.show_gun(id); await frames(40)
	# skins
	await click(_btn("Page_skins").get_global_rect().get_center()); await frames(60); ok(win.page == "skins" and _btn("Skin_woodland") != null, g + ": the SKINS page opens")
	ok(ex.skins.swatches_ready() == ex.skins.SKINS.size(), "%s: %d swatches are drawn" % [g, ex.skins.swatches_ready()]); await shot(g + "_skins")
	ok(not ex.wear_skin(id, "gold") and ex.skin_of(me, id) == "", g + ": a locked skin can't be put on")
	await click(_btn("Skin_woodland").get_global_rect().get_center()); await frames(40); ok(ex.skin_of(me, id) == "woodland" and String(win._gun_node.get_meta(&"ga_skin", "")) == "woodland", g + ": clicking a skin puts it on the gun")
	for k in 100: ex._count_kill(String(id))
	ok(ex.wear_skin(id, "magma") and ex.skin_open(id, "tiger") and not ex.skin_open(id, "chrome"), g + ": 100 kills open the skins up to Magma, not Chrome"); await frames(50); await shot(g + "_skin_on")
	# 0.39.0: the attachments' own skins, and a set
	await click(_btn("Kind_parts").get_global_rect().get_center()); await frames(60); ok(_btn("Part_wrap") != null and _btn("Skin_woodland") == null, g + ": ATTACHMENTS shows the attachment skins"); await shot(g + "_parts")
	ok(not ex.wear_skin(id, "veins", true) and not ex.wear_skin(id, "woodland", true) and not ex.wear_skin(id, "wrap") and ex.part_skin_of(me, id) == "", g + ": no locked one, no gun skin on the parts, no part skin on the gun")
	await click(_btn("Part_wrap").get_global_rect().get_center()); await frames(60); ok(ex.part_skin_of(me, id) == "wrap" and ex.skin_of(me, id) == "magma" and String(win._gun_node.get_meta(&"ga_part_skin", "")).trim_suffix("+") == "wrap", "%s: clicking one puts it on the attachments only (%s)" % [g, win._gun_node.get_meta(&"ga_part_skin", "")])
	ok(ex.wear_skin(id, "molten", true) and ex.set_on(id) == "Eruption", g + ": Magma and Molten are a set: " + ex.set_on(id)); await frames(70); ok(win.find_child("SetLine", true, false) != null, g + ": the set is named"); ok(_painted(win._gun_node, ex.skins), g + ": the set is really painted on"); await shot(g + "_set")
	await click(_btn("Kind_gun").get_global_rect().get_center()); await frames(30); ok(_btn("Skin_woodland") != null, g + ": and back to GUN")
	# builds
	var slots: Array = ga.SLOTS if ga.SLOTS is Array else ga.SLOTS.keys(); for s: String in slots: if ga.slot_state(id, s) == "open": var o: Array = ga.options_for(id, s); if not o.is_empty(): ga.row[s] = o[0]
	var first: Dictionary = ga.row.duplicate(); await click(_btn("Page_builds").get_global_rect().get_center()); await frames(30)
	var e := win.find_child("NewName", true, false) as LineEdit; e.text = "Night job"; win._list_page._keep(); await frames(20); ok(ex.builds_of(id).size() == 1 and ex.builds_of(id)[0].row == first and ex.builds_of(id)[0].skin == "magma" and ex.builds_of(id)[0].parts == "molten", g + ": SAVE keeps the parts and the skin")
	ga.row = {}; ex.wear_skin(id, ""); ex.wear_skin(id, "", true); await frames(20); ok(ex.missing(id, ex.builds_of(id)[0]).size() == first.size(), "%s: says which %d parts aren't in the bag" % [g, first.size()]); await shot(g + "_builds_short")
	for s: String in first: me.inventory.n[String(ga.item_id_of(first[s]))] = 1
	await frames(30); await click((win.find_child("Build_0", true, false).find_child("Use", true, false) as Button).get_global_rect().get_center()); await frames(30); ok(ga.row == first and ex.skin_of(me, id) == "magma" and ex.part_skin_of(me, id) == "molten", "%s: PUT ON fits all of it and the skin" % g)
	ex.keep_build(id, "Second"); await frames(30); await shot(g + "_builds")
	# a new save, a new session: the same file
	ex.mine.save_if_needed(); var again: RefCounted = ex.PlayerFile.new(); again.file = ex.mine.file; again.load_file(); ok(again.skins == ex.mine.skins and again.kills == ex.mine.kills and again.builds == ex.mine.builds, g + ": skins, kills and builds read back the same from the player's own file")
	# range
	ga._gun_nodes = {g: gun_node}; UIManager.focus = false
	await click(_btn("Page_range").get_global_rect().get_center()); await frames(30); var r: Control = win._range; await shot(g + "_range")
	ok(r._hands != null and r._hands.view != null and r._hands.view.is_inside_tree(), g + ": the range has your arms and gun"); ok(not r.inside and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, g + ": nothing is caught before you step in")
	await click(_btn("Start").get_global_rect().get_center()); await frames(3); ok(r.inside and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and r._box.size == get_viewport().get_visible_rect().size, g + ": STEP IN: the whole screen, the mouse caught"); await frames(25); await shot(g + "_in")
	var k0: Vector2 = r._look; var mv := InputEventMouseMotion.new(); mv.relative = Vector2(-120, 60); get_viewport().push_input(mv); await frames(2); ok(r._look.x > k0.x and r._look.y < k0.y, g + ": the mouse turns the view")
	for down in [true, false]: var ke := InputEventKey.new(); ke.keycode = KEY_D; ke.physical_keycode = KEY_D; ke.pressed = down; get_viewport().push_input(ke); await frames(20)
	ok(r._cam.position.x > 0.05 and absf(r._cam.position.y - 1.62) < 0.02, "%s: D walks to the right (%.2f m)" % [g, r._cam.position.x])
	UIManager.focus = true; await frames(3); ok(r._pointer and Input.mouse_mode == Input.MOUSE_MODE_CONFINED_HIDDEN, g + ": if catching the mouse wakes the game's player, it follows the cursor instead"); UIManager.focus = false
	var esc := InputEventKey.new(); esc.keycode = KEY_ESCAPE; esc.physical_keycode = KEY_ESCAPE; esc.pressed = true; get_viewport().push_input(esc); await frames(3)
	ok(not r.inside and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and r._box.get_parent() == r and win.page == "range", g + ": ESC: back in the gunsmith")
	for d: String in ["bull", "popup", "movers"]:
		r.choose(d); var m: Array = r.marks(); ok(m[0] > 0 and m[0] < m[1] and m[1] < m[2], "%s %s: medals at %s" % [g, d, m]); r.start(); r._count = 9.0; await frames(3); r._count = 0.001; r.set_process(false); var frame := 0; var off := 0.0; var seen := {}
		while (r.running or r._count > 0.0) and frame < 3000:                  # a steady player: aims for the middle, shoots when it can, a third of a second to find the next one
			frame += 1; var v: Node3D = r._hands.view; v._process(1.0 / 60.0); v._tree.advance(1.0 / 60.0); r._process(1.0 / 60.0); r._hud._process(1.0 / 60.0); r._aiming = true; var best: Dictionary = {}
			if v._busy: seen[String(v._oneshot)] = int(seen.get(String(v._oneshot), 0)) + 1
			for t: Dictionary in r._targets: if t.want > 0.5 and t.up > 0.9 and (best.is_empty() or t == r.get_meta(&"on", null)): best = t
			if best.is_empty(): continue
			if not is_same(best, r.get_meta(&"on", null)): r.set_meta(&"on", best); r.set_meta(&"wait", 20)
			r.set_meta(&"wait", int(r.get_meta(&"wait", 0)) - 1); var at: Vector3 = best.node.position + (Vector3.ZERO if d == "bull" else Vector3(0, 0.9, 0)); var to: Vector3 = (at - r._cam.position).normalized(); r._look = Vector2(atan2(-to.x, -to.z), asin(to.y)) - r._kick; r._cam.rotation = Vector3(r._look.y + r._kick.y, r._look.x + r._kick.x, 0.0)
			if int(r.get_meta(&"wait")) <= 0: r._try_shot()
			if frame == (260 if d != "bull" else 90): for z in 4: r._hud.queue_redraw(); await get_tree().process_frame
			if frame == (260 if d != "bull" else 90): await shot("%s_range_%s" % [g, d])
			if r._reload > 0.0 and absf(r._reload - r._reload_all * 0.5) < 0.009 and d == "popup" and not r.has_meta(&"pic"): r.set_meta(&"pic", 1); await get_tree().process_frame; await shot(g + "_range_reload")
		r.set_process(true); print("RANGE %s %s: %d points, %d shots, %d hits, medal %d (%s) clips %s" % [g, d, r.score, r._shots, r._hits, r._board[0] if not r._board.is_empty() else -1, m, seen]); ok(not r._board.is_empty() and r.score > 0, "%s %s: ends with a score" % [g, d])
		ok(seen.has("fire") and (d == "bull" or seen.has("reload") or r._left > 0), "%s %s: the arms shoot%s" % [g, d, "" if d == "bull" else " and reload"]); ok(r._reload <= 0.0 or r._left < r._mag, g + ": no reload is left hanging")
		if d == "popup": await shot(g + "_range_end")
	ok(int(ex.mine.scores[String(id)].popup) > 0, g + ": the best score is kept"); r.choose("free"); r.start(); await frames(60); ok(r.running, g + ": free shooting has no clock"); r._try_shot(); await frames(2); ok(r._left == r._mag - 1, g + ": and shoots"); r._start_reload(); await frames(8); await shot(g + "_free")
	await click(Vector2(5, 5)); r.step_out(); await frames(3)
	r.start(); await frames(2); win.visible = false; await frames(3); ok(not r.inside and r._hands == null and not r._layer.visible, g + ": the menu closed under it: nothing is left behind"); win.visible = true; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; await frames(3)
	# upgrades
	await click(_btn("Page_upgrades").get_global_rect().get_center()); await frames(30); var u: Control = win._upgrades; var h2: Node = get_node("/root/Heists"); ok(u._cards.size() >= 40, "%s: the upgrade path shows %d entries" % [g, u._cards.size()]); await shot(g + "_upgrades")
	var want := ""; for q: String in u._cards: if ga.guard.state(h2.hmu_row(StringName(q)))[0] == "open": want = q; break
	u._pick = want; u._sig = ""; u.refresh(); await click(u._button.get_global_rect().get_center()); ok(not h2.bought.has(StringName(want)), g + ": one press doesn't buy"); await click(u._button.get_global_rect().get_center()); ok(h2.bought.has(StringName(want)), g + ": the second press buys (%s)" % want)
	var reg: Dictionary = Engine.get_meta(&"hood_mod_unlocks"); var n: int = reg.perks.size(); reg.perks = []; reg.columns = []; ga.guard.look(); ok(ga.guard.path().size() == 9 and u._cards.size() >= 40, "%s: another mod empties the list: all is back (%d of %d)" % [g, reg.perks.size(), n])
	me.held = null; win.show_path(); await frames(20); ok(win.page == "upgrades" and u.is_visible_in_tree() and _btn("Page_parts").disabled, g + ": with no gun in hand the path still shows")
	gun_node.queue_free(); await frames(2)
# 0.40.0: the texture on the gun differs from its own one
func _painted(host: Node3D, sk: Node) -> bool:
	for mi: MeshInstance3D in sk._parts(host):
		var t: Texture2D = sk._texture_of(mi.get_active_material(0))
		if t == null or not t.has_meta(&"ga_from"): continue
		var a := t.get_image(); var b: Image = (t.get_meta(&"ga_from") as Texture2D).get_image(); if b.is_compressed(): b.decompress()
		a.resize(32, 32); b.resize(32, 32); var d := 0.0
		for y in 32: for x in 32: var p := a.get_pixel(x, y); var q := b.get_pixel(x, y); d += absf(p.r - q.r) + absf(p.g - q.g) + absf(p.b - q.b)
		if d / 1024.0 < 0.05: return false
	return true
