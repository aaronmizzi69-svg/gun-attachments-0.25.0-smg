extends Node
func _ready() -> void:
	await get_tree().process_frame
	print("PROBE items ", ItemDB.items.size(), " rifle ", ItemDB.get_item(&"rifle"), " account '", SaveGame.account_id_for(1), "'")
	get_tree().quit()
