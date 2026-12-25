extends VBoxContainer
## Gun Attachments 0.37.0: the SKINS and BUILDS lists on the right of the gunsmith (attach_window.gd).

const Look := preload("res://mods/gun_attachments/ui_look.gd")

var mod: Object
var extras: Object
var gun: StringName = &""
var kind := "skins"
var parts := false                       # v0.39.0: the skins for the attachments, not for the gun
var said := Callable()                   # (text) for the box under the list
var _sig := ""
var _sure := -1
var _edit: LineEdit


## How far you are with a locked skin.
class Bar extends Control:
	var share := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(20.0, 4.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.12))
		draw_rect(Rect2(0, 0, size.x * share, size.y), Look.LOCK)


## "  7 / 23": how many are yours.
func tally() -> String:
	var have := 0
	var all: Array = extras.skins.part_names() if parts else extras.skins.names()
	for id: String in all:
		have += int(extras.skin_open(gun, id))
	return "   %d / %d" % [have, all.size()]


## How hard a skin is to get, 0 (free) to 4.
func _steps(id: String) -> int:
	if id == "":
		return 0
	var need: Dictionary = (extras.skins.SKINS.get(id, extras.skins.PARTS.get(id)) as Dictionary).need
	if need.has("medal"):
		return [0, 1, 2, 4][int(need.medal)]
	if need.has("total"):
		return 3 if int(need.total) < 400 else 4
	return 0 if need.is_empty() else (1 if int(need.kills) <= 40 else (2 if int(need.kills) <= 75 else 3))


func _init() -> void:
	add_theme_constant_override("separation", 8)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


func refresh() -> void:
	var sig := var_to_str([gun, kind, parts, extras.mine.serial, _sure, extras.fitted_now(gun) if kind == "builds" else {}, extras.skins.swatches_ready(),
		(extras.builds_of(gun) as Array).map(func(b: Dictionary) -> Array: return extras.missing(gun, b)) if kind == "builds" else []])
	if sig == _sig or (_edit != null and is_instance_valid(_edit) and _edit.has_focus()):
		return
	_sig = sig
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	if kind == "skins":
		_skins()
	else:
		_builds()


func _skins() -> void:
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	add_child(top)
	for which: bool in [false, true]:
		var t := Button.new()
		t.name = "Kind_parts" if which else "Kind_gun"
		t.text = "ATTACHMENTS" if which else "GUN"
		t.focus_mode = Control.FOCUS_NONE
		t.custom_minimum_size = Vector2(0.0, 36.0)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.add_theme_font_size_override("font_size", UITheme.FONT_SM)
		Look.tab(t, which == parts)
		t.pressed.connect(func() -> void:
			Sfx.play_ui(&"ui_click", -12.0)
			parts = which
			extras.try_on.clear()
			said.call("", "")
			refresh())
		top.add_child(t)
	_set_line()
	if parts:
		var none := Look.label("These go on the gun's own sights, magazine, grip and stock too, not only on what you fit.", UITheme.FONT_SM, Look.LOCK)
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		none.custom_minimum_size = Vector2(200.0, 0.0)
		add_child(none)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	add_child(grid)
	var now := String(extras.mine.skins.get(_key(), ""))
	for id: String in [""] + (extras.skins.part_names() if parts else extras.skins.names()):
		grid.add_child(_swatch(id, id == now))


func _key() -> String:
	return String(gun) + ("+" if parts else "")


# What goes with what the other half wears: the set, or how to make one.
func _set_line() -> void:
	var name_s: String = extras.set_on(gun)
	var skin := String(extras.mine.skins.get(String(gun), ""))
	var text := ""
	if name_s != "":
		text = "SET: " + name_s.to_upper()
	elif parts:
		for id: String in extras.skins.PARTS:
			var s: Array = extras.skins.PARTS[id].get("set", [])
			if s.size() == 2 and (s[1] as Array).has(skin):
				text = "%s goes with your %s: %s" % [extras.skins.PARTS[id].name, extras.skins.SKINS[skin].name, s[0]]
	if text == "":
		return
	var p := PanelContainer.new()
	p.name = "SetLine"
	p.add_theme_stylebox_override("panel", Look.plate(Look.LIT if name_s != "" else Color(0.09, 0.09, 0.10, 0.9), UITheme.ACCENT if name_s != "" else Color(1, 1, 1, 0.12), 1, 8.0, 4 if name_s != "" else 0))
	var l := Look.label(text, UITheme.FONT_MD if name_s != "" else UITheme.FONT_SM, UITheme.ACCENT if name_s != "" else UITheme.TEXT_DIM, name_s != "")
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(200.0, 0.0)
	p.add_child(l)
	add_child(p)


