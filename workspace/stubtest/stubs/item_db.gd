extends Node
var items := {}
func get_item(id: StringName) -> ItemData:
	return items.get(id) as ItemData if items.get(id) is ItemData else null
