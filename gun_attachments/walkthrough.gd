extends Node
## Gun Attachments 0.38.0: how attachments work, shown once per player (player_file.gd keeps that, in every save). With your first gun
## in hand a card says which key opens the gunsmith; the first time it opens, a short tour points at its parts (Skip ends it); back in
## the game a last card names the other keys. "HOW IT WORKS" in the gunsmith plays the tour again. Only UI: nothing here changes a gun.

const Look := preload("res://mods/gun_attachments/ui_look.gd")
const CARD_SECS := 14.0
const CARD_TIMES := 3                    # drawn this often without opening it: the card leaves you alone
const STEPS := [
	["_slots_panel", "SLOTS", "Every box is a place on your gun. Click one to see what fits there. The dots on the gun do the same."],
	["_options_panel", "PARTS", "Click a part you own to fit it. Right-click its slot to take it off again."],
	["_card", "WHAT IT DOES", "Point at a part and this shows what changes and how to get it. Unlock parts under UPGRADES, then buy or craft them."],
	["_stats_panel", "YOUR GUN'S STATS", "How the gun is with everything on it. Green is better, red is worse."],
	["pages", "MORE TO DO", "Skins, saved builds, a shooting range to try your gun, and every upgrade."],
]

var mod: Node
var keys: Array = [KEY_U, KEY_L, KEY_V]   # gunsmith, laser, zoom: main.gd's
var file: RefCounted                      # player_file.gd: "seen"
var _layer: CanvasLayer = null
var _card: PanelContainer = null
var _left := 0.0
var _wait := 0.0
var _gun := &""
var _times := 0
var _was_open := false
var _after := false


func _process(delta: float) -> void:
	if _card != null:
		_left -= delta
		var free := UIManager.gameplay_has_focus()
		_card.visible = free
		_card.modulate.a = clampf(minf(_left / 0.4, (CARD_SECS - _left) / 0.3), 0.0, 1.0)
		if _left <= 0.0:
			_drop()
	_wait -= delta
	if _wait > 0.0 or mod == null or file == null:
		return
	_wait = 0.25
	var win: Variant = mod.get(&"_window")
	var open := is_instance_valid(win) and bool((win as Object).get(&"is_open"))
	if open:
		if not _was_open:
			_drop()
			if not file.seen.has("tour") and StringName((win as Object).get(&"_gun")) != &"" and String((win as Object).get(&"page")) == "parts":
				play(win as Control)
				_after = true
		_was_open = true
		return
	_was_open = false
	if not UIManager.gameplay_has_focus():
		return
	var gun: ItemData = mod.call(&"_drawn_gun", mod.call(&"local_player"))
	var id := gun.id if gun != null else &""
	if _after and id != &"":
		_after = false
		_say("YOU'RE SET", [[_name(_look_key()), "looks your gun over"], [_name(keys[1]), "laser or light on and off"], [_name(keys[2]), "scope zoom"]])
	elif id != _gun and id != &"" and not file.seen.has("tour") and _times < CARD_TIMES and bool(mod.call(&"has_gunsmith", id)):
		_times += 1
		_say("THIS GUN TAKES ATTACHMENTS", [[_name(keys[0]), "opens the gunsmith: sights, lasers, magazines and more"]])
	_gun = id


func _look_key() -> Key:
	var look: Variant = mod.get(&"inspect")
	return (look as Object).get(&"key") if is_instance_valid(look) else KEY_NONE


static func _name(key: Key) -> String:
	return OS.get_keycode_string(key) if key != KEY_NONE else ""


func _drop() -> void:
	if _card != null:
		_card.queue_free()
	_card = null


# A card at the top of the screen: a title, and a line for each key.
func _say(title: String, lines: Array) -> void:
	_drop()
	if _layer == null:
		_layer = CanvasLayer.new()
		_layer.layer = 5
		add_child(_layer)
	_card = PanelContainer.new()
	_card.theme = UITheme.get_theme()
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_theme_stylebox_override("panel", Look.panel(16.0))
	_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_card.offset_top = 84.0
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_card.add_child(v)
	v.add_child(Look.label(title, 24, UITheme.ACCENT, true))
	for line: Array in lines:
		if String(line[0]) == "":
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row.add_child(Look.tag(line[0], UITheme.ACCENT, true))
		row.add_child(Look.label(line[1], UITheme.FONT_MD, UITheme.TEXT))
		v.add_child(row)
	_layer.add_child(_card)
	_left = CARD_SECS
	_card.modulate.a = 0.0


