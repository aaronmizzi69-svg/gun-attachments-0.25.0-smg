extends Node
signal database_loaded
const Item := preload("res://stubs/item_data.gd")
var items := {"rifle": Item.new(), "pistol_ammo": Item.new()}
var recipes := {}
func get_item(id: StringName) -> ItemData: return items.get(String(id)) as ItemData
