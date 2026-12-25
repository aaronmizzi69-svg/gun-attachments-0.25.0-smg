extends Node
## Stand-in for the game's Heists autoload (only what the shared add-on calls).
signal heists_changed
var _perks: Dictionary = {}
var toasts: Array[String] = []
var pushes := 0
func perk_unlocked(id: StringName) -> bool:
	return PerkCatalog.has_perk(id) and (PerkCatalog.is_default(id) or bool(_perks.get(String(id), false)))
func perk_blocker(_id: StringName) -> String:
	return ""
func _server_unlock_perk(_id: StringName, _player: Player) -> void:
	pass
func item_locked(_item_id: StringName) -> bool:
	return false
func _tell(_p: Player, text: String, _good: bool) -> void:
	toasts.append(text)
func _toast_all(text: String, _good: bool) -> void:
	toasts.append(text)
func _notify() -> void:
	heists_changed.emit()
func _push_state() -> void:
	pushes += 1
