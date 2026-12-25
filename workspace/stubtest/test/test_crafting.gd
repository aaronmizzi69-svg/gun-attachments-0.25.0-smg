extends Node
var pass_n := 0
var fail_n := 0
func ok(c: bool, w: String) -> void:
	if c: pass_n += 1
	else:
		fail_n += 1
		print("FAIL: ", w)
func _ready() -> void:
	await get_tree().process_frame
	var ga: Node = (load("res://test/ga_craft.gd") as Script).new()
	add_child(ga)
	Engine.set_meta(&"gun_attachments_mod", ga)
	var skin: Control = (load("res://test/rs_skin.gd") as Script).new()
	add_child(skin)
	var link: Node = (load("res://mods/hood_mod_bridge/main.gd") as Script).new()
	add_child(link)
	link.set(&"_skin", skin)
	await get_tree().process_frame
	link.call(&"_tick_crafting")
	var btn := skin._header.get_node_or_null("RLCraftingTab") as Button
	ok(btn != null and btn.text == "Crafting", "a Crafting button in Reshape's header")
	ok(btn != null and btn.get_index() == (skin._tabs[2] as Node).get_index() + 1, "right after Quests")
	ok(btn != null and btn.pressed.get_connections().size() == 1, "none of Reshape's tab links copied onto it")
	link.call(&"_tick_crafting")
	ok(skin._header.get_children().filter(func(c: Node) -> bool: return c.name == "RLCraftingTab").size() == 1, "only one button")
	btn.pressed.emit()
	await get_tree().process_frame
	var panel := skin.get_node_or_null("RLCrafting") as Control
	ok(panel != null and panel.visible and ga.made == 1 and panel.find_child("CraftList", true, false) != null, "Crafting opens a panel with Gun Attachments' crafting list")
	ok(panel != null and panel.get_index() == skin.get_child_count() - 1, "drawn over Reshape's page")
	link.call(&"_process", 0.016)
	ok(panel != null and absf(panel.global_position.y - 94.0) < 0.5 and panel.global_position.y + panel.size.y <= 828.5, "between the header and the key hints (%s, %s)" % [panel.global_position, panel.size])
	ok(bool(btn.get_meta(&"primary", false)), "our tab looks lit")
	ok((skin._tabs[0] as Button).get_theme_color("font_color") == Color.GRAY, "Reshape's lit tab looks dimmed while crafting is open")
	ok(skin._page == &"inventory", "Reshape's page unchanged underneath")
	(skin._tabs[1] as Button).pressed.emit()
	ok(not panel.visible and skin._page == &"skills", "pressing Skills closes crafting and Reshape goes to Skills")
	ok((skin._tabs[1] as Button).get_theme_color("font_color") == Color.WHITE and skin.styled >= 2, "Reshape restyles its own tabs")
	btn.pressed.emit()
	ok(panel.visible and ga.made == 1, "opening again reuses the same list")
	btn.pressed.emit()
	ok(not panel.visible, "pressing Crafting again closes it")
	btn.pressed.emit()
	skin.active = false
	link.call(&"_tick_crafting")
	ok(not panel.visible, "closing the inventory closes crafting")
	skin.active = true
	skin._storage = true
	link.call(&"_tick_crafting")
	ok(not btn.visible, "no Crafting button on a storage box screen")
	print("RESULT %d passed, %d failed" % [pass_n, fail_n])
	get_tree().quit(1 if fail_n else 0)
