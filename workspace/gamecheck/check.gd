extends SceneTree
func _initialize() -> void:
	var root: String = OS.get_cmdline_user_args()[0]
	for f: String in ["main.gd", "combat_ext.gd", "attach_window.gd", "guns/recoil.gd", "reshape_parts.gd", "guns/mod_gun.gd", "guns/homemade_pistol/main.gd", "guns/smg/main.gd"]:
		var p := root + f
		if not FileAccess.file_exists(p):
			continue
		var s := ResourceLoader.load(p, "", ResourceLoader.CACHE_MODE_IGNORE) as Script
		print("CHECK ", f, " -> ", "ok" if s != null and s.can_instantiate() else "FAILED")
	quit()
