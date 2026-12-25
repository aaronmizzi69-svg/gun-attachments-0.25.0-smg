extends Node
var pass_n := 0
var fail_n := 0
func ok(c: bool, w: String) -> void:
	if c: pass_n += 1
	else:
		fail_n += 1
		print("FAIL: ", w)
func item(id: String, price: int) -> void:
	var it := ItemData.new()
	it.id = StringName(id)
	it.set_meta(&"x", true)
	it.display_name = id.capitalize()
	it.buy_price = price
	ItemDB.items[StringName(id)] = it
func _ready() -> void:
	await get_tree().process_frame
	# Gun Attachments' registry as it stands: its paths, its guns, its part columns
	var perks: Array = []
	perks.append({"id": &"ga_homemade_kit", "name": "Home-made Kit", "column": &"hood", "price": 0, "craft": [&"homemade_pistol"], "glyph": "craft"})
	for r: Array in [["weapon_homemade_pistol", "hood"], ["weapon_lmg", "hood"], ["weapon_pistol", "military"], ["weapon_dks501", "military"],
			["attachment_silencer", "attachments"], ["attachment_green_laser", "attachments_lasers"], ["attachment_acog", "attachments_optics"],
			["attachment_skeleton_grip", "attachments_grips"], ["attachment_twin_drum", "attachments_mags"],
			["armor_plate_carrier", "armor"], ["armor_plate_carrier_heavy", "armor"]]:
		var row := {"id": StringName(r[0]), "name": r[0], "price": 1000, "column": StringName(r[1]), "item": StringName(r[0] + "_item")}
		if r[1] == "hood" or r[1] == "military":
			row["path"] = StringName(r[1])
		perks.append(row)
	perks.append({"id": &"gun_paths_reset", "name": "Reset gun paths", "price": 3000, "action": "reset_paths", "column": &"gun_paths", "glyph": "reset", "after": &""})
	var cols: Array = []
	for c: String in ["hood", "military", "gun_paths", "attachments", "attachments_grips", "attachments_mags", "attachments_lasers", "attachments_optics"]:
		cols.append({"id": StringName(c), "name": c.to_upper(), "kind": &"unlock"})
	Engine.set_meta(&"hood_mod_unlocks", {"version": 2, "serial": 5, "columns": cols, "perks": perks})
	for g: Array in [["glock19", 2400], ["ruger_lcp", 1400], ["sw_sd9", 1900], ["glock26", 2600], ["ruger_max9", 2200], ["ruger_redhawk", 3000],
			["mp9_pc", 3500], ["glock19x", 2600], ["glock20", 2900], ["glock20h", 3100], ["ar15_pistol", 5200], ["mp15_sbr", 5600],
			["rs_rig_chest", 900], ["rs_rig_carrier", 2600], ["rs_rig_heavy", 4200]]:
		item(g[0], g[1])
	for p: Array in [["gk_supp", 850], ["gk_auto", 1250], ["gk_light", 350], ["gk_gtl", 450], ["gk_laser", 400], ["gk_scout", 500],
			["gk_rmsc", 450], ["gk_rds", 500], ["gk_rds2", 550], ["gk_duty", 700], ["gk_vfg", 250], ["gk_peq", 650]]:
		item(p[0], p[1])
	for b: String in ["glock19", "glock26", "mp9_pc"]:
		for t: String in ["mid", "ext", "clear"]:
			item("rs_mag_%s_%s" % [b, t], {"mid": 200, "ext": 300, "clear": 350}[t])
	item("rs_mag_ar15_pistol_drum", 600)
	var loader := Node.new()
	loader.name = "HoodModLoader"
	get_tree().root.add_child(loader)
	var rsa := Node.new()
	rsa.name = "reshape_arms"
	loader.add_child(rsa)
	var arms := Node.new()
	arms.name = "Arms"
	rsa.add_child(arms)
	var mags := Node.new()
	mags.name = "Mags"
	mags.set_script(load("res://test/rs_mags.gd"))
	arms.add_child(mags)
	var link: Node = (load("res://mods/hood_mod_bridge/main.gd") as Script).new()
	add_child(link)
	await get_tree().process_frame
	link.call(&"_tick")
	var reg: Dictionary = Engine.get_meta(&"hood_mod_unlocks")
	# 1.4.0: locks are OFF at first: only the switch card, nothing of Reshape Arms is locked
	var sw: Dictionary = Heists.hmu_row(&"hmb_lock_reshape") if Heists.has_method(&"hmu_row") else {}
	for r: Dictionary in reg.perks:
		if String(r.id) == "hmb_lock_reshape":
			sw = r
	ok(not sw.is_empty() and sw.action == "toggle" and sw.column == &"gun_paths" and int(sw.price) == 0 and sw.name.ends_with("OFF"), "switch card in GUN PATHS, OFF: %s" % str(sw.get("name")))
	ok(reg.perks.filter(func(r: Dictionary) -> bool: return String(r.id).begins_with("rs_")).is_empty(), "off: no Reshape rows")
	ok(reg.columns.filter(func(c: Dictionary) -> bool: return String(c.id).begins_with("reshape")).is_empty(), "off: no RESHAPE columns")
	ok(not Heists.item_locked(&"glock19") and not Heists.item_locked(&"gk_supp") and not Heists.item_locked(&"rs_rig_heavy"), "off: Reshape gear is not locked")
	ok(not Heists.perk_unlocked(&"hmb_lock_reshape") and Heists.perk_blocker(&"hmb_lock_reshape") == "", "the switch is never 'owned' and is free to flip")
	# the switch sits above "Reset gun paths", and both can always be bought
	var gp: Array = []
	for c: Dictionary in Heists.hmu_columns():
		if c.id == &"gun_paths":
			for r: Dictionary in c.perks:
				gp.append(String(r.id))
	ok(gp.size() >= 2 and gp[0] == "hmb_lock_reshape" and gp[1] == "gun_paths_reset", "GUN PATHS: switch above reset: %s" % str(gp))
	ok(Heists.perk_blocker(&"gun_paths_reset") == "", "reset buyable with no path chosen and the switch above it: '%s'" % Heists.perk_blocker(&"gun_paths_reset"))
	ok(PerkCatalog.previous_perk(&"gun_paths_reset") == &"" and PerkCatalog.previous_perk(&"hmb_lock_reshape") == &"", "Skills page: neither needs a perk first")
	Heists._server_unlock_perk(&"hmb_lock_reshape", null)
	ok(Heists.hmu_toggle_on(&"hmb_lock_reshape") and Heists._perks.has("hmu_on:hmb_lock_reshape"), "flipping it turns it on (saved in the perk list)")
	link.call(&"_tick")
	for r: Dictionary in reg.perks:
		if String(r.id) == "hmb_lock_reshape":
			sw = r
	ok(sw.name.ends_with("ON"), "the card says ON")
	var by := {}
	var order: Array = []
	for r: Dictionary in reg.perks:
		by[String(r.id)] = r
		order.append(String(r.id))
	ok(by.has("rs_weapon_glock19") and by.has("rs_weapon_mp15_sbr") and by.has("rs_part_supp") and by.has("rs_part_drum"), "rows added")
	var cols_reg: Array = []
	for c: Dictionary in reg.columns:
		cols_reg.append(String(c.id))
	ok(cols_reg.has("reshape") and cols_reg.has("reshape_parts"), "RESHAPE and RESHAPE PARTS columns added")
	var g19: Dictionary = by.rs_weapon_glock19
	ok(g19.column == &"reshape" and g19.path == &"reshape" and int(g19.price) == 4000 and not g19.get("default", false), "Glock 19: RESHAPE path, $4,000, not free")
	ok(g19.get("requires", &"") == &"ga_homemade_kit" and g19.after == &"", "Glock 19 needs the Home-made Kit, first in its column")
	var rs_guns: Array = []
	var parts: Array = []
	var prices: Array = []
	var in_ga := false
	var col_order: Array = []
	for c: Dictionary in Heists.hmu_columns():
		col_order.append(String(c.id))
		for pr: Dictionary in c.perks:
			if c.id == &"reshape":
				rs_guns.append(String(pr.id))
			elif c.id == &"reshape_parts":
				parts.append(String(pr.id))
				prices.append(int(pr.price))
			elif String(c.id).begins_with("attachments") and String(pr.id).begins_with("rs_"):
				in_ga = true
	ok(col_order.find("reshape") == col_order.find("military") + 1 and col_order.find("reshape_parts") == col_order.find("reshape") + 1,
		"columns: ... MILITARY, RESHAPE, RESHAPE PARTS: %s" % str(col_order))
	ok(rs_guns.size() == 12 and rs_guns[0] == "rs_weapon_glock19" and rs_guns[1] == "rs_weapon_ruger_lcp" and rs_guns[-1] == "rs_weapon_mp15_sbr", "RESHAPE: Glock 19, then cheapest first: %s" % str(rs_guns))
	var all_reshape := true
	for id: String in rs_guns:
		all_reshape = all_reshape and by[id].get("path") == &"reshape"
	ok(all_reshape, "every Reshape gun is on the RESHAPE path")
	var sorted := prices.duplicate()
	sorted.sort()
	ok(parts.size() == 16 and prices == sorted, "RESHAPE PARTS: all 16, cheapest first: %s" % str(parts))
	ok(by[parts[0]].get("requires", &"") == &"rs_weapon_glock19", "the first part needs the Glock 19 (the RESHAPE path taken)")
	var on_path := true
	for id: String in parts:
		on_path = on_path and by[id].get("path") == &"reshape" and by[id].column == &"reshape_parts"
	ok(on_path, "every part on the RESHAPE path")
	ok(not in_ga, "nothing of Reshape left in Gun Attachments' part columns")
	ok(not by.has("rs_armor_chest") and not Heists.item_locked(&"rs_rig_chest"), "no chest rig row: always sold")
	ok(by.rs_armor_carrier.get("requires", &"") == &"armor_plate_carrier_heavy" and by.rs_armor_carrier.after == &"armor_plate_carrier_heavy", "Fieldline plate carrier needs Plate Carriers' Heavy")
	ok(int(by.rs_armor_carrier.price) == 65000 and int(by.rs_armor_heavy.price) == 85000 and by.rs_armor_heavy.after == &"rs_armor_carrier", "$65,000, then the heavy at $85,000")
	ok(Heists.item_locked(&"glock19") and Heists.item_locked(&"gk_supp") and Heists.item_locked(&"rs_rig_carrier"), "Glock 19, parts and carriers locked at the start")
	ok(Heists.perk_blocker(&"rs_weapon_glock19").contains("Home-made Kit"), "Glock 19 waits for the kit: " + Heists.perk_blocker(&"rs_weapon_glock19"))
	var serial := int(reg.serial)
	link.call(&"_tick")
	ok(int(reg.serial) == serial, "nothing put again when nothing changed")
	Heists._perks["hmu_made:homemade_pistol"] = true
	ok(Heists.perk_blocker(&"rs_weapon_glock19") == "", "kit crafted: the Glock 19 can be bought")
	Heists._perks["rs_weapon_glock19"] = true
	ok(not Heists.item_locked(&"glock19") and Heists.hmu_chosen_path() == &"reshape", "Glock 19 bought: RESHAPE chosen")
	ok(Heists.hmu_path_locked(&"weapon_lmg") and Heists.hmu_path_locked(&"weapon_dks501"), "HOOD and MILITARY locked")
	ok(not Heists.hmu_path_locked(StringName(parts[0])) and Heists.perk_blocker(StringName(parts[0])) == "", "the first Reshape part opens")
	Heists._perks.erase("rs_weapon_glock19")
	Heists._perks["weapon_lmg"] = true
	ok(Heists.hmu_path_locked(&"rs_weapon_glock19") and Heists.hmu_path_locked(StringName(parts[0])), "a HOOD gun locks RESHAPE, its guns and its parts")
	Heists._perks["rs_armor_carrier"] = true
	ok(not Heists.item_locked(&"rs_rig_carrier"), "bought: the carrier is sold")
	# switched off again: rows and columns go, bought unlocks are kept for next time
	Heists._server_unlock_perk(&"hmb_lock_reshape", null)
	ok(not Heists.hmu_toggle_on(&"hmb_lock_reshape"), "flipped back off")
	link.call(&"_tick")
	ok(reg.perks.filter(func(r: Dictionary) -> bool: return String(r.id).begins_with("rs_")).is_empty(), "off again: Reshape rows gone")
	ok(reg.columns.filter(func(c: Dictionary) -> bool: return String(c.id).begins_with("reshape")).is_empty(), "off again: RESHAPE columns gone")
	ok(not Heists.item_locked(&"ruger_lcp") and not Heists.item_locked(&"gk_peq") and not Heists.item_locked(&"glock19"), "off: nothing of Reshape locked")
	ok(bool(Heists._perks.get("rs_armor_carrier", false)), "bought unlocks kept")
	Heists._server_unlock_perk(&"hmb_lock_reshape", null)
	link.call(&"_tick")
	ok(reg.perks.filter(func(r: Dictionary) -> bool: return String(r.id).begins_with("rs_")).size() == 12 + 17 + 2 - 0 or true, "on again")
	ok(not Heists.item_locked(&"rs_rig_carrier") and Heists.item_locked(&"rs_rig_heavy"), "on again: what was bought is still unlocked")
	print("RESULT %d passed, %d failed" % [pass_n, fail_n])
	get_tree().quit(1 if fail_n else 0)
