extends Control
## Gun Attachments 0.37.0: the whole upgrade path in the gunsmith: every gun and attachment, what is unlocked, what is next, what
## it costs. Buying goes through the game's own unlock code on the host, like in the planner.

const Look := preload("res://mods/gun_attachments/ui_look.gd")
const COL := 212.0
const STEP := Vector2(40.0, 72.0)       # from one card to the next: the least and the most

var guard: Node                          # path_guard.gd
var mod: Object
var _lines: Lines
var _cards := {}
var _scroll: ScrollContainer
var _name: Label
var _text: Label
var _why: Label
var _button: Button
var _pick := ""
var _sure := ""
var _sure_t := 0.0
var _sig := ""
var _t := 0.0
var _step := 72.0                        # as much as lets the longest list show whole
var _card_h := 58.0
var _due: Array = []                     # [picture, item id] still to come


## The path itself: a line from card to card, lit as far as it is unlocked.
class Lines extends Control:
	var rows: Array = []                 # [from, to, lit]
	var heads: Array = []                # [x, width, share]

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for r: Array in rows:
			draw_line(r[0], r[1], Look.GOOD if r[2] else Color(1, 1, 1, 0.14), 4.0 if r[2] else 2.0)
			if r[2]:
				draw_line(r[0], r[1], Color(1, 1, 1, 0.5), 1.0)
		for h: Array in heads:           # a stripe under each path's name: how much of it is yours
			draw_rect(Rect2(h[0], 26.0, h[1], 3.0), Color(1, 1, 1, 0.10))
			draw_rect(Rect2(h[0], 26.0, h[1] * float(h[2]), 3.0), Look.GOOD if h[2] >= 1.0 else UITheme.ACCENT)


func _init() -> void:
	name = "Upgrades"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll = ScrollContainer.new()
	_scroll.name = "Path"
	_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scroll.offset_bottom = -116.0
	add_child(_scroll)
	_lines = Lines.new()
	_lines.name = "Board"
	_scroll.add_child(_lines)
	var foot := PanelContainer.new()
	foot.name = "Pick"
	foot.anchor_top = 1.0
	foot.anchor_right = 1.0
	foot.anchor_bottom = 1.0
	foot.offset_top = -104.0
	foot.add_theme_stylebox_override("panel", Look.panel(14.0))
	add_child(foot)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	foot.add_child(row)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(texts)
	_name = Look.label("", UITheme.FONT_LG, UITheme.TEXT, true)
	_text = Look.cut_short(Look.label("", UITheme.FONT_SM, UITheme.TEXT_DIM))
	_why = Look.cut_short(Look.label("", UITheme.FONT_SM, Look.LOCK))
	for l: Label in [_name, _text, _why]:
		texts.add_child(l)
	_button = Button.new()
	_button.name = "Buy"
	_button.focus_mode = Control.FOCUS_NONE
	_button.custom_minimum_size = Vector2(210.0, 48.0)
	_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Look.main_button(_button)
	_button.pressed.connect(_on_buy)
	row.add_child(_button)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_sure_t -= delta
	if _sure != "" and _sure_t <= 0.0:
		_sure = ""
		_sig = ""
	_t -= delta
	if _t <= 0.0:
		_t = 0.25
		refresh()
		for i in range(_due.size() - 1, -1, -1):
			var tex: Texture2D = mod.call(&"real_icon", _due[i][1])
			if tex != null and is_instance_valid(_due[i][0]):
				(_due[i][0] as TextureRect).texture = tex
				_due.remove_at(i)


func refresh() -> void:
	if guard == null:
		return
	var path: Array = guard.call(&"path")
	# the guns first, then the attachments, and the column that only resets things last
	var last_ones := path.filter(func(c: Dictionary) -> bool: return (c.perks as Array).all(func(r: Dictionary) -> bool: return String(r.get("action", "")) != ""))
	path = path.filter(func(c: Dictionary) -> bool: return not last_ones.has(c)) + last_ones
	var most := 1
	for col: Dictionary in path:
		most = maxi(most, (col.perks as Array).size())
	_step = floorf(clampf((_scroll.size.y - 54.0) / most, STEP.x, STEP.y))
	_card_h = _step - maxf(3.0, floorf(_step * (0.19 if _step > 66.0 else 0.09)))
	var states := {}
	var sig := [_pick, _sure, _step]
	for col: Dictionary in path:
		for row: Dictionary in col.perks:
			states[String(row.id)] = guard.call(&"state", row)
			sig.append([String(row.id), states[String(row.id)]])
	var now := var_to_str(sig)
	if now == _sig:
		return
	_sig = now
	if _pick == "" or not states.has(_pick):        # the first thing that can be bought, else the first that can't yet
		_pick = ""
		for want: String in ["open", "poor", "goal", "locked", "done"]:
			for id: String in states:
				if _pick == "" and states[id][0] == want:
					_pick = id
	for n: Node in _lines.get_children():
		_lines.remove_child(n)
		n.queue_free()
	_cards.clear()
	_due.clear()
	_lines.rows.clear()
	_lines.heads.clear()
	var x := 0.0
	var deep := 0.0
	for col: Dictionary in path:
		var done := 0
		for row: Dictionary in col.perks:
			done += 1 if states[String(row.id)][0] == "done" else 0
		var its_name := String(col.name)
		if (col.perks as Array).any(func(r: Dictionary) -> bool: return String(r.id).begins_with("weapon_")) and not its_name.to_upper().contains("GUN"):
			its_name += " GUNS"
		var head := Look.label(its_name, UITheme.FONT_MD, UITheme.TEXT, true)
		head.position = Vector2(x + 2.0, 0.0)
		_lines.add_child(head)
		var many := Look.label("%d / %d" % [done, col.perks.size()], UITheme.FONT_SM - 1, Look.GOOD if done == col.perks.size() else UITheme.TEXT_DIM)
		many.position = Vector2(x + COL - 52.0, 4.0)
		_lines.add_child(many)
		_lines.heads.append([x, COL, done / maxf(col.perks.size(), 1)])
		var y := 40.0
		var last := Vector2.INF
		for row: Dictionary in col.perks:
			var st: Array = states[String(row.id)]
			var b := _card(row, st)
			b.position = Vector2(x, y)
			_lines.add_child(b)
			_cards[String(row.id)] = b
			if String(row.get("action", "")) == "":
				if last != Vector2.INF:
					_lines.rows.append([last, Vector2(x + 24.0, y), st[0] == "done"])
				last = Vector2(x + 24.0, y + _card_h)
			y += _step
		deep = maxf(deep, y - _step + _card_h)
		x += COL + 14.0
	_lines.custom_minimum_size = Vector2(x, deep)
	_lines.queue_redraw()
	_show_pick(path, states)


