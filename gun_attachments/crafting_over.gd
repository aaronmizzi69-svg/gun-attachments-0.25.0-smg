extends Node
## Gun Attachments 0.36.0: the Crafting page over other mods' inventory screens.
## This mod's Crafting tab is in the game's own inventory window. A mod that draws a whole inventory screen of its own over that
## window (Reshape UI) covers the tab. While that is so, this adds a Crafting button (beside that screen's own tabs where it has
## some, otherwise at the top of the screen) and opens the crafting list above everything that is drawn in the inventory.
## Nothing of the other mod's is changed or hidden. It stays away when the game's own tab can be seen, on storage screens, and
## when HOOD Mod Bridge already has its Crafting button there.

const Look := preload("res://mods/gun_attachments/ui_look.gd")
const LOOK_EVERY := 0.25
const BIG := 0.4                         # a screen that covers this share of the window counts as covering the inventory
const WIDTH := 620.0

var ga: Node = null                      # main.gd
var _t := 0.0
var _win: Control
var _skin: Control                       # the screen on top
var _layer: CanvasLayer
var _panel: PanelContainer
var _button: Button
var _button_in: Node
var _open := false
var _said := false


func _process(delta: float) -> void:
	_t -= delta
	if _open and (not _inventory_up() or not _usable(_skin)):
		_close()                        # the inventory was closed: ours goes at once
	if _t > 0.0:
		if _open:
			_place()
		return
	_t = LOOK_EVERY
	var found: Variant = UIManager.call(&"find_window", &"inventory") if UIManager.has_method(&"find_window") else null
	_win = found as Control if is_instance_valid(found) and found is Control else null
	_skin = _covering() if _inventory_up() else null
	if _skin == null:
		_close()
		_drop_button()
		return
	_put_button()
	if _open:
		_place()


func _inventory_up() -> bool:
	return is_instance_valid(_win) and _win.is_inside_tree() and _win.is_visible_in_tree()


static func _usable(screen: Variant) -> bool:
	if not is_instance_valid(screen) or not (screen is Control):
		return false                    # it may have been freed since we last looked
	var c := screen as Control
	if not c.is_inside_tree() or not c.is_visible_in_tree():
		return false
	return c.get(&"active") != false and c.get(&"_storage") != true


## The other mod's screen that is drawn over the inventory window, if there is one (the last drawn wins).
func _covering() -> Control:
	var screen := _win.get_viewport().get_visible_rect().size
	var found: Array[Control] = []
	_look(_win, screen, found, 0)
	for c: Node in _win.get_viewport().get_children():       # screens on a layer of their own
		if c is CanvasLayer and (c as CanvasLayer).visible and not c.is_ancestor_of(_win):
			_look(c, screen, found, 0)
	return found[-1] if not found.is_empty() else null


func _look(at: Node, screen: Vector2, found: Array[Control], depth: int) -> void:
	if depth > 6 or at == _layer:
		return
	for c: Node in at.get_children():
		if c is Control:
			var k := c as Control
			if not k.visible:
				continue
			var script := k.get_script() as Script
			var from := script.resource_path if script != null else ""
			if "/mods/" in from and not "gun_attachments" in from and _usable(k):
				var size := k.get_global_rect().size
				if size.x * size.y >= screen.x * screen.y * BIG:
					found.append(k)
					continue
			_look(k, screen, found, depth + 1)
		elif c is CanvasLayer and (c as CanvasLayer).visible:
			_look(c, screen, found, depth + 1)


## The other screen's tab buttons, if it has a row of them (Reshape UI: _header and _tabs).
func _tabs() -> Array:
	var out: Array = []
	var tabs: Variant = _skin.get(&"_tabs")
	if tabs is Array:
		for t: Variant in tabs:
			if is_instance_valid(t) and t is Button and (t as Button).get_parent() is Container:
				out.append(t)
	return out


