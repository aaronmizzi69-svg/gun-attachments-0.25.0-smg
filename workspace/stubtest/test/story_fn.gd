extends Node
var errs: Array[String] = []
func _err(m: String) -> void:
	errs.append(m)
func _log(_m: String) -> void:
	pass
const STORY_QUEST := &"story_heist"
const STORY_GUN_ROW := &"heist_guns"
const STORY_MARKET_ROW := &"heist_market"


func _story_homemade() -> void:
	var quests: Variant = QuestCatalog.QUESTS
	if not (quests is Array):
		return
	for q: Variant in quests:
		if not (q is Dictionary) or StringName((q as Dictionary).get("id", &"")) != STORY_QUEST:
			continue
		var objs: Array = (q as Dictionary).get("objectives", [])
		var gun: Dictionary = {}
		for i in range(objs.size() - 1, -1, -1):
			var row := objs[i] as Dictionary
			if row == null:
				continue
			if StringName(row.get("id", &"")) == STORY_MARKET_ROW:
				objs.remove_at(i)
			elif StringName(row.get("id", &"")) == STORY_GUN_ROW:
				gun = row
		if gun.is_empty():
			_err("story: the First Job's gun step wasn't found: it still asks for a bought gun")
			return
		gun["text"] = "Craft a Home-made Pistol"
		gun["description"] = "Open your bag and use the Crafting tab: 4 Metal Scrap, 2 Screw Bags and a Gear make a " \
			+ "Home-made Pistol. Tino handed you the parts and some rounds. A gun you already own counts once it's on you."
		gun["show_if"] = [&"heist_van"]
		gun.erase("event")
		gun.erase("key")
		gun.erase("waypoint")
		gun.erase("mark")
		gun["when"] = {"any": [{"kind": &"has_item", "item": &"homemade_pistol"}, {"kind": &"crew_gun"},
			{"kind": &"heist_done", "heist": QuestCatalog.FIRST_HEIST}]}
		var rewind: Variant = (q as Dictionary).get("rewind", {})
		if rewind is Dictionary and (rewind as Dictionary).get("fallback") is Dictionary:
			((rewind as Dictionary)["fallback"] as Dictionary)["line"] = "Job's blown, and nobody's holding a gun. Craft another one."
		_log("story: the First Job asks for a crafted Home-made Pistol (no trip to the black market)")
		return


