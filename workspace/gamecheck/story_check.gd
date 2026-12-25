extends SceneTree
func _initialize() -> void:
	var fn: Object = (load("res://story_check_fn.gd") as Script).new()
	fn.call("_story_homemade")
	for q: Dictionary in QuestCatalog.QUESTS:
		if q.id == &"story_heist":
			for o: Dictionary in q.objectives:
				print("ROW ", o.id, " | ", o.get("text", ""), " | show_if ", o.get("show_if", []), " | when ", o.get("when", {}), " | event ", o.has("event"))
			print("FALLBACK ", q.rewind.fallback.line)
	var qd := load("res://qd_patched_check.gd") as Script
	print("PATCHED DIALOGUE ", "ok" if qd != null and qd.can_instantiate() else "FAILED")
	if qd != null:
		var t: Dictionary = qd.get_script_constant_map()["TALKS"][&"tino_heist"]
		print("GRANT ", t.grant, "\nTOAST ", t.grant_toast)
	quit()