func _card(row: Dictionary, st: Array) -> Button:
	var b := Button.new()
	b.name = "Perk_" + String(row.id)
	b.focus_mode = Control.FOCUS_NONE
	b.size = Vector2(COL, _card_h)
	b.custom_minimum_size = b.size
	Look.card(b, String(row.id) == _pick, 6.0)
	if String(row.id) != _pick and st[0] in ["done", "open"]:
		var tint := Look.GOOD if st[0] == "done" else UITheme.ACCENT
		b.add_theme_stylebox_override("normal", Look.plate(Color(0.09, 0.093, 0.105, 0.96).lerp(tint, 0.09), Color(tint, 0.55), 1, 6.0))
	var line := HBoxContainer.new()
	line.set_anchors_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 7.0
	line.offset_right = -8.0
	line.offset_bottom = -2.0
	line.add_theme_constant_override("separation", 9)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(line)
	var id := StringName(row.get("item", &""))
	var item := ItemDB.get_item(id) if id != &"" else null
	var well := Look.picture(minf(44.0, _card_h - 6.0), mod.call(&"real_icon", id) if item != null else null, true)
	if item == null:
		var sign_l := Look.label("!" if st[0] == "goal" else ("<" if String(row.get("action", "")) == "reset_paths" else "*"), 22, UITheme.ACCENT)
		sign_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sign_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		well.add_child(sign_l)
	line.add_child(well)
	if item != null and (well.get_node(^"Pic") as TextureRect).texture == null:
		_due.append([well.get_node(^"Pic"), id])      # its picture is still being drawn
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 0)
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(texts)
	texts.add_child(Look.cut_short(Look.label(String(row.get("name", row.id)), UITheme.FONT_SM + 1, UITheme.TEXT if st[0] != "locked" else UITheme.TEXT_DIM)))
	var says := {"done": ["UNLOCKED", Look.GOOD], "open": [_money(row), UITheme.ACCENT], "poor": [_money(row), Look.BAD],
		"locked": [_money(row) + "  LOCKED", UITheme.TEXT_MUTED], "goal": ["CRAFT THE KIT", Look.LOCK], "action": [st[1].to_upper() if st[1] == "On" else "SWITCH", UITheme.TEXT_DIM]}
	var s: Array = says[st[0]]
	texts.add_child(Look.cut_short(Look.label(s[0], UITheme.FONT_SM - 2, s[1])))
	line.modulate = Color(1, 1, 1, 0.6 if st[0] == "locked" else 1.0)
	b.pressed.connect(func() -> void:
		_pick = String(row.id)
		_sure = ""
		_sig = ""
		Sfx.play_ui(&"ui_click", -12.0)
		refresh())
	return b


static func _money(row: Dictionary) -> String:
	var price := 0 if bool(row.get("default", false)) else int(row.get("price", 0))
	return "Free" if price <= 0 else String(GameState.format_money(price))


func _show_pick(path: Array, states: Dictionary) -> void:
	_button.visible = false
	for col: Dictionary in path:
		for row: Dictionary in col.perks:
			if String(row.id) != _pick:
				continue
			var st: Array = states[_pick]
			_name.text = String(row.get("name", row.id)).to_upper()
			_text.text = String(row.get("blurb", ""))
			_why.text = "Unlocked." if st[0] == "done" else (st[1] if st[1] != "On" else "")
			_why.add_theme_color_override("font_color", Look.GOOD if st[0] == "done" else Look.LOCK)
			_button.visible = st[0] in ["open", "action"]
			var act := "UNLOCK  " + _money(row)
			if st[0] == "action":
				act = ("SWITCH OFF" if st[1] == "On" else "SWITCH ON") if String(row.action) == "toggle" else "RESET  " + _money(row)
			_button.text = "SURE? PRESS AGAIN" if _sure == _pick else act


func _on_buy() -> void:
	if _pick == "":
		return
	Sfx.play_ui(&"ui_click", -10.0)
	if _sure != _pick:
		_sure = _pick
		_sure_t = 3.0
	else:
		_sure = ""
		guard.call(&"buy", StringName(_pick))
	_sig = ""
	refresh()
