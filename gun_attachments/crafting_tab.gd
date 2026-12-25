extends ScrollContainer
## Gun Attachments v0.17: the inventory's Crafting tab (the third tab, next to Pockets and Character),
## as in the mockup jo approved. One card per "crafts" row of the shared "hood_mod_unlocks" list
## (main.gd craft_rows), under a heading for each group: the item's picture, its name, what it takes (each with its own picture
## and "have/need", red where the bag is short), the time, and a button: CRAFT, the time left while it is being made (with a bar
## along the card's foot), or LOCKED with its UPGRADES price. What can be made now has a coloured edge. The host does the
## crafting (main.gd request_craft). Only UI: no files are read or written here. 0.36.0: new look (ui_look.gd).

const Look := preload("res://mods/gun_attachments/ui_look.gd")
const ROW_ICON := 64.0
const BUTTON_SIZE := Vector2(84, 38)
const SHORT_COLOR := Look.BAD
const LOCK_COLOR := Look.LOCK
const REFRESH := 0.25

var ga: Node = null                      # main.gd
var _list: VBoxContainer
var _rows := {}                          # craft id -> the card's parts
var _ready_label: Label
var _serial := -1
var _count := -1
var _t := 0.0
var _title_set := false


func _ready() -> void:
	# v0.17.2: never wider than the sheet. With DISABLED a ScrollContainer asks for its content's full
	# width, which made the whole inventory sheet wider than its 408 px view (everything slid left).
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	custom_minimum_size = Vector2.ZERO
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 7)
	var room := MarginContainer.new()            # so the scroll bar isn't on the cards
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room.add_theme_constant_override("margin_right", 12)
	room.add_child(_list)
	add_child(room)
	visibility_changed.connect(_on_visibility)


func _process(delta: float) -> void:
	if not is_visible_in_tree() or ga == null or not is_instance_valid(ga):
		return
	var rows: Array = ga.call(&"craft_rows")
	var serial := int(ga.call(&"craft_serial"))
	if serial != _serial or rows.size() != _count:
		_serial = serial
		_count = rows.size()
		_build(rows)
		_t = 0.0
	_t -= delta
	var full := _t <= 0.0
	if full:
		_t = REFRESH
	_refresh(full)


func _on_visibility() -> void:
	# the window's title says "Crafting" while this page is up
	var win := _window()
	if win == null:
		return
	var title := win.get(&"sheet_title") as Label
	if title == null:
		return
	if is_visible_in_tree():
		title.text = "Crafting"
		_title_set = true
	elif _title_set:
		_title_set = false
		title.text = String(win.call(&"_tab_title")) if win.has_method(&"_tab_title") else "Inventory"


func _window() -> Node:
	var at := get_parent()
	while at != null:
		if "sheet_tabs" in at:
			return at
		at = at.get_parent()
	return null


