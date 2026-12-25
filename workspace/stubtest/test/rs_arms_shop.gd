extends Node
## Stand-in for Reshape Arms' shop code (mod_main.gd): fills the Guns page with its cards.
var added: Array = []
var wired := 0
func _part_ids() -> Array: return ["gk_supp", "gk_peq"]
func _add_mod_item(_win, id: String) -> void: added.append(id)
func _wire_checkout(_win) -> void: wired += 1
func fill(win) -> void:            # its _fill_shelf on the Guns page: one card per gun and part, if missing
	if win.tab != &"guns":
		return
	for id in ["glock19", "gk_supp", "gk_peq"]:
		var have := false
		for c in win.stock_list.get_children():
			if c.name == "ModCard_" + id and not c.is_queued_for_deletion():
				have = true
		if not have:
			var card = win._item_card(StringName(id))
			card.name = "ModCard_" + id
			win.stock_list.add_child(card)
