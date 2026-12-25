extends Node
## Gun Attachments 0.24: attachments on each gun item (needs inventory.gd patched with "ga_fit").
var pass_n := 0
var fail_n := 0
func ok(c: bool, w: String) -> void:
	if c: pass_n += 1
	else:
		fail_n += 1
		print("FAIL: ", w)

class FakePlayer extends Node:
	var inventory: Inventory
	var peer_id := 1
	var is_local := false
	func drawn_weapon() -> ItemData:
		return ItemDB.get_item(inventory.selected_item_id())

class FakeNpc extends Node:
	func can_sell_item(_item: ItemData) -> bool:
		return true

func _item(id: String, gun: bool) -> void:
	var it := ItemData.new()
	it.id = StringName(id)
	it.display_name = id.capitalize()
	if gun:
		it.weapon_kind = ItemData.WeaponKind.GUN
	it.max_stack = 1 if gun else 10
	ItemDB.items[StringName(id)] = it

func _ready() -> void:
	await get_tree().process_frame
	for g in ["rifle", "pistol", "lmg"]:
		_item(g, true)
	var ga: Node = (load("res://mods/gun_attachments/main.gd") as Script).new()
	for att: String in ga.ATTACHMENTS:
		_item("att_" + att, false)
	ok(Inventory.INSTANCE_KEYS.has("ga_fit") and ga.call(&"_items_ok"), "patched: per-gun storage on")
	add_child(ga)
	var p := FakePlayer.new()
	p.inventory = Inventory.new()
	p.inventory.slot_count = 12
	p.add_child(p.inventory)
	p.add_to_group(&"player")
	add_child(p)
	await get_tree().process_frame
	var inv := p.inventory
	inv.set_slot(0, &"rifle", 1)
	inv.set_slot(1, &"rifle", 1)
	inv.set_slot(2, &"pistol", 1)
	var acct: String = ga.call(&"_account_of", p)
	var supp := ""
	var optic := ""
	var ss := ""
	var os := ""
	for att: String in ga.ATTACHMENTS:
		var d: Dictionary = ga.ATTACHMENTS[att]
		var sl := String(d.get("slot", ""))
		if supp == "" and int(d.get("wear_shots", 0)) > 0 and ga.call(&"can_fit", &"rifle", sl, att):
			supp = att
			ss = sl
	for att: String in ga.ATTACHMENTS:
		var d: Dictionary = ga.ATTACHMENTS[att]
		var sl := String(d.get("slot", ""))
		if optic == "" and sl != ss and int(d.get("wear_shots", 0)) == 0 and ga.call(&"can_fit", &"rifle", sl, att) and ga.call(&"can_fit", &"pistol", sl, att):
			optic = att
			os = sl
	print("TEST parts ", supp, " in ", ss, ", ", optic, " in ", os)
	ok(supp != "" and optic != "", "test parts: %s, %s" % [supp, optic])
	# rifle #1 selected, fit an optic and a suppressor (as fitting does: wear, then the row)
	inv.selected_index = 0
	ga.call(&"_sync_held", p)
	ga.call(&"_set_wear", acct, "rifle", ss, int(ga.ATTACHMENTS[supp].wear_shots))
	ga.call(&"_store_row", acct, "rifle", {os: optic, ss: supp})
	var fit0: Dictionary = inv.get_slot(0).get("ga_fit", {})
	ok((fit0.get("f", {}) as Dictionary) == {os: optic, ss: supp}, "fitting writes the parts onto rifle #1: %s" % str(fit0))
	ok(not inv.get_slot(1).has("ga_fit"), "rifle #2 untouched")
	# shots wear the suppressor: written within a second
	ga.call(&"_set_wear", acct, "rifle", ss, 7)
	ok(int(((inv.get_slot(0).get("ga_fit", {}) as Dictionary).get("w", {}) as Dictionary).get(ss, -1)) != 7, "wear not written every shot")
	ga.call(&"_flush_wear")
	ok(int(((inv.get_slot(0).get("ga_fit", {}) as Dictionary).get("w", {}) as Dictionary).get(ss, -1)) == 7, "wear written on the flush")
	# switch to rifle #2: bare
	inv.selected_index = 1
	ga.call(&"_sync_held", p)
	ok(((ga._guns as Dictionary).get(acct, {}) as Dictionary).is_empty(), "rifle #2 is bare: %s" % str(ga._guns))
	# back to rifle #1: its parts and wear come back
	inv.selected_index = 0
	ga.call(&"_sync_held", p)
	ok(((ga._guns[acct] as Dictionary).get("rifle", {}) as Dictionary) == {os: optic, ss: supp}, "rifle #1's parts back")
	ok(int(((ga._wear.get(acct, {}) as Dictionary).get("rifle", {}) as Dictionary).get(ss, -1)) == 7, "rifle #1's wear back")
	# saved and loaded with the game (the game's own save rows)
	var saved := inv.to_save_array()
	var inv2 := Inventory.new()
	inv2.slot_count = 12
	add_child(inv2)
	inv2.from_save_array(saved)
	ok(inv2.get_slot(0).get("ga_fit", {}) == inv.get_slot(0).get("ga_fit", {}) and not inv2.get_slot(1).has("ga_fit"), "kept through the game's save and load")
	# moving the gun to another slot: it goes with it
	inv.swap_slots(0, 5)
	inv.selected_index = 5
	ga.call(&"_sync_held", p)
	ok(((ga._guns[acct] as Dictionary).get("rifle", {}) as Dictionary).has(os), "moved gun keeps its parts")
	# legacy (0.23 file) onto the first matching gun held, once
	ga._legacy = {acct: {"pistol": {os: optic}}}
	inv.selected_index = 2
	var optic_ok: bool = ga.call(&"can_fit", &"pistol", os, optic)
	ga.call(&"_sync_held", p)
	if optic_ok:
		ok(((inv.get_slot(2).get("ga_fit", {}) as Dictionary).get("f", {}) as Dictionary).has(os), "old pistol parts moved onto the held pistol")
	ok(not (ga._legacy[acct] as Dictionary).has("pistol"), "and taken off the old list")
	# selling rifle (slot 5): parts back to the bag, used suppressor binned
	var had_optic := inv.count_of(StringName("att_" + optic))
	var had_supp := inv.count_of(StringName("att_" + supp))
	var npc := FakeNpc.new()
	add_child(npc)
	ga.call(&"before_sell", npc, 1, 5)
	ok(inv.count_of(StringName("att_" + optic)) == had_optic + 1, "sold: the optic is back in the bag")
	ok(inv.count_of(StringName("att_" + supp)) == had_supp, "sold: the used suppressor is binned")
	ok((inv.get_slot(5).get("ga_fit", {}) as Dictionary).is_empty(), "the gun sells bare")
	# a fresh suppressor comes back
	inv.selected_index = 1
	ga.call(&"_sync_held", p)
	ga.call(&"_set_wear", acct, "rifle", ss, int(ga.ATTACHMENTS[supp].wear_shots))
	ga.call(&"_store_row", acct, "rifle", {ss: supp})
	ga.call(&"before_sell", npc, 1, 1)
	ok(inv.count_of(StringName("att_" + supp)) == had_supp + 1, "sold: an unused suppressor is given back")
	# a non-gun sells normally
	inv.set_slot(7, StringName("att_" + optic), 1)
	ga.call(&"before_sell", npc, 1, 7)
	ok(inv.get_slot(7).get("id", &"") == StringName("att_" + optic), "selling a part: untouched")
	# new game in the slot: old file fittings forgotten
	ga._legacy = {acct: {"rifle": {os: optic}}}
	ga.call(&"_on_household_wiped")
	ok((ga._legacy as Dictionary).is_empty(), "new game: no old fittings")
	# LMG reload
	ok(float(((ga.BUILTIN_PROFILES["lmg"] as Dictionary).get("traits", {}) as Dictionary).get("reload", 0.0)) == 12.0 and ga.RELOAD_MAX >= 12.0, "LMG reload 12x")
	print("RESULT %d passed, %d failed" % [pass_n, fail_n])
	get_tree().quit(1 if fail_n else 0)