# The set this one would make with what the other half wears now.
func _set_with(id: String) -> String:
	var mine: Dictionary = extras.mine.skins
	return extras.skins.set_of(String(mine.get(String(gun), "")), id) if parts else extras.skins.set_of(id, String(mine.get(String(gun) + "+", "")))


func _swatch(id: String, on: bool) -> Button:
	var both := _set_with(id) if id != "" else ""
	var open: bool = extras.skin_open(gun, id)
	var b := Button.new()
	b.name = ("Part_" if parts else "Skin_") + (id if id != "" else "none")
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0.0, 104.0)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Look.card(b, on, 6.0)
	var rare := Look.rarity(_steps(id))
	if not on:                          # its colour says how hard it is to get
		var s := Look.plate(Color(0.105, 0.108, 0.122, 0.94).lerp(rare, 0.10 if open else 0.03), Color(rare, 0.55 if open else 0.22), 1, 6.0)
		s.border_width_bottom = 3
		b.add_theme_stylebox_override("normal", s)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "top", "right", "bottom"]:
		v.set("offset_" + side, 6.0 if side in ["left", "top"] else -6.0)
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var pic := TextureRect.new()
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.modulate = Color(1, 1, 1, 1.0 if open else 0.45)
	pic.texture = extras.skins.swatch(id)
	v.add_child(pic)
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(line)
	var title := "Factory" if id == "" else String((extras.skins.SKINS.get(id, extras.skins.PARTS.get(id)) as Dictionary).name)
	line.add_child(Look.cut_short(Look.label(title, UITheme.FONT_SM, UITheme.TEXT if open else UITheme.TEXT_DIM)))
	if on:
		line.add_child(Look.tag("ON", UITheme.ACCENT, true))
	elif both != "" and open:
		line.add_child(Look.tag("SET", UITheme.ACCENT))
	elif not open:
		line.add_child(Look.tag("LOCKED", Look.LOCK))
		var bar := Bar.new()
		bar.share = extras.skin_need(gun, id)[1]
		v.add_child(bar)
	var key := _key()
	b.mouse_entered.connect(func() -> void:
		extras.try_on[key] = id
		var need: Array = extras.skin_need(gun, id) if id != "" else ["Free", 1.0]
		said.call((title if open else "%s: %s" % [title, need[0]]) + ("\n" + _partners(id) if _partners(id) != "" else ""), "Click to put it on" if open and not on else ("" if on else "Not earned yet")))
	b.mouse_exited.connect(func() -> void:
		if String(extras.try_on.get(key, "-")) == id:
			extras.try_on.erase(key)
			said.call("", ""))
	b.pressed.connect(func() -> void:
		Sfx.play_ui(&"ui_click" if extras.wear_skin(gun, id, parts) else &"empty_click", -10.0)
		refresh())
	return b


# "Set with Icicles: Absolute Zero"
func _partners(id: String) -> String:
	var out: Array[String] = []
	for p: String in extras.skins.PARTS:
		var s: Array = extras.skins.PARTS[p].get("set", [])
		if s.size() == 2 and p == id:
			return "%s, a set with %s on the gun" % [s[0], " or ".join((s[1] as Array).map(func(g: String) -> String: return String(extras.skins.SKINS[g].name)))]
		if s.size() == 2 and not parts and (s[1] as Array).has(id):
			out.append("%s, a set with %s on the attachments" % [s[0], extras.skins.PARTS[p].name])
	return ", ".join(out)


func _builds() -> void:
	var list: Array = extras.builds_of(gun)
	for i in list.size():
		add_child(_build(list[i], i))
	if list.is_empty():
		var none := Look.label("No builds for this gun yet. Fit the parts and the skin you like, then save them here: they go back on with one click, in any save.", UITheme.FONT_SM, UITheme.TEXT_DIM)
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		none.custom_minimum_size = Vector2(200.0, 70.0)
		add_child(none)
	if list.size() < 6:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		add_child(row)
		_edit = LineEdit.new()
		_edit.name = "NewName"
		_edit.placeholder_text = "Name (Build %d)" % (list.size() + 1)
		_edit.max_length = 18
		_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_edit.custom_minimum_size = Vector2(0.0, 44.0)
		_edit.text_submitted.connect(func(_t: String) -> void: _keep())
		row.add_child(_edit)
		row.add_child(_small("SAVE", _keep, true, 84.0))


