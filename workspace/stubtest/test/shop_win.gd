extends Control
## Stand-in for the game's shop window: a shelf (stock_list), tabs, and _item_card like the game's.
var stock_list: VBoxContainer
var _vendor: Node
var tab := &"guns"
var _basket := {}
func _init() -> void:
	stock_list = VBoxContainer.new()
	stock_list.name = "Stock"
	add_child(stock_list)
func _has_tabs() -> bool: return true
func current_tab() -> StringName: return tab
func _item_card(id: StringName) -> Control:
	var card := HBoxContainer.new()
	card.set_meta(&"item", id)
	card.set_meta(&"locked", bool(Heists.item_locked(id)))
	var add := Button.new()
	add.name = "AddButton"
	add.text = "Add"
	card.add_child(add)
	var minus := Button.new()
	minus.text = "-"
	card.add_child(minus)
	return card
func set_tab(t: StringName) -> void:
	tab = t
	for c in stock_list.get_children():
		stock_list.remove_child(c)
		c.queue_free()
