extends Node
## Gun Attachments v0.17: key hints for what is fitted on the gun in hand ("[L] Laser off",
## "[V] Zoom in"), the same way as the AR-15's zoom hint: one row each in the game's own key-hint
## list, just above its Shoot hint (and above the AR-15's or DKS-501's own zoom hint when that one
## is showing), made with the game's chip (InputHints.make_chip). The game rebuilds that list now and
## then, so the rows are put back each time. If the Shoot hint can't be found they are drawn on their
## own at the bottom left. Only UI: nothing here reads or writes files.

const SHOOT_WORDS := ["shoot", "fire", "use / fire"]
const OTHER_ROWS := ["AR15ZoomHint", "SniperZoomHint"]   # the bundled guns' own hint rows
const FALLBACK_POS := Vector2(24.0, 170.0)               # px from the bottom-left (above the guns' own)
const HINTS_SCRIPT := "res://scripts/ui/input_hints.gd"

var log_fn := Callable()                 # main.gd's _log

var _want: Array = []                    # [{"key": Key, "text": String}] wanted this frame
var _sig := ""                           # the keys of the rows that are built
var _rows: Array = []           # our rows in the game's list
var _labels: Array = []                  # the text label of each row (or null)
var _layer: CanvasLayer = null           # the fallback, if the Shoot hint can't be found
var _layer_labels: Array = []
var _shoot: Label = null
var _scan_t := 0.0
var _misses := 0                        # looks in a row that found no Shoot hint (backs off)
var _missing_t := 0.0
var _warned := false
var _chip_fn := Callable()
var _chip_checked := false


# The rows to show now: [{"key": Key, "text": String}, ...], top to bottom. Empty: none.
func set_rows(rows: Array) -> void:
	_want = rows


func _exit_tree() -> void:
	_drop()


func _process(delta: float) -> void:
	if _want.is_empty():
		_drop()
		_scan_t = 0.0
		_misses = 0
		return
	var keys: PackedStringArray = []
	for w: Variant in _want:
		keys.append(str(int((w as Dictionary).get("key", 0))))
	var sig := ",".join(keys)
	if sig != _sig:
		_drop()
		_sig = sig
	if _shoot_ok():
		_scan_t = 0.0
		_misses = 0
	else:
		_shoot = null
		_scan_t -= delta
		if _scan_t <= 0.0:
			# Searching the UI is costly: quick at first, then every 2 s (the game's hints may be off).
			_scan_t = 0.25 if _misses < 8 else 2.0
			_shoot = _find_shoot()
			_misses = 0 if _shoot != null else _misses + 1
	var row := _shoot_row()
	if row != null:
		_missing_t = 0.0
		_free_layer()
		_place(row)
	else:
		_free_rows()
		_missing_t += delta
		if _missing_t >= 1.0:              # a short grace: the game's hints can appear a moment late
			_fallback()
	_sync_text()


func _is_shoot(text: String) -> bool:
	return SHOOT_WORDS.has(text.strip_edges().to_lower())


func _shoot_ok() -> bool:
	return _shoot != null and is_instance_valid(_shoot) and _shoot.is_inside_tree() \
			and not _shoot.is_queued_for_deletion() and _is_shoot(_shoot.text)


# Looks only in the game's key-hint boxes and its UI layer, never the 3D world.
func _find_shoot() -> Label:
	var places: Array[Node] = []
	for box: Node in get_tree().get_nodes_in_group(&"input_hints_box"):
		places.append(box)
	var ui := get_tree().root.get_node_or_null(^"Boot/UILayer")
	if ui != null:
		places.append(ui)
	for place: Node in places:
		for node: Node in place.find_children("*", "Label", true, false):
			var label := node as Label
			if label != null and not _labels.has(label) and label.is_visible_in_tree() and _is_shoot(label.text):
				return label
	return null


# The Shoot hint's row: its nearest ancestor (up to 5 levels) that is an item of a vertical list.
func _shoot_row() -> Control:
	if not _shoot_ok():
		return null
	var node: Node = _shoot
	for _i in 5:
		var parent := node.get_parent()
		if parent == null:
			return null
		if parent is VBoxContainer and node is Control:
			return node as Control
		node = parent
	return null


