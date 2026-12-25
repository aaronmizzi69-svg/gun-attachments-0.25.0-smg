extends SceneTree
func _initialize() -> void:
	for f: String in ["main.gd", "combat_ext.gd", "attach_window.gd", "guns/recoil.gd", "reshape_parts.gd", "guns/mod_gun.gd",
			"guns/homemade_pistol/main.gd", "guns/deagle/main.gd", "guns/smg/main.gd", "unlocks_heists.gd", "unlocks_tree.gd", "unlocks_dealer.gd", "shop_ext.gd", "crafting_tab.gd"]:
		var s := ResourceLoader.load("res://mods/gun_attachments/" + f, "", ResourceLoader.CACHE_MODE_IGNORE) as Script
		print("CHECK ", f, " -> ", "ok" if s != null and s.can_instantiate() else "FAILED")
	quit()
