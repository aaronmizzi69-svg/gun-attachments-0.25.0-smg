class_name Inventory extends Node
const INSTANCE_KEYS := []
var slots: Array[Dictionary] = []
var selected_index := 0
func get_slot(_i: int) -> Dictionary: return {}
func slot_id(_i: int) -> StringName: return &""
func patch_slot(_i, _d) -> void: pass
