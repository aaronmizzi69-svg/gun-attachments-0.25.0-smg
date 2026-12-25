extends Node
## Reshape Link tests: the patched perk catalog with Gun Attachments' real shared-unlock code, and
## main.gd against stand-ins of Reshape UI's screens (same names and layout as Reshape UI 1.2.0).

var _pass := 0
var _fail := 0


func ok(cond: bool, what: String) -> void:
	if cond:
		_pass += 1
	else:
		_fail += 1
		print("FAIL: ", what)


func _ready() -> void:
	await _run()
	print("RESULT %d passed, %d failed" % [_pass, _fail])
	get_tree().quit(1 if _fail > 0 else 0)


func _registry() -> void:
	var perks: Array = []
	var hood := [["weapon_homemade_pistol", 500, "homemade_pistol"], ["weapon_machine_pistol", 9000, "machine_pistol"],
		["weapon_ar15", 35000, "ar15"]]
	for r: Array in hood:
		perks.append({"id": StringName(r[0]), "name": String(r[0]), "price": r[1], "item": StringName(r[2]),
			"column": &"hood", "path": &"hood"})
	perks.append({"id": &"weapon_pistol", "name": "Pistol", "price": 2000, "item": &"pistol", "column": &"military",
		"path": &"military"})
	perks.append({"id": &"weapon_dks501", "name": "DKS", "price": 45000, "item": &"dks501", "column": &"military",
		"path": &"military", "requires": &"weapon_ar15"})
	perks.append({"id": &"gun_paths_reset", "name": "Reset gun paths", "price": 3000, "action": "reset_paths",
		"column": &"gun_paths", "glyph": "reset"})
	Engine.set_meta(&"hood_mod_unlocks", {"version": 2, "serial": 1, "perks": perks, "columns": [
		{"id": &"hood", "name": "HOOD", "kind": &"unlock", "replace": &"weapons"},
		{"id": &"military", "name": "MILITARY", "kind": &"unlock", "after": &"hood"},
		{"id": &"gun_paths", "name": "GUN PATHS", "kind": &"unlock", "after": &"military"},
	]})


func _col_ids(cols: Array) -> Array:
	var out: Array = []
	for c: Dictionary in cols:
		out.append(String(c["id"]))
	return out