func _build(rows: Array) -> void:
	for c: Node in _list.get_children():
		c.queue_free()
	_rows.clear()
	if rows.is_empty():
		var none := Label.new()
		none.text = "Nothing to craft yet."
		none.add_theme_font_size_override("font_size", UITheme.FONT_SM)
		none.modulate = UITheme.TEXT_DIM
		_list.add_child(none)
		return
	var head := PanelContainer.new()             # what can be made right now, at a glance
	head.add_theme_stylebox_override("panel", Look.plate(Look.LIT, Color(UITheme.ACCENT, 0.45), 1, 9.0, 4))
	_list.add_child(head)
	var line_up := HBoxContainer.new()
	line_up.add_theme_constant_override("separation", 9)
	head.add_child(line_up)
	var sign_g := Look.Glyph.new("parts", UITheme.ACCENT, 20.0)
	sign_g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line_up.add_child(sign_g)
	_ready_label = Look.cut_short(Look.label("", UITheme.FONT_SM, UITheme.TEXT))
	line_up.add_child(_ready_label)
	var group := "-"
	for r: Variant in rows:
		var row := r as Dictionary
		var id := String(row.get("id", ""))
		var item := ItemDB.get_item(StringName(row.get("item", &"")))
		if String(row.get("group", "")) != group:
			group = String(row.get("group", ""))
			_list.add_child(_heading(group if group != "" else "Other"))
		var panel := PanelContainer.new()
		panel.name = "Card_" + id.validate_node_name()
		_list.add_child(panel)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		panel.add_child(line)
		var icon := Look.picture(ROW_ICON, ga.call(&"real_icon", item.id) if item != null else null, true)
		_wait_icon(icon.get_node(^"Pic") as TextureRect, item)
		line.add_child(icon)
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		text.add_theme_constant_override("separation", 4)
		line.add_child(text)
		# v0.17.2: long names are cut with "...", never widen the sheet
		text.add_child(Look.cut_short(Look.label(String(row.get("name", item.display_name if item != null else id)), UITheme.FONT_SM + 2, UITheme.TEXT, true)))
		var needs := HFlowContainer.new()        # wraps instead of widening the sheet
		needs.add_theme_constant_override("h_separation", 5)
		needs.add_theme_constant_override("v_separation", 4)
		text.add_child(needs)
		var chips := {}
		for k: Variant in (row.get("inputs", {}) as Dictionary):
			chips[String(k)] = _chip(needs, String(k))
		var side := VBoxContainer.new()
		side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		side.add_theme_constant_override("separation", 3)
		line.add_child(side)
		var button := Button.new()
		button.custom_minimum_size = BUTTON_SIZE
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", UITheme.FONT_SM)
		button.pressed.connect(func() -> void:
			if ga != null and is_instance_valid(ga):
				ga.call(&"request_craft", id))
		side.add_child(button)
		var info := Look.label("", UITheme.FONT_SM - 2, UITheme.TEXT_MUTED)
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		side.add_child(info)
		var bar := Bar.new()
		panel.add_child(bar)
		_rows[id] = {"panel": panel, "icon": icon, "chips": chips, "info": info, "button": button, "row": row, "text": text,
			"bar": bar, "state": ""}


## How far the one being made is, along the foot of its card.
class Bar extends Control:
	var share := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func to(v: float) -> void:
		if not is_equal_approx(v, share):
			share = v
			queue_redraw()

	func _draw() -> void:
		if share > 0.0:
			draw_rect(Rect2(-8.0, -8.0, (size.x + 16.0) * share, size.y + 16.0), Color(UITheme.ACCENT, 0.13))
			draw_rect(Rect2(0.0, size.y + 3.0, size.x, 4.0), Color(1, 1, 1, 0.10))
			draw_rect(Rect2(0.0, size.y + 3.0, size.x * share, 4.0), UITheme.ACCENT)
			draw_circle(Vector2(size.x * share, size.y + 5.0), 4.0, Color.WHITE, true, -1.0, true)


