extends "res://scripts/ui/shop_window.gd"
## Gun Attachments: the shop window, with an Attachments tab at the black market dealer.
## The game sorts the dealer's stock into Guns, Armor and Tools (anything that is not a gun, ammo or
## armour goes to Tools). This add-on adds an Attachments tab and moves the attachment items there,
## with a row of kind buttons on it (All, Muzzles, Grips, ...).
## Everything else (prices, the basket, the LOCKED tag, the server's checkout check) is the game's.

const GA_META := &"gun_attachments_mod"
const GA_TAB := &"attachments"
const GA_ITEM_PREFIX := "att_"

var _ga_sub := ""                       # the Attachments page's kind ("" = all, else a slot)
var _ga_kinds: HBoxContainer = null     # the row of kind buttons under the tabs


func gun_attachments_shop() -> int:
	return 1


func _ga() -> Object:
	if not Engine.has_meta(GA_META):
		return null
	var mod: Variant = Engine.get_meta(GA_META)
	if mod == null or not is_instance_valid(mod):
		return null
	return mod as Object


# The attachments this dealer sells, in the dealer's order.
func _ga_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	var mod := _ga()
	if mod == null or _vendor == null or not is_instance_valid(_vendor) or not _is_black_market():
		return out
	var ours: Array = mod.call(&"shop_item_ids")
	for id: StringName in _vendor.shop_catalog():
		if ours.has(id) and not out.has(id):
			out.append(id)
	return out


func _tab_defs() -> Array[Dictionary]:
	var defs: Array[Dictionary] = super._tab_defs()
	if _ga_ids().is_empty():
		return defs
	var tools_has_more := false
	var ids := _ga_ids()
	for id: StringName in blackmarket_narrow(_vendor.shop_catalog(), &"tools"):
		if not ids.has(id):
			tools_has_more = true
			break
	var out: Array[Dictionary] = []
	for tab: Dictionary in defs:
		if StringName(tab["id"]) == GA_TAB:
			continue
		if StringName(tab["id"]) == &"tools" and not tools_has_more:
			continue                    # only attachments were on Tools
		out.append(tab)
	var at := out.size()
	for i in out.size():
		if StringName(out[i]["id"]) == &"guns":
			at = i + 1                  # right after Guns
	out.insert(at, {"id": GA_TAB, "label": "Attachments", "glyph": &"crosshair"})
	return out


func _rebuild() -> void:
	super._rebuild()
	if not is_open or _vendor == null or not is_instance_valid(_vendor) or _is_sell_tab():
		return
	var ids := _ga_ids()
	if ids.is_empty():
		if _ga_kinds != null and is_instance_valid(_ga_kinds):
			_ga_kinds.visible = false
		return
	_ga_fill_kinds(ids)
	if _shop_tab == GA_TAB:
		for child: Node in stock_list.get_children():
			stock_list.remove_child(child)
			child.queue_free()
		_qty_edits.clear()
		for id: StringName in ids:
			if _ga_sub != "" and _ga_slot_of(id) != _ga_sub:
				continue
			var card := _item_card(id)
			if card != null:
				stock_list.add_child(card)
		hint_label.visible = false
	else:
		for card: Node in stock_list.get_children():
			var id := StringName(card.get_meta(&"item", &""))
			if ids.has(id):
				stock_list.remove_child(card)
				card.queue_free()
				_qty_edits.erase(id)
		if stock_list.get_child_count() == 0:
			hint_label.text = "Nothing in this aisle."
			hint_label.visible = true
	_hold_stock_width()
	_refresh_basket()


# ---- the Attachments page's kinds (Muzzles, Grips, ...) -----------------------------------------

func _ga_slot_of(id: StringName) -> String:
	var mod := _ga()
	var text := String(id)
	if mod == null or not text.begins_with(GA_ITEM_PREFIX):
		return ""
	return String(mod.call(&"category_of", text.substr(GA_ITEM_PREFIX.length())))   # grip tape counts as a grip


# A row of buttons under the tabs, on the Attachments page only: All, then one per kind on sale.
func _ga_fill_kinds(ids: Array[StringName]) -> void:
	var host := hint_label.get_parent() as VBoxContainer
	if host == null:
		return
	if _ga_kinds == null or not is_instance_valid(_ga_kinds):
		_ga_kinds = HBoxContainer.new()
		_ga_kinds.name = "AttachmentKinds"
		_ga_kinds.add_theme_constant_override("separation", 4)
		host.add_child(_ga_kinds)
	var at := hint_label.get_index()
	if _tabs != null and is_instance_valid(_tabs) and _tabs.get_parent() == host:
		at = _tabs.get_index() + 1
	if _ga_kinds.get_index() != at:
		host.move_child(_ga_kinds, mini(at, host.get_child_count() - 1))
	_ga_kinds.visible = _shop_tab == GA_TAB
	if not _ga_kinds.visible:
		return
	var mod := _ga()
	if mod == null:
		return
	var order: Array = mod.call(&"layout_slots")
	var names: Dictionary = mod.call(&"slot_names")
	var kinds: Array[String] = []
	for slot: Variant in order:
		for id: StringName in ids:
			if _ga_slot_of(id) == String(slot):
				kinds.append(String(slot))
				break
	if not kinds.has(_ga_sub):
		_ga_sub = ""
	for child: Node in _ga_kinds.get_children():
		_ga_kinds.remove_child(child)
		child.queue_free()
	_ga_kinds.add_child(_ga_kind_button("", "All"))
	for slot: String in kinds:
		_ga_kinds.add_child(_ga_kind_button(slot, "%ss" % String(names.get(slot, slot.capitalize()))))


func _ga_kind_button(slot: String, label: String) -> Button:
	var b := Button.new()
	b.text = label
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 26)
	b.add_theme_font_size_override("font_size", 12)
	var on := slot == _ga_sub
	b.add_theme_stylebox_override("normal", UITheme.flat(UITheme.ACCENT_DIM if on else UITheme.PANEL_LIGHT, UITheme.ACCENT if on else UITheme.BORDER, 1, 8))
	b.add_theme_stylebox_override("hover", UITheme.flat(UITheme.PANEL_HOVER, UITheme.ACCENT, 1, 8))
	b.add_theme_stylebox_override("pressed", UITheme.flat(UITheme.ACCENT_DIM, UITheme.ACCENT, 1, 8))
	b.add_theme_color_override("font_color", UITheme.ACCENT if on else UITheme.TEXT)
	b.pressed.connect(_ga_on_kind.bind(slot))
	return b


func _ga_on_kind(slot: String) -> void:
	if _ga_sub == slot:
		return
	_ga_sub = slot
	Sfx.play_ui(&"ui_click", -14.0)
	_rebuild()