func _run() -> void:
	# ---- the catalog before the hook: exactly the game's ----
	ok(PerkCatalog.columns() == PerkCatalog.COLUMNS, "no hook: columns() is the game's list")
	ok(PerkCatalog.previous_perk(&"weapon_shotgun") == &"weapon_pistol", "no hook: game order")
	ok(not PerkCatalog.has_perk(&"weapon_ar15"), "no hook: no mod perks")

	_registry()
	ItemDB.items = {&"pistol": {"ammo": &"pistol_ammo"}}
	var ui := get_node("/root/UIManager")
	var inv_win := Control.new()
	add_child(inv_win)
	var shop_win := Control.new()
	add_child(shop_win)
	ui.windows = {&"inventory": inv_win, &"shop": shop_win}
	var skin: Control = (load("res://mods/reshape_inventory/inv_skin.gd") as Script).new()
	inv_win.add_child(skin)
	var shop: Control = (load("res://mods/reshape_inventory/rs_shop.gd") as Script).new()
	shop_win.add_child(shop)
	var ga: Node = (load("res://stubs/ga.gd") as Script).new()
	add_child(ga)
	Engine.set_meta(&"gun_attachments_mod", ga)
	var fx := load("res://mods/reshape_inventory/inv_fx.gd") as Script
	ok(fx.call(&"_is_ammo", &"pistol_ammo"), "fx stand-in builds its list")

	# ---- start the mod the way the loader does ----
	var link: Node = (load("res://mods/hood_mod_bridge/main.gd") as Script).new()
	link.name = "Entry_reshape_link"
	add_child(link)
	link.call(&"_mod_init", null, {})
	await get_tree().process_frame
	await get_tree().process_frame

	# ---- Skills: the merged list ----
	var cols := PerkCatalog.columns()
	ok(_col_ids(cols) == ["tools", "hood", "military", "gun_paths", "throwables", "armor", "timer", "profit"],
		"hooked columns: %s" % str(_col_ids(cols)))
	ok(is_same(PerkCatalog.columns(), cols), "the merged list is cached between calls")
	ok(PerkCatalog.has_perk(&"weapon_ar15") and PerkCatalog.price(&"weapon_ar15") == 35000, "mod perk found, with its price")
	ok(PerkCatalog.price(&"weapon_pistol") == 2000, "a taken-over game perk has the mod row's price")
	ok(PerkCatalog.perk_for_item(&"ar15") == &"weapon_ar15", "perk_for_item sees mod rows")
	ok(PerkCatalog.column(&"hood").get("name", "") == "HOOD", "column() sees mod columns")
	ok(PerkCatalog.previous_perk(&"weapon_machine_pistol") == &"weapon_homemade_pistol", "order inside a mod column")
	ok(PerkCatalog.previous_perk(&"weapon_dks501") == &"weapon_ar15", "\"requires\" is honoured")
	ok(PerkCatalog.previous_perk(&"tool_drill") == &"tool_advanced_lockpick", "game perks keep their order")
	ok(PerkCatalog.perks_of_kind(&"time").size() == 6, "perks_of_kind unchanged for the game's kinds")
	ok(not PerkCatalog.has_perk(&"weapon_shotgun"), "the replaced WEAPONS column is gone, as in the planner")
	# Reshape's Skills page state, no path chosen yet: guns are buyable
	ok(skin.call(&"_perk_state_of", &"weapon_pistol") == 1, "no path chosen: Pistol available")
	ok(skin.call(&"_perk_state_of", &"weapon_homemade_pistol") == 1, "no path chosen: Homemade available")

	# ---- gun path locks ----
	Heists._perks["weapon_homemade_pistol"] = true
	ok(Heists.hmu_path_locked(&"weapon_pistol"), "(GA) the MILITARY path is locked after a HOOD gun")
	ok(PerkCatalog.previous_perk(&"weapon_pistol") == &"gun_paths_reset", "a locked gun needs Reset gun paths first")
	ok(skin.call(&"_perk_state_of", &"weapon_pistol") == 2, "Skills page shows the locked gun as LOCKED")
	ok(skin.call(&"_perk_state_of", &"weapon_machine_pistol") == 1, "the chosen path stays available")
	ok(skin.call(&"_perk_state_of", &"weapon_homemade_pistol") == 0, "the owned gun is owned")
	ok(PerkCatalog.previous_perk(&"weapon_machine_pistol") == &"weapon_homemade_pistol", "chosen path keeps its order")
	ok(skin.call(&"_perk_state_of", &"gun_paths_reset") == 1, "Reset gun paths is buyable")
	Heists._perks.erase("weapon_homemade_pistol")
	ok(skin.call(&"_perk_state_of", &"weapon_pistol") == 1, "after a reset the other path is open again")

	# ---- Ammo: Reshape's once-built list ----
	ok(fx.call(&"_is_ammo", &"pistol_ammo"), "Reshape builds its list (before our rounds exist)")
	ItemDB.items[&"ar15"] = {"ammo": &"ammo_556"}
	ok(not fx.call(&"_is_ammo", &"ammo_556"), "before: the stale list misses the new rounds")
	shop.set(&"_ids", [&"x"] as Array[StringName])
	link.call(&"_tick")
	ok(fx.get(&"_ammo_ready") == false, "the static list was reset (Script.set on a static var works)")
	ok(fx.call(&"_is_ammo", &"ammo_556"), "after: the new rounds are ammo")
	ok((shop.get(&"_ids") as Array).is_empty(), "the shop page is told to rebuild")

	# ---- Shop: attachment sections ----
	shop.call(&"rebuild", [["Guns", ["glock19"]],
		["Parts", ["att_silencer", "metal_scrap", "att_red_dot", "att_mag_drum", "att_vertical_grip", "att_grip_tape"]],
		["Magazines", ["rs_mag_g19"]], ["Ammo", ["ammo_556"]]])
	await get_tree().process_frame
	var want := [["Guns", ["glock19"]], ["Parts", ["metal_scrap"]], ["Optics", ["att_red_dot"]],
		["Muzzles", ["att_silencer"]], ["Grips", ["att_vertical_grip"]], ["Grip Tape", ["att_grip_tape"]],
		["Magazines", ["rs_mag_g19", "att_mag_drum"]], ["Ammo", ["ammo_556"]]]
	ok(shop.call(&"layout") == want, "shop split: %s" % str(shop.call(&"layout")))
	await get_tree().process_frame
	ok(shop.call(&"layout") == want, "the split is stable (no repeat moves)")
	# a page with only attachments: the empty Parts section goes
	shop.call(&"rebuild", [["Parts", ["att_folding_stock", "att_green_laser"]]])
	await get_tree().process_frame
	await get_tree().process_frame
	ok(shop.call(&"layout") == [["Lasers", ["att_green_laser"]], ["Stocks", ["att_folding_stock"]]],
		"attachments only: %s" % str(shop.call(&"layout")))
	# a page with no attachments is left alone
	shop.call(&"rebuild", [["Food", ["burger"]], ["Parts", ["metal_scrap"]]])
	await get_tree().process_frame
	ok(shop.call(&"layout") == [["Food", ["burger"]], ["Parts", ["metal_scrap"]]], "no attachments: untouched")

	# ---- Quests ----
	QuestCatalog.QUESTS.append({"id": &"lc_intro", "title": "Los Cuervos", "story": true, "respect": 10})
	link.call(&"_tick")
	ok((skin.get(&"_quest_catalog") as Dictionary).has(&"lc_intro"), "a late quest is added to Reshape's list")
	ok(int(skin.get(&"refreshed")) == 1, "Reshape's quest page is told to refresh")
	link.call(&"_tick")
	ok(int(skin.get(&"refreshed")) == 1, "no refresh when nothing changed")

	# ---- the reset arrow instead of "?" ----
	var reset_card: PanelContainer = skin.call(&"perk_card", &"gun_paths_reset", false)
	var gun_card: PanelContainer = skin.call(&"perk_card", &"weapon_ar15", true)
	skin.call(&"select", &"gun_paths_reset")
	await get_tree().process_frame
	var box := reset_card.get_child(0).get_child(0)
	var pic := box.get_child(box.get_child_count() - 1) as TextureRect
	ok(pic != null and pic.texture != null and pic.texture.get_width() == 64, "reset card shows the arrow")
	ok(box.get_children().filter(func(n: Node) -> bool: return n is Label and not n.is_queued_for_deletion()).is_empty(),
		"the \"?\" label is gone")
	var img := pic.texture.get_image() if pic != null else null
	var lit := 0
	if img != null:
		for y in 64:
			for x in 64:
				if img.get_pixel(x, y).a > 0.5:
					lit += 1
	ok(lit > 250 and lit < 1500, "the arrow is drawn (%d px)" % lit)
	ok(img != null and img.get_pixel(32, 32).a == 0.0, "the arrow's middle is empty")
	var lit_px := Color()
	if img != null:
		for y in 64:
			for x in 64:
				if img.get_pixel(x, y).a > 0.99:
					lit_px = img.get_pixel(x, y)
	ok(lit_px.is_equal_approx(Color("d1584f")), "in the colour the \"?\" had")
	ok(gun_card.get_child(0).get_child(0).get_child(0) is TextureRect, "a card with an item is untouched")
	ok((skin.get(&"_pk_pic") as TextureRect).visible and (skin.get(&"_pk_pic") as TextureRect).texture != null and (skin.get(&"_pk_big") as Label).text == "", "detail panel shows the arrow")
	skin.call(&"select", &"weapon_ar15")
	await get_tree().process_frame
	ok((skin.get(&"_pk_big") as Label).text == "?", "another perk's detail is left to Reshape")
	# Reshape rebuilds its cards: the new card is fixed too
	reset_card.queue_free()
	var again: PanelContainer = skin.call(&"perk_card", &"gun_paths_reset", false)
	await get_tree().process_frame
	ok(again.get_child(0).get_child(0).get_child(0) is TextureRect, "a rebuilt reset card gets the arrow again")

	# ---- stopping the mod clears the hooks ----
	link.queue_free()
	await get_tree().process_frame
	ok(PerkCatalog.columns() == PerkCatalog.COLUMNS, "mod stopped: the game's own list again")
	Heists._perks["weapon_homemade_pistol"] = true
	ok(PerkCatalog.previous_perk(&"weapon_shotgun") == &"weapon_pistol", "mod stopped: game order again")
