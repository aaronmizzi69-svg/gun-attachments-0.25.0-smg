extends Node
## Stand-in for Reshape Outfitters' Backpacks node: its worn list and the wear / take-off size changes.
const EXTRA := {"small": 6}
var worn := {}
var _ctx = null
var writes := 0
var mirrors := 0
func _wkey() -> String:
	return "local"
func kind_of(uid: String) -> String:
	return "small" if uid.begins_with("bp_small") else ""
func _write_db() -> void:
	writes += 1
func _mirror() -> void:
	mirrors += 1
func wear(inv: Node) -> void:
	var base: int = inv.slots.size()
	inv.resize_to(base + 6)
	worn["local"] = {"uid": "bp_small#1", "base": base}
func take_off(inv: Node) -> void:
	var base := int(worn["local"]["base"])
	for j in range(base, inv.slots.size()):
		inv.slots[j] = {}
	inv.resize_to(base)
	worn.erase("local")
