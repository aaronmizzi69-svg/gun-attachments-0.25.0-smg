extends Node
func _ready() -> void:
	await get_tree().process_frame
	var it := ItemData.new()
	it.id = &"rifle"
	it.weapon_kind = ItemData.WeaponKind.GUN
	ItemDB.items[&"rifle"] = it
	var ga: Node = (load("res://mods/gun_attachments/main.gd") as Script).new()
	add_child(ga)
	var off := not bool(ga.call(&"_items_ok"))
	ga.call(&"_store_row", "peer:1", "rifle", {"grip": "hand_stop"})
	ga.call(&"_set_wear", "peer:1", "rifle", "grip", 5)
	var kept := ((ga._guns as Dictionary).get("peer:1", {}) as Dictionary).has("rifle") and (ga._fit_dirty as Dictionary).is_empty()
	print("RESULT fallback: patch off %s, per-type table kept and nothing written to items %s" % [off, kept])
	get_tree().quit()