func _place(shoot_row: Control) -> void:
	var box := shoot_row.get_parent()
	for r: Variant in _rows:
		if not is_instance_valid(r) or (r as Control).is_queued_for_deletion() or (r as Control).get_parent() != box:
			_free_rows()
			break
	if _rows.is_empty():
		for w: Variant in _want:
			var line := HBoxContainer.new()
			line.name = "GAKeyHint"
			line.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if shoot_row is BoxContainer:
				line.alignment = (shoot_row as BoxContainer).alignment
			var made := _chip(w as Dictionary)
			line.add_child(made[0] as Control)
			box.add_child(line)
			_rows.append(line)
			_labels.append(made[1])
	# under ours: the gun's own zoom hint if it sits right above the Shoot hint, otherwise Shoot
	var target: Control = shoot_row
	var i := shoot_row.get_index()
	if i > 0:
		var above := box.get_child(i - 1)
		if above is Control and not _rows.has(above) and OTHER_ROWS.has(String(above.name)):
			target = above as Control
	var next: Control = target
	for k in range(_rows.size() - 1, -1, -1):
		var r: Control = _rows[k]
		var at := next.get_index()
		if r.get_index() != at - 1:
			box.move_child(r, at - 1 if r.get_index() < at else at)
		r.visible = shoot_row.visible
		next = r


func _fallback() -> void:
	if _layer == null or not is_instance_valid(_layer):
		if not _warned:
			_warned = true
			if log_fn.is_valid():
				log_fn.call("key hints: the game's Shoot hint wasn't found, so they are drawn at the bottom left")
		_layer = CanvasLayer.new()
		_layer.name = "GAKeyHintLayer"
		_layer.layer = 5
		add_child(_layer)
		var anchor := VBoxContainer.new()
		anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
		anchor.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		anchor.grow_vertical = Control.GROW_DIRECTION_BEGIN
		anchor.offset_left = FALLBACK_POS.x
		anchor.offset_right = FALLBACK_POS.x
		anchor.offset_top = -FALLBACK_POS.y
		anchor.offset_bottom = -FALLBACK_POS.y
		_layer.add_child(anchor)
		_layer_labels.clear()
		for w: Variant in _want:
			var made := _chip(w as Dictionary)
			anchor.add_child(made[0] as Control)
			_layer_labels.append(made[1])
	var ui := get_tree().root.get_node_or_null(^"UIManager")
	var on := true
	if ui != null and ui.has_method(&"is_hud_visible"):
		on = bool(ui.call(&"is_hud_visible"))
	if on and ui != null and ui.has_method(&"gameplay_has_focus"):
		on = bool(ui.call(&"gameplay_has_focus"))
	_layer.visible = on


# [chip, its text label or null]: the game's own chip when it has one, otherwise a look-alike.
func _chip(w: Dictionary) -> Array:
	var text := String(w.get("text", ""))
	var key := OS.get_keycode_string(w.get("key", KEY_NONE))
	var chip: Control = null
	if not _chip_checked:
		_chip_checked = true
		if ResourceLoader.exists(HINTS_SCRIPT):
			var hints := load(HINTS_SCRIPT) as Script
			if hints != null:
				for m: Dictionary in hints.get_script_method_list():
					if String(m.get("name", "")) == "make_chip":
						_chip_fn = Callable(hints, &"make_chip")
	if _chip_fn.is_valid():
		chip = _chip_fn.call(key, text) as Control
	if chip == null:
		chip = _plain_chip(key, text)
	var label: Label = null
	for node: Node in chip.find_children("*", "Label", true, false):
		if (node as Label).text == text:
			label = node as Label
	return [chip, label]


func _plain_chip(key: String, text: String) -> Control:
	var chip := PanelContainer.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.05, 0.06, 0.55)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 6
	sb.content_margin_right = 10
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	chip.add_theme_stylebox_override("panel", sb)
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation", 8)
	chip.add_child(line)
	var cap := Label.new()
	cap.text = " %s " % key
	var cap_sb := StyleBoxFlat.new()
	cap_sb.bg_color = Color(0.2, 0.2, 0.23, 0.9)
	cap_sb.set_corner_radius_all(4)
	cap.add_theme_stylebox_override("normal", cap_sb)
	line.add_child(cap)
	var label := Label.new()
	label.text = text
	line.add_child(label)
	return chip


func _sync_text() -> void:
	for lists: Array in [_labels, _layer_labels]:
		for k in mini(lists.size(), _want.size()):
			var label: Variant = lists[k]
			if label is Label and is_instance_valid(label):
				var text := String((_want[k] as Dictionary).get("text", ""))
				if (label as Label).text != text:
					(label as Label).text = text


func _free_rows() -> void:
	for r: Variant in _rows:
		if is_instance_valid(r):
			var c := r as Control
			if c.get_parent() != null:
				c.get_parent().remove_child(c)
			c.queue_free()
	_rows.clear()
	_labels.clear()


func _free_layer() -> void:
	if _layer != null and is_instance_valid(_layer):
		_layer.queue_free()
	_layer = null
	_layer_labels.clear()


func _drop() -> void:
	_free_rows()
	_free_layer()
	_missing_t = 0.0
	_sig = ""