## The tour of the gunsmith, on top of it.
func play(win: Control) -> void:
	var face := win.get(&"_face") as Control
	if face == null or face.get_node_or_null(^"Tour") != null:
		return
	if not file.seen.has("tour"):
		file.seen["tour"] = true
		file.call(&"touch")
	var tour := Tour.new()
	tour.name = "Tour"
	tour.win = win
	face.add_child(tour)


class Tour extends Control:
	var win: Control
	var at := 0
	var _box: PanelContainer
	var _title: Label
	var _text: Label
	var _count: Label
	var _next: Button
	var _hole := Rect2()
	var _t := 0.0


	func _init() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_STOP


	func _enter_tree() -> void:
		if _box != null:
			return
		_box = PanelContainer.new()
		_box.add_theme_stylebox_override("panel", Look.panel(18.0))
		_box.custom_minimum_size = Vector2(360.0, 0.0)
		add_child(_box)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 10)
		_box.add_child(v)
		_title = Look.label("", 26, UITheme.ACCENT, true)
		v.add_child(_title)
		_text = Look.label("", UITheme.FONT_MD, UITheme.TEXT)
		_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_text.custom_minimum_size = Vector2(324.0, 72.0)
		v.add_child(_text)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		v.add_child(row)
		_count = Look.label("", UITheme.FONT_SM, UITheme.TEXT_DIM)
		_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(_count)
		var skip := Button.new()
		skip.name = "Skip"
		skip.text = "SKIP"
		Look.card(skip, false, 6.0)
		skip.pressed.connect(queue_free)
		_next = Button.new()
		_next.name = "Next"
		Look.main_button(_next, 6.0)
		_next.pressed.connect(step)
		for b: Button in [skip, _next]:
			b.focus_mode = Control.FOCUS_NONE
			b.custom_minimum_size = Vector2(92.0, 34.0)
			row.add_child(b)
		_show()


	func step() -> void:
		Sfx.play_ui(&"ui_click", -12.0)
		at += 1
		if at >= STEPS.size():
			queue_free()
		else:
			_show()


	func _show() -> void:
		_title.text = STEPS[at][1]
		_text.text = STEPS[at][2]
		_count.text = "%d / %d" % [at + 1, STEPS.size()]
		_next.text = "GOT IT" if at == STEPS.size() - 1 else "NEXT"


	func _target() -> Rect2:
		var what: String = STEPS[at][0]
		var back := get_global_transform().affine_inverse()
		if what == "pages":
			var all := Rect2()
			for b: Control in (win.get(&"_page_tabs") as Dictionary).values():
				var r := back * b.get_global_rect()
				all = r if all.size == Vector2.ZERO else all.merge(r)
			return all
		var c := win.get(StringName(what)) as Control
		return back * c.get_global_rect() if c != null and c.is_visible_in_tree() else Rect2(size * 0.5, Vector2.ZERO)


	func _process(delta: float) -> void:
		if at >= STEPS.size() or not is_instance_valid(win) or not bool(win.get(&"is_open")) or String(win.get(&"page")) != "parts":
			queue_free()
			return
		_t += delta
		var to := _target().grow(6.0)
		var k := minf(1.0, delta * 12.0)
		_hole = to if _hole.size == Vector2.ZERO else Rect2(_hole.position.lerp(to.position, k), _hole.size.lerp(to.size, k))
		# beside what it is about, on the side with the most room
		var b := _box.size
		var room := {"right": size.x - to.end.x, "left": to.position.x, "below": size.y - to.end.y, "above": to.position.y}
		var p := Vector2.ZERO
		if maxf(room.right, room.left) > b.x + 40.0:
			p = Vector2(to.end.x + 22.0 if room.right >= room.left else to.position.x - b.x - 22.0, to.get_center().y - b.y * 0.5)
		else:
			p = Vector2(to.get_center().x - b.x * 0.5, to.end.y + 22.0 if room.below >= room.above else to.position.y - b.y - 22.0)
		_box.position = p.clamp(Vector2(16.0, 16.0), (size - b - Vector2(16.0, 16.0)).max(Vector2(16.0, 16.0)))
		queue_redraw()


	func _draw() -> void:
		var dark := Color(0.0, 0.0, 0.0, 0.66)
		var h := _hole
		draw_rect(Rect2(0.0, 0.0, size.x, h.position.y), dark)
		draw_rect(Rect2(0.0, h.end.y, size.x, maxf(0.0, size.y - h.end.y)), dark)
		draw_rect(Rect2(0.0, h.position.y, h.position.x, h.size.y), dark)
		draw_rect(Rect2(h.end.x, h.position.y, maxf(0.0, size.x - h.end.x), h.size.y), dark)
		draw_rect(h, Color(UITheme.ACCENT, 0.65 + 0.35 * sin(_t * 5.0)), false, 2.0)
