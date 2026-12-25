extends "res://scripts/npc/npc.gd"
## Shared mod unlocks (v1): a vendor NPC that also sells the items mods list for it in Engine meta
## "hood_mod_unlocks" ("stock": [{"vendor", "item", "after"}]). The game's stock lists are
## constants, so one mod gives the vendor this script, keeping all its values. Prices, tabs, the
## LOCKED tag (Heists.item_locked, see unlocks_heists.gd) and the server's checkout check all use
## the game's own code. Any mod with the same copy of this file can install it.

const HMU_META := &"hood_mod_unlocks"


func hood_mod_unlocks() -> int:
	return 1


func shop_stock() -> Array[StringName]:
	var out: Array[StringName] = super.shop_stock()
	if not Engine.has_meta(HMU_META):
		return out
	var reg: Variant = Engine.get_meta(HMU_META)
	if not (reg is Dictionary):
		return out
	var placed := {}                    # anchor -> how many were put after it, to keep their order
	for entry: Variant in (reg as Dictionary).get("stock", []):
		if not (entry is Dictionary):
			continue
		var row := entry as Dictionary
		if String(row.get("vendor", "")) != String(archetype):
			continue
		var id := StringName(row.get("item", &""))
		if id == &"" or out.has(id) or ItemDB.get_item(id) == null:
			continue
		var after := StringName(row.get("after", &""))
		var at := out.find(after) if after != &"" else -1
		if at < 0:
			out.append(id)
			continue
		var n := int(placed.get(after, 0))
		out.insert(mini(at + 1 + n, out.size()), id)
		placed[after] = n + 1
	return out
