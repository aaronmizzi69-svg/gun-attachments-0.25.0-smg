extends Node
var pass_n := 0
var fail_n := 0
func ok(c: bool, w: String) -> void:
	if c: pass_n += 1
	else:
		fail_n += 1
		print("FAIL: ", w)
func item(id: String) -> void:
	var it := ItemData.new()
	it.id = StringName(id)
	it.display_name = id
	ItemDB.items[StringName(id)] = it
func cards(win) -> Array:
	var out: Array = []
	for c in win.stock_list.get_children():
		if not c.is_queued_for_deletion() and c.visible and String(c.get_meta(&"item", &"")) != "":
			out.append(String(c.get_meta(&"item")))
	return out
func _ready() -> void:
	await get_tree().process_frame
	for id in ["glock19", "gk_supp", "gk_peq"]:
		item(id)
	Engine.set_meta(&"gun_attachments_mod", self)
	Engine.set_meta(&"hood_mod_unlocks", {"version": 2, "serial": 1, "columns": [], "perks": [
		{"id": &"rs_part_peq", "name": "PEQ", "column": &"attachments_lasers", "item": &"gk_peq", "price": 13000}]})
	var loader := Node.new(); loader.name = "HoodModLoader"; get_tree().root.add_child(loader)
	var arms: Node = (load("res://test/rs_arms_shop.gd") as Script).new(); arms.name = "reshape_arms"; loader.add_child(arms)
	var vendor := Node.new(); vendor.set_meta(&"x", 1); vendor.set_script(null)
	var v := Node.new(); v.name = "Vendor"; add_child(v)
	v.set_script(load("res://test/vendor.gd"))
	var win: Control = (load("res://test/shop_win.gd") as Script).new()
	win._vendor = v
	add_child(win)
	UIManager.windows[&"shop"] = win
	var link: Node = (load("res://mods/hood_mod_bridge/main.gd") as Script).new()
	add_child(link)
	await get_tree().process_frame
	# Guns page: Reshape Arms adds its cards, the link swaps the parts for hidden stand-ins
	arms.fill(win)
	link.call(&"_tick_parts_shelf")
	await get_tree().process_frame
	await get_tree().process_frame
	ok(cards(win) == ["glock19"], "Guns page: only the gun is left (%s)" % str(cards(win)))
	arms.fill(win)
	await get_tree().process_frame
	ok(cards(win) == ["glock19"], "Reshape Arms doesn't add its parts back (stand-ins have their names)")
	ok(win.stock_list.get_child_count() == 3, "3 children: the gun and 2 stand-ins (%d)" % win.stock_list.get_child_count())
	# Attachments page
	win.set_tab(&"attachments")
	await get_tree().process_frame
	link.call(&"_tick_parts_shelf")
	await get_tree().process_frame
	await get_tree().process_frame
	ok(cards(win) == ["gk_supp", "gk_peq"], "Attachments page: Reshape's parts (%s)" % str(cards(win)))
	ok(arms.wired >= 1, "Reshape Arms' checkout wrapped from this page too")
	var supp: Node = win.stock_list.get_node("ModCard_gk_supp")
	(supp.get_child(0) as Button).pressed.emit()
	ok(arms.added == ["gk_supp"], "buying a part puts it in Reshape's basket")
	(supp.get_child(1) as Button).pressed.emit()
	ok(arms.added == ["gk_supp"], "the - button is left alone")
	var peq: Node = win.stock_list.get_node("ModCard_gk_peq")
	ok(bool(peq.get_meta(&"locked")), "the PEQ shows LOCKED (its row isn't bought)")
	(peq.get_child(0) as Button).pressed.emit()
	ok(arms.added == ["gk_supp"] and UIManager.toasts.size() == 1, "a locked part can't go in the basket")
	link.call(&"_tick_parts_shelf")
	await get_tree().process_frame
	ok(cards(win) == ["gk_supp", "gk_peq"], "no second copy")
	print("RESULT %d passed, %d failed" % [pass_n, fail_n])
	get_tree().quit(1 if fail_n else 0)
