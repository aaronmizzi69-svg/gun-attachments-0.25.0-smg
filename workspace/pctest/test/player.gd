extends Node
signal armor_changed
signal armor_wear_changed
var inventory: Node
var worn := {}
var peer_id := 1
var is_local := true
var _dead := false
func worn_id(slot: int) -> String:
	return String(worn.get(slot, ""))
func worn_wear(_slot: int) -> float:
	return 1.0
func wear(id: String) -> void:
	worn[5] = id
	armor_changed.emit()