func _put_button() -> void:
	var tabs := _tabs()
	var parent: Node = (tabs[-1] as Node).get_parent() if not tabs.is_empty() else _layer_now()
	var bridge := parent.get_node_or_null(^"RLCraftingTab") as Control
	if bridge != null and bridge.visible:
		_close()
		_drop_button()
		return
	if is_instance_valid(_button) and _button_in == parent and _button.get_parent() == parent:
		return
	_drop_button()
	_button = Button.new()
	_button.name = "GACraftingTab"
	_button.text = "Crafting"
	_button.focus_mode = Control.FOCUS_NONE
	_button_in = parent
	if tabs.is_empty():
		_button.custom_minimum_size = Vector2(130.0, 38.0)
		_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 10)
		parent.add_child(_button)
	else:
		var like := tabs[-1] as Button               # looks like the tabs beside it
		_button.flat = like.flat
		_button.theme_type_variation = like.theme_type_variation
		_button.custom_minimum_size = like.custom_minimum_size
		_button.size_flags_horizontal = like.size_flags_horizontal
		_button.size_flags_vertical = like.size_flags_vertical
		for style: StringName in [&"normal", &"hover", &"pressed"]:
			if like.has_theme_stylebox_override(style):
				_button.add_theme_stylebox_override(style, like.get_theme_stylebox(style))
		if like.has_theme_font_override(&"font"):
			_button.add_theme_font_override(&"font", like.get_theme_font(&"font"))
		if like.has_theme_font_size_override(&"font_size"):
			_button.add_theme_font_size_override(&"font_size", like.get_theme_font_size(&"font_size"))
		parent.add_child(_button)
		parent.move_child(_button, like.get_index() + 1)
		for t: Variant in tabs:
			if not (t as Button).pressed.is_connected(_close):
				(t as Button).pressed.connect(_close)          # another tab: that page is wanted, not ours
	_button.pressed.connect(_toggle)
	if not _said and ga != null:
		_said = true
		ga.call(&"_log", "inventory: %s covers it, so Crafting opens over that" % (_skin.get_script() as Script).resource_path.get_base_dir().get_file())


func _drop_button() -> void:
	if is_instance_valid(_button):
		if _button.get_parent() != null:
			_button.get_parent().remove_child(_button)
		_button.queue_free()
	_button = null
	_button_in = null


## A layer above the inventory window and whatever covers it.
func _layer_now() -> CanvasLayer:
	if not is_instance_valid(_layer):
		_layer = CanvasLayer.new()
		_layer.name = "GACraftingOver"
		_win.add_child(_layer)
	var top := 1
	for n: Node in [_win, _skin]:
		var at := n
		while at != null:
			if at is CanvasLayer:
				top = maxi(top, (at as CanvasLayer).layer)
			at = at.get_parent()
	_layer.layer = top + 1
	return _layer


func _toggle() -> void:
	if _open:
		_close()
		return
	if ga == null or not is_instance_valid(ga) or not _usable(_skin):
		return
	var layer := _layer_now()
	if not is_instance_valid(_panel):
		var page := ga.call(&"new_craft_page") as Control
		if page == null:
			return
		_panel = PanelContainer.new()
		_panel.name = "Crafting"
		_panel.theme = UITheme.get_theme()
		_panel.mouse_filter = Control.MOUSE_FILTER_STOP
		var back := Look.panel(16.0)
		back.bg_color.a = 1.0
		_panel.add_theme_stylebox_override("panel", back)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 10)
		_panel.add_child(box)
		var top := HBoxContainer.new()
		box.add_child(top)
		var title := Look.cut_short(Look.label("CRAFTING", UITheme.FONT_LG + 10, UITheme.ACCENT, true))
		top.add_child(title)
		var shut := Button.new()
		shut.name = "Back"
		shut.text = "Back"
		shut.focus_mode = Control.FOCUS_NONE
		shut.custom_minimum_size = Vector2(84.0, 32.0)
		Look.card(shut, false, 4.0)
		shut.pressed.connect(_close)
		top.add_child(shut)
		page.name = "CraftList"
		box.add_child(page)
		layer.add_child(_panel)
	_open = true
	_panel.visible = true
	_place()


func _close() -> void:
	_open = false
	if is_instance_valid(_panel):
		_panel.visible = false


## Between the other screen's tabs and its bottom row, in the middle.
func _place() -> void:
	if not is_instance_valid(_panel):
		return
	var screen := _panel.get_viewport_rect().size
	var top := 64.0
	var bottom := screen.y - 40.0
	var tabs := _tabs()
	if not tabs.is_empty():
		top = clampf((tabs[-1] as Control).get_global_rect().end.y + 14.0, 40.0, screen.y * 0.4)
	var foot: Variant = _skin.get(&"_foot")
	if is_instance_valid(foot) and foot is Control and (foot as Control).is_visible_in_tree():
		var y := (foot as Control).get_global_rect().position.y - 12.0
		if y > screen.y * 0.6:
			bottom = minf(bottom, y)
	var wide := minf(WIDTH, screen.x - 40.0)
	_panel.position = Vector2((screen.x - wide) * 0.5, top)
	_panel.size = Vector2(wide, bottom - top)


func _exit_tree() -> void:
	_drop_button()
	if is_instance_valid(_layer):
		_layer.queue_free()
