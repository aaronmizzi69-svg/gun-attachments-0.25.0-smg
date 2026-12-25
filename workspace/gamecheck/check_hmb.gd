extends SceneTree
func _initialize() -> void:
	var s := ResourceLoader.load("res://mods/hood_mod_bridge/main.gd", "", ResourceLoader.CACHE_MODE_IGNORE) as Script
	print("CHECK hood_mod_bridge/main.gd -> ", "ok" if s != null and s.can_instantiate() else "FAILED")
	quit()
