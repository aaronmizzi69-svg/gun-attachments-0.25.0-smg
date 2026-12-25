extends "res://pages.gd"
## 0.37.0: the upgrade path with every gun of the mod loaded, as in the game: which guns it shows.
func _gun(_g: String) -> void:
	if ga.has_meta(&"done"): return
	ga.set_meta(&"done", true)
	win.show_path()
	for g: String in G: _setup(g); if g in ["ar15", "sniper_rifle"]: gun_node._register_unlocks()
	var h := H.new(); h.name = "Heists"; for n: Node in get_tree().root.get_children(): if n.name == "Heists": n.free()
	get_tree().root.add_child.call_deferred(h); await frames(2)
	ga._register_unlocks(); ga.guard = ga.PathGuard.new(); ga.guard.mod = ga; ga.add_child(ga.guard); ga._guard_path()
	me.held = null; win.show_path(); await frames(60)
	for c: Dictionary in ga.guard.path(): print("COLUMN ", c.get("id", c), ": ", (c.get("rows", c.get("perks", [])) as Array).map(func(r: Variant) -> String: return "%s%s" % [r.get("name", ""), " $%d" % int(r.get("price", 0))] if r is Dictionary else str(r)))
	print("CARDS ", win._upgrades._cards.keys())
	for g: String in G.values():
		var has := false
		for q: String in win._upgrades._cards: var row: Dictionary = h.hmu_row(StringName(q)); if String(row.get("item", "")) == g: has = true
		ok(has, g + " is on the upgrade path")
	await shot("path_all")
