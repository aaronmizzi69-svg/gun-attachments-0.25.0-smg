extends SceneTree
func _initialize() -> void:
	for f: String in ["main.gd", "pouch_inventory.gd", "rigs_ext.gd", "inventory_screen.gd", "player_ext.gd", "buffs_ext.gd", "vest_fit.gd", "unlocks_heists.gd", "unlocks_tree.gd", "unlocks_dealer.gd"]:
		var s := ResourceLoader.load("res://mods/plate_carriers/" + f, "", ResourceLoader.CACHE_MODE_IGNORE) as Script
		print("CHECK ", f, " -> ", "ok" if s != null and s.can_instantiate() else "FAILED")
	quit()
