extends SceneTree
func _initialize() -> void:
	await process_frame
	print("PROBE items ", ItemDB.items.size(), " rifle ", ItemDB.get_item(&"rifle"), " account ", SaveGame.account_id_for(1))
	var it := ItemDB.get_item(&"rifle")
	if it: print("PROBE is_gun ", it.is_gun())
	quit()
