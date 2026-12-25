extends Node
var items := {}
func get_item(id: StringName) -> ItemData:
	return items.get(id)
func has_item(id: StringName) -> bool:
	return items.has(id)
func max_stack(id: StringName) -> int:
	var it: ItemData = items.get(id)
	return it.max_stack if it != null else 1
func is_contraband(_id: StringName) -> bool:
	return false
func is_ammo(id: StringName) -> bool:
	return String(id).ends_with("_ammo")
func add(id: String, stack: int, slot := ItemData.ArmorSlot.NONE, red := 0.0, dur := 0.0) -> ItemData:
	var it := ItemData.new()
	it.id = StringName(id)
	it.max_stack = stack
	it.armor_slot = slot
	it.damage_reduction = red
	it.max_durability = dur
	items[it.id] = it
	return it