func _keep() -> void:
	var text := _edit.text if is_instance_valid(_edit) else ""
	if is_instance_valid(_edit):
		_edit.release_focus()
	extras.keep_build(gun, text)
	Sfx.play_ui(&"ui_click", -8.0)
	_sure = -1
	refresh()


func _small(text: String, what: Callable, lit := false, wide := 0.0) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(wide, 34.0)
	b.add_theme_font_size_override("font_size", UITheme.FONT_SM)
	Look.card(b, false, 6.0)
	if lit:
		Look.main_button(b, 6.0)
	b.pressed.connect(what)
	return b


func _build(b: Dictionary, i: int) -> Control:
	var on: bool = extras.is_on(gun, b)
	var short: Array = extras.missing(gun, b)
	var defs: Dictionary = mod.call(&"menu_defs", gun)
	var panel := PanelContainer.new()
	panel.name = "Build_%d" % i
	panel.add_theme_stylebox_override("panel", Look.plate(Look.LIT if on else Color(0.105, 0.108, 0.122, 0.94), UITheme.ACCENT if on else Color(1, 1, 1, 0.11), 1, 10.0, 4 if on else 0))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	panel.add_child(v)
	var top := HBoxContainer.new()
	v.add_child(top)
	top.add_child(Look.cut_short(Look.label(String(b.name).to_upper(), UITheme.FONT_MD, UITheme.TEXT, true)))
	if String(b.skin) != "" and extras.skins.SKINS.has(b.skin):
		top.add_child(Look.tag(String(extras.skins.SKINS[b.skin].name), UITheme.TEXT_DIM))
	if String(b.get("parts", "")) != "" and extras.skins.PARTS.has(b.parts):
		top.add_child(Look.tag(String(extras.skins.PARTS[b.parts].name), UITheme.TEXT_DIM))
	var pics := HFlowContainer.new()
	pics.add_theme_constant_override("h_separation", 5)
	pics.add_theme_constant_override("v_separation", 5)
	v.add_child(pics)
	for slot: String in b.row:
		var att := String(b.row[slot])
		var well := Look.picture(38.0, mod.call(&"menu_icon", att) as Texture2D)
		well.modulate = Color(1, 1, 1, 0.4 if short.has(att) else 1.0)
		well.mouse_filter = Control.MOUSE_FILTER_PASS
		well.tooltip_text = String((defs.get(att, {}) as Dictionary).get("name", att))
		pics.add_child(well)
	if (b.row as Dictionary).is_empty():
		pics.add_child(Look.label("Bare gun", UITheme.FONT_SM, UITheme.TEXT_DIM))
	var note := ""
	if not short.is_empty():
		note = "Not in your bag: " + ", ".join(short.map(func(a: String) -> String: return String((defs.get(a, {}) as Dictionary).get("name", a))))
	elif not on and extras.worn_off(gun, b) > 0:
		note = "Takes off a used part: that goes in the bin"
	if note != "":
		var l := Look.label(note, UITheme.FONT_SM - 1, Look.LOCK)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(200.0, 0.0)
		v.add_child(l)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	v.add_child(row)
	var go := _small("ON" if on else ("PUT ON" if short.is_empty() else "PUT ON THE REST"), func() -> void:
		var n: int = extras.use_build(gun, b)
		Sfx.play_ui(&"ui_click", -8.0)
		UIManager.toast("%s is on the gun%s." % [b.name, "" if n == 0 else ", %d part%s missing" % [n, "" if n == 1 else "s"]], UIManager.ToastKind.GOOD if n == 0 else UIManager.ToastKind.INFO, 1.8)
		_sig = "", not on)
	go.name = "Use"
	go.disabled = on
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(go)
	var over := _small("SAVE OVER", func() -> void:
		extras.keep_build(gun, String(b.name), i)
		Sfx.play_ui(&"ui_click", -8.0)
		refresh())
	over.disabled = on
	row.add_child(over)
	row.add_child(_small("SURE?" if _sure == i else "X", func() -> void:
		if _sure == i:
			extras.drop_build(gun, i)
			_sure = -1
		else:
			_sure = i
		Sfx.play_ui(&"ui_click", -10.0)
		refresh(), false, 34.0))
	return panel
