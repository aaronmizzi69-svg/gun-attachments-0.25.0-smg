extends Node
## The shared add-on v3 (unlocks_heists.gd): a "craft" goal row.
var pass_n := 0
var fail_n := 0
func ok(c: bool, w: String) -> void:
	if c: pass_n += 1
	else:
		fail_n += 1
		print("FAIL: ", w)
func item(id: String, nm: String) -> void:
	var it := ItemData.new()
	it.id = StringName(id)
	it.display_name = nm
	ItemDB.items[StringName(id)] = it
func _ready() -> void:
	await get_tree().process_frame
	item("homemade_pistol", "Home-made Pistol")
	item("att_homemade_mag", "Home-made Mag")
	item("att_bottle_suppressor", "Bottle Suppressor")
	var kit_items: Array[StringName] = [&"homemade_pistol", &"att_homemade_mag", &"att_bottle_suppressor"]
	var perks: Array = [
		{"id": &"weapon_homemade_pistol", "name": "Home-made Pistol", "column": &"hood", "item": &"homemade_pistol", "price": 0, "default": true},
		{"id": &"ga_homemade_kit", "name": "Home-made Kit", "column": &"hood", "after": &"weapon_homemade_pistol", "craft": kit_items, "price": 0, "glyph": "craft"},
		{"id": &"weapon_pistol", "name": "Pistol", "column": &"hood", "after": &"ga_homemade_kit", "path": &"hood", "price": 2000, "item": &"pistol"},
		{"id": &"weapon_deagle", "name": "Desert Eagle", "column": &"military", "after": &"", "path": &"military", "price": 8000, "item": &"deagle", "requires": &"ga_homemade_kit"},
		{"id": &"attachment_homemade_mag", "name": "Home-made Mag", "column": &"attachments_mags", "item": &"att_homemade_mag", "price": 1500, "default": true},
	]
	var cols: Array = [{"id": &"hood", "name": "HOOD", "kind": &"unlock", "replace": &"weapons"}, {"id": &"military", "name": "MILITARY", "kind": &"unlock", "after": &"hood"},
		{"id": &"attachments_mags", "name": "MAGAZINES", "kind": &"unlock", "after": &"military"}]
	Engine.set_meta(&"hood_mod_unlocks", {"version": 2, "serial": 1, "columns": cols, "perks": perks})
	ok(Heists.hood_mod_unlocks() >= 3, "add-on v3 or later")
	ok(Heists.hmu_is_craft(&"ga_homemade_kit") and not Heists.hmu_is_craft(&"weapon_pistol"), "the kit is a craft goal")
	ok(Heists.perk_unlocked(&"weapon_homemade_pistol") and not Heists.item_locked(&"homemade_pistol"), "Home-made Pistol: unlocked from the start")
	ok(not Heists.item_locked(&"att_homemade_mag"), "home-made parts: unlocked from the start")
	ok(not Heists.perk_unlocked(&"ga_homemade_kit") and Heists.hmu_craft_missing(&"ga_homemade_kit").size() == 3, "kit not reached: 3 to craft")
	var why := Heists.perk_blocker(&"ga_homemade_kit")
	ok(why.contains("Home-made Pistol") and why.contains("Bottle Suppressor") and why.contains("Crafting tab"), "kit blocker names what's left: " + why)
	ok(Heists.perk_blocker(&"weapon_pistol").contains("Home-made Kit"), "Pistol (HOOD) waits for the kit: " + Heists.perk_blocker(&"weapon_pistol"))
	ok(Heists.perk_blocker(&"weapon_deagle").contains("Home-made Kit"), "Desert Eagle (MILITARY) waits for the kit: " + Heists.perk_blocker(&"weapon_deagle"))
	var bank := GameState.bank
	Heists._server_unlock_perk(&"ga_homemade_kit", null)
	ok(GameState.bank == bank and not Heists._perks.has("ga_homemade_kit"), "the kit can't be bought")
	ok(Heists.hmu_mark_made(&"homemade_pistol"), "crafting the pistol marks it")
	ok(not Heists.hmu_mark_made(&"homemade_pistol"), "marking it again does nothing")
	ok(Heists.hmu_craft_missing(&"ga_homemade_kit").size() == 2 and not Heists.perk_unlocked(&"ga_homemade_kit"), "2 left")
	Heists.hmu_mark_made(&"att_homemade_mag")
	var toasts_before := Heists.toasts.size()
	Heists.hmu_mark_made(&"att_bottle_suppressor")
	ok(Heists.perk_unlocked(&"ga_homemade_kit"), "all crafted: kit reached")
	ok(Heists.toasts.size() == toasts_before + 1 and Heists.toasts[-1].contains("Home-made Kit done"), "one toast when it completes: " + Heists.toasts[-1])
	ok(Heists._perks.has("hmu_made:homemade_pistol") and Heists.pushes >= 3, "marks kept in the saved perks and sent to clients")
	ok(Heists.perk_blocker(&"weapon_pistol") == "" and Heists.perk_blocker(&"weapon_deagle") == "", "both first guns can be bought now")
	ok(Heists.hmu_chosen_path() == &"", "the kit picks no gun path")
	Heists._server_unlock_perk(&"weapon_deagle", null)
	ok(Heists._perks.has("weapon_deagle") and Heists.hmu_path_locked(&"weapon_pistol"), "Desert Eagle bought: MILITARY chosen, HOOD's Pistol locked")
	ok(Heists.perk_unlocked(&"ga_homemade_kit"), "the kit stays reached")
	print("RESULT %d passed, %d failed" % [pass_n, fail_n])
	get_tree().quit(1 if fail_n else 0)
