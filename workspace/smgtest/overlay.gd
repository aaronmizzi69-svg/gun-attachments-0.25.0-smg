extends Node
## 0.36.0: the Crafting page over another mod's inventory screen (stand-ins: Reshape UI, and a screen this mod knows nothing of).
var ok_n := 0; var bad := 0; var out := OS.get_environment("OUT")
func ok(c: bool, w: String) -> void:
	if c: ok_n += 1; print("ok    ", w)
	else: bad += 1; print("FAIL  ", w)
class GA extends Node:
	var said := []
	func _log(t: String) -> void: said.append(t)
	func new_craft_page() -> Control:
		var pg := (load("res://mods/gun_attachments/crafting_tab.gd") as Script).new() as Control; pg.ga = self; return pg
	func craft_rows() -> Array: return [{"id": "a", "name": "Home-made Pistol", "item": &"rifle", "inputs": {"rifle": 3}, "time": 2.0}, {"id": "b", "name": "Home-made Laser", "item": &"rifle", "inputs": {"rifle": 2}, "time": 3.0}]
	func real_icon(_i) -> Texture2D: return null
	func craft_serial() -> int: return 1
	func craft_progress() -> Array: return []
	func craft_lock(_r) -> Dictionary: return {"locked": false, "price": 0}
func wait() -> void: for i in 24: await get_tree().process_frame
func looks(n: Node) -> void: n._t = 0.0; n._process(0.01)
## What a click there reaches.
func under(q: Vector2) -> Control:
	var hit: Array = []; get_viewport().warp_mouse(q); var e := InputEventMouseMotion.new(); e.position = q; e.global_position = q; get_viewport().push_input(e); await get_tree().process_frame; return get_viewport().gui_get_hovered_control()
func _ready() -> void:
	var item := ItemData.new(); item.id = &"rifle"; ItemDB.items["rifle"] = item
	var ga := GA.new(); add_child(ga); var over: Node = (load("res://mods/gun_attachments/crafting_over.gd") as Script).new(); over.ga = ga; add_child(over)
	var cl := CanvasLayer.new(); cl.layer = 10; add_child(cl); var win := Control.new(); win.set_anchors_preset(Control.PRESET_FULL_RECT); cl.add_child(win); UIManager.windows = {&"inventory": win}
	looks(over); ok(over._button == null, "the game's own window: nothing is added (its Crafting tab shows)")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://mods/reshape_inventory")); DirAccess.copy_absolute(ProjectSettings.globalize_path("res://rs_skin_stub.gd.txt"), ProjectSettings.globalize_path("res://mods/reshape_inventory/inv_skin.gd"))
	var skin: Control = (load("res://mods/reshape_inventory/inv_skin.gd") as Script).new(); skin.size = get_viewport().get_visible_rect().size; win.add_child(skin); var bg := ColorRect.new(); bg.color = Color(0.09, 0.1, 0.12); bg.size = skin.size; bg.mouse_filter = Control.MOUSE_FILTER_IGNORE; skin.add_child(bg); skin.move_child(bg, 0); skin._foot.position.y = skin.size.y - 60
	looks(over); var b: Button = over._button; ok(b != null and b.get_parent() == skin._header and b.get_index() == skin._tabs[2].get_index() + 1, "Reshape UI: a Crafting button after its tabs"); looks(over); ok(over._button == b, "only one")
	await wait(); b.pressed.emit(); await wait(); var pn: Control = over._panel
	ok(pn != null and pn.is_visible_in_tree() and over._layer.layer > cl.layer, "the page opens on a layer above the inventory's (%d over %d)" % [over._layer.layer, cl.layer])
	ok(pn.global_position.y >= b.get_global_rect().end.y and pn.get_global_rect().end.y <= skin._foot.global_position.y, "between the tabs and the bottom row %s" % pn.get_global_rect())
	ok(pn.find_children("*", "Button", true, false).filter(func(q: Button) -> bool: return q.text == "CRAFT").size() == 2, "with both recipes")
	var top := await under(pn.get_global_rect().get_center()); ok(top != null and pn.is_ancestor_of(top) or top == pn, "a click there reaches ours, not the screen under it (%s)" % top)
	if out != "": await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(out + "/over_reshape.png")
	skin._tabs[1].pressed.emit(); ok(not pn.visible and skin._page == &"skills", "one of Reshape's tabs: ours closes and theirs opens"); b.pressed.emit(); ok(pn.visible, "opens again")
	win.visible = false; over._process(0.01); ok(not pn.visible, "the inventory closed: ours goes at once"); win.visible = true; looks(over); ok(over._button != null and not over._panel.visible, "opened again: the button is there, the page shut")
	skin._storage = true; looks(over); ok(over._button == null, "a storage screen: no button"); skin._storage = false
	skin.active = false; looks(over); ok(over._button == null, "Reshape's screen switched off: no button"); skin.active = true
	var rl := Button.new(); rl.name = "RLCraftingTab"; skin._header.add_child(rl); looks(over); ok(over._button == null, "HOOD Mod Bridge's own Crafting button is there: no second one"); rl.free()
	skin.queue_free(); await wait()
	var gd := FileAccess.open("res://mods/reshape_inventory/other.gd", FileAccess.WRITE); gd.store_string("extends ColorRect\n"); gd.close()
	var ol := CanvasLayer.new(); ol.layer = 60; add_child(ol)     # not under the window at all
	var other: ColorRect = (load("res://mods/reshape_inventory/other.gd") as Script).new(); other.color = Color(0.1, 0.12, 0.1); other.size = get_viewport().get_visible_rect().size; win.add_child(other)
	looks(over); ok(over._button != null and over._button.get_parent() == over._layer, "an unknown mod's screen: the button is at the top of the screen"); over._button.pressed.emit(); ok(over._panel.visible, "and opens the page")
	await wait(); if out != "": await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(out + "/over_other.png")
	other.queue_free(); await wait(); looks(over); ok(over._button == null and not over._panel.visible, "that screen gone: ours too")
	print("RESULT %d ok, %d failed" % [ok_n, bad]); get_tree().quit(1 if bad else 0)
