extends Node
## Gun Attachments 0.22 _story_homemade (copied from main.gd) on the game's real First Job quest.
var pass_n := 0
var fail_n := 0
func ok(c: bool, w: String) -> void:
	if c: pass_n += 1
	else:
		fail_n += 1
		print("FAIL: ", w)
func _ready() -> void:
	await get_tree().process_frame
	var fn: Node = (load("res://test/story_fn.gd") as Script).new()
	add_child(fn)
	var before: Array = []
	for q: Dictionary in QuestCatalog.QUESTS:
		if q.id == &"story_heist":
			for o: Dictionary in q.objectives:
				before.append(String(o.id))
	ok(before.has("heist_market") and before.has("heist_guns"), "the game's quest has both rows: %s" % str(before))
	fn.call("_story_homemade")
	ok(fn.get("errs").is_empty(), "no errors")
	var rows := {}
	var order: Array = []
	var q0: Dictionary
	for q: Dictionary in QuestCatalog.QUESTS:
		if q.id == &"story_heist":
			q0 = q
			for o: Dictionary in q.objectives:
				rows[String(o.id)] = o
				order.append(String(o.id))
	ok(not rows.has("heist_market"), "'Go to the black market' is gone")
	var g: Dictionary = rows.get("heist_guns", {})
	ok(g.get("text") == "Craft a Home-made Pistol", "the gun row asks for a crafted Home-made Pistol")
	ok(g.get("show_if") == [&"heist_van"], "it opens after the van")
	ok(not g.has("event") and not g.has("waypoint") and not g.has("key"), "no dealer event, pin or key")
	var kinds: Array = []
	for c: Dictionary in g.when.any:
		kinds.append(String(c.kind))
	ok(kinds == ["has_item", "crew_gun", "heist_done"] and g.when.any[0].item == &"homemade_pistol", "done: has a Home-made Pistol (or any gun, or the job done)")
	ok(order.find("heist_guns") == order.find("heist_van") + 1, "it comes right after the van: %s" % str(order))
	ok(rows.heist_gas_drive.show_if == [&"heist_guns"] and q0.rewind.fallback.from == &"heist_guns", "the rows after it and the wipe rewind still point at it")
	ok(String(q0.rewind.fallback.line).contains("Craft another"), "the wipe line says to craft another")
	fn.call("_story_homemade")
	var n := 0
	for o: Dictionary in q0.objectives:
		n += 1
	ok(n == order.size(), "running it twice changes nothing")
	print("RESULT %d passed, %d failed" % [pass_n, fail_n])
	get_tree().quit(1 if fail_n else 0)
