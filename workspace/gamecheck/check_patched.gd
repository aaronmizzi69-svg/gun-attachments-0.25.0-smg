extends SceneTree
func _initialize() -> void:
	for p in ["res://scripts/gameplay/inventory.gd", "res://scripts/npc/npc.gd"]:
		var s := ResourceLoader.load(p, "", ResourceLoader.CACHE_MODE_IGNORE) as Script
		print("CHECK ", p, " -> ", "ok" if s != null and s.can_instantiate() else "FAILED")
	print("KEYS ", Inventory.INSTANCE_KEYS)
	quit()