func _heading(text: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.custom_minimum_size = Vector2(0.0, 24.0)
	row.add_child(Look.label(text.to_upper(), UITheme.FONT_SM - 1, UITheme.ACCENT))
	var line := ColorRect.new()
	line.color = Color(1, 1, 1, 0.10)
	line.custom_minimum_size = Vector2(0.0, 1.0)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(line)
	return row


## One thing it takes: its picture, "have/need" and its name.
# v0.37.0: an item without a picture of its own gets one drawn from its model: shown as soon as it is ready.
var _icons_due: Array = []


func _wait_icon(pic: TextureRect, item: ItemData) -> void:
	if item != null and pic.texture == null:
		_icons_due.append([pic, item.id])


func _late_icons() -> void:
	for i in range(_icons_due.size() - 1, -1, -1):
		var due: Array = _icons_due[i]
		var tex: Texture2D = ga.call(&"real_icon", due[1])
		if not is_instance_valid(due[0]):
			_icons_due.remove_at(i)
		elif tex != null:
			(due[0] as TextureRect).texture = tex
			_icons_due.remove_at(i)


func _chip(into: Control, id: String) -> Array:
	var it := ItemDB.get_item(StringName(id))
	var chip := PanelContainer.new()
	chip.mouse_filter = Control.MOUSE_FILTER_PASS
	into.add_child(chip)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(row)
	if it != null:
		var pic := TextureRect.new()
		pic.name = "Pic"
		pic.custom_minimum_size = Vector2(24.0, 24.0)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pic.texture = ga.call(&"real_icon", it.id)
		_wait_icon(pic, it)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(pic)
	var count := Look.label("", UITheme.FONT_SM - 1, UITheme.TEXT)
	row.add_child(count)
	row.add_child(Look.label(it.display_name if it != null else id, UITheme.FONT_SM - 2, UITheme.TEXT_DIM))
	return [chip, count]


func _refresh(full: bool) -> void:
	_late_icons()
	var me: Node = UIManager.local_player if "local_player" in UIManager else null
	var inv: Variant = me.get(&"inventory") if me != null and is_instance_valid(me) else null
	var prog: Array = ga.call(&"craft_progress")
	var busy := not prog.is_empty()
	var can := 0
	for id: String in _rows:
		var w: Dictionary = _rows[id]
		var row: Dictionary = w.row
		var button := w.button as Button
		if busy and String(prog[0]) == id:
			_look(w, "making")
			button.disabled = true
			button.text = "%.1f s" % float(prog[2])
			(w.info as Label).text = "making it"
			(w.bar as Bar).to(maxf(float(prog[1]), 0.01))
			continue
		(w.bar as Bar).to(0.0)
		if not full:
			continue
		var lock: Dictionary = ga.call(&"craft_lock", row)
		var price := _money(int(lock.get("price", 0)))
		var locked := bool(lock.get("locked", false))
		var short: PackedStringArray = []
		var inputs: Dictionary = row.get("inputs", {})
		for k: Variant in inputs:
			var need := int(inputs[k])
			var have := int(inv.call(&"count_of", StringName(String(k)))) if inv != null else 0
			var chip: Array = w.chips[String(k)]
			(chip[1] as Label).text = "%d/%d" % [have, need]
			var lacks := have < need
			if lacks:
				var it := ItemDB.get_item(StringName(String(k)))
				short.append("%d more %s" % [need - have, it.display_name if it != null else String(k)])
			if chip.size() < 3 or chip[2] != lacks:
				chip.resize(3)
				chip[2] = lacks
				var tint := SHORT_COLOR if lacks else Look.GOOD
				var s := Look.plate(Color(tint, 0.10), Color(tint, 0.40), 1, 2.0, 0, 5)
				s.content_margin_left = 6.0
				s.content_margin_right = 7.0
				(chip[0] as PanelContainer).add_theme_stylebox_override("panel", s)
				(chip[1] as Label).add_theme_color_override("font_color", tint)
		(w.info as Label).text = "%s s" % _secs(float(row.get("time", 2.0))) if not locked else "in UPGRADES"
		if locked:
			_look(w, "locked")
			button.disabled = true
			button.text = "LOCKED\n$%s" % price          # v0.17.2: short, so it fits the button
			button.tooltip_text = "Unlock it in UPGRADES for $%s" % price
		else:
			_look(w, "short" if not short.is_empty() else "ready")
			button.text = "CRAFT"
			button.tooltip_text = "" if short.is_empty() else "You need " + ", ".join(short)
			button.disabled = busy or not short.is_empty() or inv == null
			if short.is_empty():
				can += 1
	if full and _ready_label != null and is_instance_valid(_ready_label):
		_ready_label.text = "Making one now" if busy else ("You can make %d of %d now" % [can, _rows.size()] if can > 0 else "Not enough in your bag for any of these yet")


## The card's colours: "ready", "short" (of something), "locked" or "making".
func _look(w: Dictionary, state: String) -> void:
	if w.state == state:
		return
	w.state = state
	var lit := state == "ready" or state == "making"
	(w.panel as PanelContainer).add_theme_stylebox_override("panel", Look.plate(Look.LIT, Color(UITheme.ACCENT, 0.7),
		1, 8.0, 4) if lit else Look.plate(Color(0.085, 0.088, 0.10, 0.96), Color(1, 1, 1, 0.10), 1, 8.0))
	var dim := Color(1, 1, 1, 0.5 if state == "locked" else 1.0)
	(w.icon as Control).modulate = dim
	(w.text as Control).modulate = dim
	var b := w.button as Button
	Look.card(b, false, 4.0)
	b.add_theme_font_size_override("font_size", UITheme.FONT_SM - (2 if state == "locked" else 0))
	b.add_theme_color_override("font_disabled_color", LOCK_COLOR if state == "locked" else (UITheme.ACCENT if state == "making" else UITheme.TEXT_MUTED))
	if state == "ready":                # the one to press
		Look.main_button(b)


func _secs(t: float) -> String:
	return str(int(t)) if is_equal_approx(t, roundf(t)) else "%.1f" % t


func _money(n: int) -> String:
	var s := str(n)
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out
