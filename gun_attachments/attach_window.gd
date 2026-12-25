extends JuicyWindow
## Gun Attachments: the gunsmith screen (U with a gun in hand).
## 0.36.0, new layout: the gun's slots down the left, the gun in the middle with a marker on it for each slot (drag to turn it,
## wheel to zoom), its stats under it, and on the right what fits the chosen slot with what each part does to the gun. Click a
## slot or its marker to see what fits; click an attachment to fit it (it leaves your bag and goes on the gun), click the fitted
## one or right-click the slot to take it off (back to your bag). The host does the fitting, so the screen shows the result a
## moment later.

const Look := preload("res://mods/gun_attachments/ui_look.gd")
const REFRESH_SECONDS := 0.25
const SLOT_ORDER := ["muzzle", "laser", "optic", "magazine", "grip", "tape", "stock", "switch", "peq"]
const HOLDERS := {"muzzle": "GAMuzzle", "laser": "GALaser", "optic": "GAOptic", "magazine": "GAMag", "grip": "GAGrip", "stock": "GAStock"}
const LEFT := 268.0                      # width of the slot column
const RIGHT := 352.0                     # width of the attachment column
const EDGE := 40.0
const TOP := 146.0
const PAGES := {"parts": "PARTS", "skins": "SKINS", "builds": "BUILDS", "range": "RANGE", "upgrades": "UPGRADES"}
const FOOT := 52.0
const STATS := 142.0
const RS_ONLY := ["switch", "peq"]      # slots only Reshape's guns have: hidden when nothing goes there
const DEFAULT_YAW := -0.22

const SkinsPage := preload("res://mods/gun_attachments/skins_page.gd")
const RangePage := preload("res://mods/gun_attachments/gun_range.gd")
const UpgradesPage := preload("res://mods/gun_attachments/upgrades_page.gd")

var page := "parts"                     # v0.37.0: which of PAGES is shown
var _page_tabs := {}
var _list_page: SkinsPage
var _range: RangePage
var _upgrades: UpgradesPage
var _slots_panel: Control
var _options_panel: Control
var _stats_panel: Control
var _hints: Dictionary = {}

var mod: Object = null                  # main.gd, set when the window is made
var _gun: StringName = &""
var _slot := "muzzle"                   # the slot whose options are shown
var _hover := ""                        # attachment under the mouse
var _shown := ""                        # what the boxes show, to rebuild only on change
var _wait := 0.0
var _yaw := DEFAULT_YAW

var _root: Control
var _face: Control
var _light: Control
var _box: Control
var _k := 1.0                            # how much bigger than laid out
var _pts := PackedVector3Array()         # points on the bare gun
var _title: Label
var _tiles := {}                        # slot -> {button, icon, name, value, left}
var _options_title: Label
var _options: GridContainer
var _options_sign: Look.Glyph
var _options_count: Label
var _colors: HBoxContainer               # the fitted laser's colours
var _card: HBoxContainer                 # the part looked at: picture, name, what it does
var _card_pic: TextureRect
var _card_name: Label
var _card_rows: Array = []               # [box, name, DeltaBar, number]
var _look := ""                          # the part in the card: stays after the mouse has left it
var _glows := {}
var _blurb: Label
var _how: Label
var _count: Label
var _help: Button
var _bars: Array = []                   # [name label, StatBar, number label, change label, box]
var _pips: HBoxContainer
var _pins: Pins
var _back: Look.Back
var _table: Look.Table
var _had := {}                           # slot -> what was on it, to flash when that changes
var _spin := 0.0                         # the gun turns in when a page opens
var _copy: Node3D = null                # see _probe
var _probing: Array = []
var _spots := {}                        # slot -> where it is on the bare gun (in the gun's own space)
var _pressed_at := Vector2.INF          # where the mouse went down on the picture (a click, unless it is dragged)
var _tilt := 0.0
var _zoom := 1.0
var _span := 1.0                        # the camera size that just fits the gun
var _view: SubViewport
var _pivot: Node3D
var _camera: Camera3D
var _gun_node: Node3D
var _framed := ""
var _rs_sig := ""                       # v0.19.1: the Reshape parts the picture was built with


## One stat: white up to the lower value, green where the attachments add, red where they take away.
class StatBar extends Control:
	const BITS := 24
	var base := 0.0
	var now := 0.0
	var _base := 0.0                    # what is drawn: runs after the real one
	var _now := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(60.0, 8.0)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func show_values(from: float, to: float) -> void:
		if is_equal_approx(from, base) and is_equal_approx(to, now):
			return
		base = from
		now = to
		set_process(true)

	func _process(delta: float) -> void:
		var by := minf(1.0, delta * 11.0)
		_base = lerpf(_base, base, by)
		_now = lerpf(_now, now, by)
		if absf(_base - base) + absf(_now - now) < 0.002:
			_base = base
			_now = now
			set_process(false)
		queue_redraw()

	func _draw() -> void:
		var one := size.x / BITS
		var low := minf(_base, _now)
		var high := maxf(_base, _now)
		for i in BITS:                  # small slanted blocks; the last one of each colour is cut where the value is
			var a := float(i) / BITS
			_bit(i, one, 1.0, Color(1, 1, 1, 0.075))
			if low > a:
				_bit(i, one, minf((low - a) * BITS, 1.0), Color(0.93, 0.91, 0.86))
			if high > a and high - low > 0.002 and low < a + 1.0 / BITS:
				_bit(i, one, minf((high - a) * BITS, 1.0), Look.GOOD if _now > _base else Look.BAD, maxf((low - a) * BITS, 0.0))

	func _bit(i: int, one: float, share: float, color: Color, from: float = 0.0) -> void:
		var x := i * one + from * (one - 2.0)
		var w := (share - from) * (one - 2.0)
		if w > 0.3:
			draw_colored_polygon(PackedVector2Array([Vector2(x + 1.6, 0.0), Vector2(x + w + 1.6, 0.0), Vector2(x + w, size.y), Vector2(x, size.y)]), color)


## What a part changes in one stat: from the middle to the right (more, green) or to the left (less, red).
class DeltaBar extends Control:
	var by := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(40.0, 6.0)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func show_by(points: int) -> void:
		by = clampf(points / 40.0, -1.0, 1.0)
		if points != 0 and absf(by) < 0.08:
			by = 0.08 * signf(by)
		queue_redraw()

	func _draw() -> void:
		var mid := size.x * 0.5
		draw_rect(Rect2(0.0, size.y * 0.5 - 1.0, size.x, 2.0), Color(1, 1, 1, 0.09))
		var w := absf(by) * mid
		draw_rect(Rect2(mid if by > 0.0 else mid - w, 0.0, w, size.y), Look.GOOD if by > 0.0 else Look.BAD)
		draw_rect(Rect2(mid - 1.0, -2.0, 2.0, size.y + 4.0), Color(1, 1, 1, 0.45))


## A small padlock.
class Lock extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(12.0, 14.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_arc(Vector2(6.0, 5.5), 3.4, PI, TAU, 12, Look.LOCK, 1.7, true)
		draw_rect(Rect2(1.0, 6.0, 10.0, 7.5), Look.LOCK)
		draw_rect(Rect2(5.2, 8.2, 1.6, 3.0), Look.INK)


## The markers on the gun: a dot per slot (filled when something is fitted), the chosen one with its name on a line.
class Pins extends Control:
	var at := {}                        # slot -> {pos, on, fitted, name, hover}
	var flash := {}                     # slot -> 1 .. 0 after something was put on or taken off there
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		for slot: String in flash.keys():
			flash[slot] -= delta * 1.7
			if flash[slot] <= 0.0:
				flash.erase(slot)

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var font := get_theme_default_font()
		for slot: String in at:
			var p: Dictionary = at[slot]
			var q: Vector2 = p.pos
			var big: bool = p.on or p.hover
			var c := UITheme.ACCENT if big or p.fitted else Color(1, 1, 1, 0.75)
			draw_circle(q, 9.0 if big else 6.5, Color(0.02, 0.02, 0.025, 0.8), true, -1.0, true)
			draw_arc(q, 8.0 if big else 5.5, 0.0, TAU, 28, c, 1.8 if big else 1.3, true)
			if p.fitted:
				draw_circle(q, 4.0 if big else 2.6, c, true, -1.0, true)
			if p.on:                    # a slow ripple round the chosen one
				var r := fposmod(_t * 0.7, 1.0)
				draw_arc(q, 9.0 + r * 13.0, 0.0, TAU, 32, Color(c, (1.0 - r) * 0.5), 1.4, true)
			if flash.has(slot):
				var f: float = flash[slot]
				draw_arc(q, 10.0 + (1.0 - f) * 46.0, 0.0, TAU, 40, Color(UITheme.ACCENT.lightened(0.3), f), 3.0 * f + 0.6, true)
				for i in 8:
					var d := Vector2.from_angle(TAU * i / 8.0 + 0.3)
					draw_line(q + d * (14.0 + (1.0 - f) * 34.0), q + d * (18.0 + (1.0 - f) * 50.0), Color(UITheme.ACCENT, f), 1.8, true)
			if not big:
				continue
			var text := String(p.name)
			var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UITheme.FONT_SM).x + 16.0
			var up := -1.0 if q.y < size.y * 0.5 else 1.0
			var knee := q + Vector2(20.0, 30.0 * up)
			var tag := Rect2(knee.x, knee.y - 12.0, wide, 24.0)
			if tag.end.x > size.x - 4.0:
				knee.x = q.x - 20.0
				tag.position.x = knee.x - wide
			tag.position.y = clampf(tag.position.y, 2.0, maxf(size.y - 26.0, 2.0))
			knee.y = tag.position.y + 12.0
			draw_line(q + (knee - q).normalized() * 9.0, knee, UITheme.ACCENT, 1.4, true)
			draw_rect(tag, Color(0.03, 0.03, 0.035, 0.92))
			draw_rect(tag, UITheme.ACCENT, false, 1.0)
			draw_string(font, tag.position + Vector2(8.0, 17.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, UITheme.FONT_SM, Color.WHITE)


func _init() -> void:
	name = "GunAttachmentsWindow"
	window_id = &"ga_gunsmith"         # 0.17.3: Reshape Arms names its T window "gun_attachments" too
	pauses_game = false
	closable = true
	exclusive = true
	blocks_gameplay = true
	dither_background = false
	panel_path = ^"Root"
	theme = UITheme.get_theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var backdrop := ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.color = Color(0.022, 0.024, 0.030, 0.98)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)
	_back = Look.Back.new()
	if ResourceLoader.exists(UITheme.FONT_TITLE_PATH):
		_back.font = load(UITheme.FONT_TITLE_PATH) as Font
	add_child(_back)

	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_face = Control.new()               # everything but the picture: drawn bigger on a big screen (_fit_screen)
	_face.name = "Face"
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_face)
	_build_preview()
	_build_header()
	_build_slots()
	_build_options()
	_build_stats()
	_build_hints()
	_build_pages()
	resized.connect(_fit_screen)


# The same look on every screen: laid out for about 1200 x 760 and scaled up from there. The picture of the gun isn't
# scaled but made bigger, so it stays sharp.
func _fit_screen() -> void:
	if size.x < 1.0 or size.y < 1.0:
		return
	_k = clampf(minf(size.y / 760.0, size.x / 1200.0), 1.0, 3.0)
	_face.scale = Vector2(_k, _k)
	_face.position = Vector2.ZERO
	_face.size = size / _k
	for c: Control in [_light, _table, _box]:
		_place(c, [0.0, 0.0, 1.0, 1.0], [(EDGE + (LEFT + 16.0 if page == "parts" else 0.0)) * _k, TOP * _k, -(EDGE + RIGHT + 16.0) * _k, -(FOOT + STATS + 12.0) * _k])


## Pins a control to the screen's edges: `at` the four anchors, `off` the pixels from them (left, top, right, bottom).
func _place(control: Control, at: Array, off: Array) -> void:
	control.anchor_left = at[0]
	control.anchor_top = at[1]
	control.anchor_right = at[2]
	control.anchor_bottom = at[3]
	control.offset_left = off[0]
	control.offset_top = off[1]
	control.offset_right = off[2]
	control.offset_bottom = off[3]


func _build_header() -> void:
	var small := Look.label("GUNSMITH", UITheme.FONT_SM, UITheme.ACCENT)
	small.position = Vector2(EDGE + 2.0, 20.0)
	_face.add_child(small)
	_title = Look.label("", 40, UITheme.TEXT, true)
	_title.name = "Title"
	_title.position = Vector2(EDGE, 29.0)
	_face.add_child(_title)
	var line := ColorRect.new()
	line.color = Color(1, 1, 1, 0.10)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(line, [0.0, 0.0, 1.0, 0.0], [EDGE, 87.0, -EDGE, 88.0])
	_face.add_child(line)
	var mark := ColorRect.new()
	mark.color = UITheme.ACCENT
	mark.position = Vector2(EDGE, 86.0)
	mark.size = Vector2(92.0, 3.0)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.add_child(mark)

	var right := HBoxContainer.new()
	right.alignment = BoxContainer.ALIGNMENT_END
	right.add_theme_constant_override("separation", 14)
	_place(right, [1.0, 0.0, 1.0, 0.0], [-EDGE - 420.0, 32.0, -EDGE, 68.0])
	_face.add_child(right)
	_count = Look.label("", UITheme.FONT_MD, UITheme.TEXT)
	right.add_child(_count)
	_pips = HBoxContainer.new()
	_pips.add_theme_constant_override("separation", 4)
	_pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	right.add_child(_pips)
	_help = Button.new()                # v0.38.0: walkthrough.gd's tour again
	_help.name = "HelpButton"
	_help.text = "HOW IT WORKS"
	_help.focus_mode = Control.FOCUS_NONE
	_help.custom_minimum_size = Vector2(0.0, 36.0)
	_help.add_theme_font_size_override("font_size", UITheme.FONT_SM)
	Look.card(_help, false, 10.0)
	_help.pressed.connect(func() -> void:
		var walk: Variant = mod.get(&"walkthrough") if mod != null else null
		if is_instance_valid(walk):
			(walk as Node).call(&"play", self))
	right.add_child(_help)
	var shut := Button.new()
	shut.name = "CloseButton"
	shut.text = "X"
	shut.focus_mode = Control.FOCUS_NONE
	shut.custom_minimum_size = Vector2(36.0, 36.0)
	Look.card(shut, false, 4.0)
	shut.pressed.connect(close)
	shut.add_theme_color_override("font_hover_color", Look.BAD)
	right.add_child(shut)


func _build_pages() -> void:
	var row := HBoxContainer.new()
	row.name = "Pages"
	row.add_theme_constant_override("separation", 8)
	_place(row, [0.0, 0.0, 1.0, 0.0], [EDGE + 4.0, 97.0, -EDGE, 133.0])
	_face.add_child(row)
	for id: String in PAGES:
		var b := Button.new()
		b.name = "Page_" + id
		b.text = PAGES[id]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(138.0, 36.0)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var sign_g := Look.Glyph.new(id, UITheme.ACCENT, 18.0)
		sign_g.position = Vector2(16.0, 9.0)
		sign_g.size = Vector2(18.0, 18.0)
		b.add_child(sign_g)
		b.add_theme_font_size_override("font_size", UITheme.FONT_SM + 1)
		b.pressed.connect(func() -> void:
			Sfx.play_ui(&"ui_click", -12.0)
			show_page(id))
		row.add_child(b)
		_page_tabs[id] = b
	_list_page = SkinsPage.new()
	_list_page.said = func(text: String, how: String) -> void:
		_blurb.text = text
		_how.text = how
	_list_page.visible = false
	_options.get_parent().get_parent().add_child(_list_page)      # in the list's scroll box, beside the parts
	_range = RangePage.new()
	_upgrades = UpgradesPage.new()
	for c: Control in [_range, _upgrades]:
		_place(c, [0.0, 0.0, 1.0, 1.0], [EDGE, TOP, -EDGE, -FOOT])
		c.visible = false
		_face.add_child(c)


func show_page(id: String) -> void:
	if _gun == &"":
		id = "upgrades"                 # no gun in hand: only the upgrade path
	page = id
	var gun_page := id in ["parts", "skins", "builds"]
	for p: String in _page_tabs:
		var b := _page_tabs[p] as Button
		b.disabled = _gun == &"" and p != "upgrades"
		Look.tab(b, p == id)
	_slots_panel.visible = id == "parts"
	_options_panel.visible = gun_page
	_stats_panel.visible = gun_page
	_box.visible = gun_page
	_stats_panel.offset_left = EDGE + (LEFT + 16.0 if id == "parts" else 0.0)
	_light.visible = gun_page
	_table.visible = gun_page
	_back.say(_title.text)
	_come_in()
	_pins.visible = id == "parts"
	_count.visible = id == "parts"
	_pips.visible = id == "parts"
	_help.visible = id == "parts" and mod != null and is_instance_valid(mod.get(&"walkthrough"))
	(_options.get_parent() as Control).visible = id == "parts"
	_card.visible = id == "parts"
	_colors.visible = false
	_options_count.visible = id == "parts"
	_options_sign.kind = id
	_options_sign.queue_redraw()
	_blurb.custom_minimum_size = Vector2(200.0, 64.0 if id == "parts" else 92.0)   # the same height always, so nothing jumps
	_how.add_theme_stylebox_override("normal", Look.box(Color(1, 1, 1, 0.05), Color(1, 1, 1, 0.08), 1, 5.0))
	_how.add_theme_color_override("font_color", UITheme.ACCENT)
	_list_page.visible = id in ["skins", "builds"]
	_range.visible = id == "range"
	_upgrades.visible = id == "upgrades"
	for h: String in _hints:
		(_hints[h] as Control).visible = h == "ESC" or (gun_page and h in ["DRAG", "WHEEL"]) or id == "parts"
	var ex: Object = mod.get(&"extras") if mod != null else null
	if ex != null:
		ex.try_on.clear()
	_blurb.text = ""
	_how.text = ""
	_hover = ""
	_shown = ""
	_framed = ""
	_fit_screen()
	if ex != null:
		_list_page.mod = mod
		_list_page.extras = ex
		_list_page.gun = _gun
		_list_page.kind = id
	if id != "range":
		_range.stop()
	else:
		_range.mod = mod
		_range.show_gun(_gun, _ours(mod.call(&"menu_fitted", mod.call(&"local_player"), _gun)))
	if id == "upgrades":
		_upgrades.mod = mod
		_upgrades.guard = mod.get(&"guard")
		_upgrades.refresh()
	if gun_page:
		refresh()


# A page comes in: its panels one after the other, and the gun turns into place.
func _come_in() -> void:
	if not is_inside_tree():
		return
	_spin = 0.9
	var wait := 0.0
	for c: Control in [_slots_panel, _stats_panel, _options_panel, _range, _upgrades]:
		if c == null or not c.visible:
			continue
		c.modulate.a = 0.0
		var t := c.create_tween()
		t.tween_property(c, ^"modulate:a", 1.0, 0.22).set_delay(wait)
		wait += 0.05


## U with no gun in hand: the upgrade path on its own.
func show_path() -> void:
	_gun = &""
	_title.text = "UPGRADES"
	show_page("upgrades")


func _build_preview() -> void:
	var off := [EDGE + LEFT + 16.0, TOP, -EDGE - RIGHT - 16.0, -FOOT - STATS - 12.0]
	var light := TextureRect.new()
	light.texture = Look.glow(Color(0.66, 0.68, 0.74, 0.36))
	light.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	light.stretch_mode = TextureRect.STRETCH_SCALE
	light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(light, [0.0, 0.0, 1.0, 1.0], off)
	_root.add_child(light)
	_root.move_child(light, 0)
	_light = light
	_table = Look.Table.new()
	_place(_table, [0.0, 0.0, 1.0, 1.0], off)
	_root.add_child(_table)
	_root.move_child(_table, 1)
	var box := SubViewportContainer.new()
	box.name = "Preview"
	box.stretch = true
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	_place(box, [0.0, 0.0, 1.0, 1.0], off)
	box.gui_input.connect(_on_preview_input)
	_root.add_child(box)
	_root.move_child(box, 2)
	_box = box
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	box.add_child(_view)
	_pins = Pins.new()
	_pins.name = "Pins"
	_place(_pins, [0.0, 0.0, 1.0, 1.0], off)
	_face.add_child(_pins)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.75, 0.82)
	env.ambient_light_energy = 0.75
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	_view.add_child(world_env)
	# a warm lamp from the front and above, a cool one from behind, and a thin edge of light along the top
	for lamp: Array in [[Vector3(-38.0, 62.0, 0.0), Color(1.0, 0.95, 0.86), 1.7], [Vector3(-12.0, 150.0, 0.0), Color(0.72, 0.82, 1.0), 0.7],
			[Vector3(-78.0, -80.0, 0.0), Color(0.9, 0.95, 1.0), 1.1], [Vector3(8.0, 100.0, 0.0), Color(1.0, 0.72, 0.36), 0.55]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = lamp[0]
		sun.light_color = lamp[1]
		sun.light_energy = lamp[2]
		_view.add_child(sun)
	_pivot = Node3D.new()
	_pivot.name = "Pivot"
	_view.add_child(_pivot)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.position = Vector3(4.0, 0.0, 0.0)
	_camera.rotation = Vector3(0.0, PI * 0.5, 0.0)   # looks along -X: the barrel (+Z) points left
	_camera.near = 0.05
	_camera.far = 20.0
	_camera.size = 1.0
	_camera.current = true
	_view.add_child(_camera)


func _build_slots() -> void:
	var scroll := ScrollContainer.new()
	scroll.name = "Slots"
	_slots_panel = scroll
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_place(scroll, [0.0, 0.0, 0.0, 1.0], [EDGE, TOP, EDGE + LEFT, -FOOT])
	_face.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 7)
	scroll.add_child(list)
	for slot: String in SLOT_ORDER:
		_build_tile(slot, list)


func _row_in(b: Button, pad: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	_place(row, [0.0, 0.0, 1.0, 1.0], [pad, 0.0, -pad, 0.0])
	row.add_theme_constant_override("separation", 11)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	return row


func _texts_in(row: HBoxContainer) -> VBoxContainer:
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 1)
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(texts)
	return texts


func _build_tile(slot: String, list: VBoxContainer) -> void:
	var b := Button.new()
	b.name = "Slot_" + slot
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0.0, 64.0)
	b.pressed.connect(_on_tile.bind(slot))
	b.gui_input.connect(_on_tile_input.bind(slot))
	list.add_child(b)
	var row := _row_in(b, 10.0)
	var well := Look.picture(46.0, null)
	row.add_child(well)
	var room := CenterContainer.new()
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	well.add_child(room)
	var plus := Look.Glyph.new(slot, UITheme.TEXT_MUTED, 24.0)      # the slot's own sign while it is empty
	room.add_child(plus)
	var texts := _texts_in(row)
	var label := Look.cut_short(Look.label(slot.capitalize().to_upper(), UITheme.FONT_SM - 2, UITheme.TEXT_DIM))
	texts.add_child(label)
	var value := Look.cut_short(Look.label("", UITheme.FONT_SM + 1, UITheme.TEXT))
	texts.add_child(value)
	var left := Look.label("", UITheme.FONT_SM - 2, Look.LOCK)
	left.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(left)
	_tiles[slot] = {"button": b, "icon": well.get_node(^"Pic"), "name": label, "value": value, "left": left, "plus": plus}


func _build_options() -> void:
	var panel := PanelContainer.new()
	panel.name = "Options"
	_options_panel = panel
	panel.add_theme_stylebox_override("panel", Look.panel(14.0))
	_place(panel, [1.0, 0.0, 1.0, 1.0], [-EDGE - RIGHT, TOP, -EDGE, -FOOT])
	_face.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	v.add_child(head)
	_options_sign = Look.Glyph.new("parts", UITheme.ACCENT, 22.0)
	_options_sign.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_options_sign)
	_options_title = Look.cut_short(Look.label("", UITheme.FONT_LG + 2, UITheme.TEXT, true))
	head.add_child(_options_title)
	_options_count = Look.label("", UITheme.FONT_SM - 1, UITheme.TEXT_DIM)
	head.add_child(_options_count)
	var bar := ColorRect.new()
	bar.color = Color(UITheme.ACCENT, 0.55)
	bar.custom_minimum_size = Vector2(0.0, 2.0)
	v.add_child(bar)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_options = GridContainer.new()
	_options.columns = 3
	_options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_options.add_theme_constant_override("h_separation", 7)
	_options.add_theme_constant_override("v_separation", 7)
	var room := MarginContainer.new()            # so the scroll bar isn't on the cards
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room.add_theme_constant_override("margin_right", 10)
	room.add_child(_options)
	scroll.add_child(room)
	_colors = HBoxContainer.new()
	_colors.add_theme_constant_override("separation", 6)
	v.add_child(_colors)
	var line := ColorRect.new()
	line.color = Color(1, 1, 1, 0.10)
	line.custom_minimum_size = Vector2(0.0, 1.0)
	v.add_child(line)
	_build_card(v)
	_blurb = Look.label("", UITheme.FONT_SM - 1, UITheme.TEXT_DIM)
	_blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_blurb.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_blurb.clip_text = true
	_blurb.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(_blurb)
	_how = Look.cut_short(Look.label("", UITheme.FONT_SM - 1, UITheme.ACCENT))
	_how.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_how)


# The part looked at: its picture, its name and the stats it changes most.
func _build_card(v: VBoxContainer) -> void:
	_card = HBoxContainer.new()
	_card.name = "Card"
	_card.add_theme_constant_override("separation", 12)
	_card.custom_minimum_size = Vector2(0.0, 82.0)
	v.add_child(_card)
	var well := Look.picture(82.0, null)
	_card_pic = well.get_node(^"Pic") as TextureRect
	_card_pic.modulate = Color(1.35, 1.35, 1.35)
	var shine := TextureRect.new()
	shine.texture = _glow(UITheme.ACCENT)
	shine.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	well.add_child(shine)
	well.move_child(shine, 0)
	_card.add_child(well)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 3)
	_card.add_child(texts)
	_card_name = Look.cut_short(Look.label("", UITheme.FONT_MD, UITheme.TEXT, true))
	texts.add_child(_card_name)
	for i in 4:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 7)
		texts.add_child(row)
		var what := Look.label("", UITheme.FONT_SM - 2, UITheme.TEXT_DIM)
		what.custom_minimum_size = Vector2(58.0, 0.0)
		row.add_child(what)
		var delta := DeltaBar.new()
		row.add_child(delta)
		var number := Look.label("", UITheme.FONT_SM - 2, Look.GOOD)
		number.custom_minimum_size = Vector2(28.0, 0.0)
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(number)
		_card_rows.append([row, what, delta, number])


func _glow(color: Color) -> GradientTexture2D:
	if not _glows.has(color):
		_glows[color] = Look.glow(Color(color, 0.30))
	return _glows[color]


func _build_stats() -> void:
	var panel := PanelContainer.new()
	panel.name = "Stats"
	_stats_panel = panel
	panel.add_theme_stylebox_override("panel", Look.panel(12.0))
	_place(panel, [0.0, 1.0, 1.0, 1.0], [EDGE + LEFT + 16.0, -FOOT - STATS, -EDGE - RIGHT - 16.0, -FOOT])
	_face.add_child(panel)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 8)
	panel.add_child(grid)
	for i in 9:
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cell.alignment = BoxContainer.ALIGNMENT_CENTER
		cell.add_theme_constant_override("separation", 3)
		grid.add_child(cell)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		cell.add_child(row)
		var label := Look.cut_short(Look.label("", UITheme.FONT_SM - 1, UITheme.TEXT_DIM))
		row.add_child(label)
		var change := Look.label("", UITheme.FONT_SM - 1, Look.GOOD)
		row.add_child(change)
		var number := Look.label("", UITheme.FONT_SM + 2, UITheme.TEXT, true)
		row.add_child(number)
		var bar := StatBar.new()
		cell.add_child(bar)
		_bars.append([label, bar, number, change, cell])


func _build_hints() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_place(row, [0.0, 1.0, 1.0, 1.0], [EDGE, -38.0, -EDGE, -14.0])
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.add_child(row)
	for hint: Array in [["CLICK", "Fit"], ["RIGHT-CLICK", "Take off"], ["DRAG", "Turn"], ["WHEEL", "Zoom"], ["ESC", "Back"]]:
		var pair := HBoxContainer.new()
		pair.add_theme_constant_override("separation", 8)
		row.add_child(pair)
		_hints[hint[0]] = pair
		pair.add_child(Look.tag(hint[0], UITheme.TEXT_DIM))
		var text := Look.label(hint[1], UITheme.FONT_SM, UITheme.TEXT_DIM)
		text.custom_minimum_size = Vector2(text.get_minimum_size().x + 12.0, 0.0)
		pair.add_child(text)


## Shows this gun (the one in the player's hand).
func show_gun(gun: StringName) -> void:
	if gun != _gun:
		_yaw = DEFAULT_YAW
		_tilt = 0.0
		_zoom = 1.0
	_gun = gun
	_hover = ""
	_look = ""
	var item := ItemDB.get_item(gun)
	_title.text = (item.display_name.to_upper() if item != null else String(gun).to_upper())
	_slot = ""
	for slot: String in SLOT_ORDER:
		if String(mod.call(&"menu_slot_state", _gun, slot)) == "open":
			_slot = slot
			break
	_shown = ""
	_rs_sig = ""
	_fit_screen()
	_set_gun_model(item)
	show_page(page if page != "upgrades" or is_open else "parts")


func _set_gun_model(item: ItemData) -> void:
	if is_instance_valid(_gun_node):
		_pivot.remove_child(_gun_node)
		_gun_node.queue_free()
	_gun_node = null
	_framed = ""
	if item == null:
		return
	var visual := Placeholder.visual_for(item)
	if visual == null:
		return
	visual.name = "Gun"
	_pivot.add_child(visual)
	_gun_node = visual
	_spots = _find_spots()
	_drop_probe()
	_probing = []
	for slot: String in HOLDERS:
		if String(mod.call(&"menu_slot_state", _gun, slot)) in ["open", "needs_tape"]:
			_probing.append(slot)


# Better than a guess: one part after the other is fitted to a second copy of the gun, out of sight, by the code that fits the
# real ones, and the place is noted. One a frame, then the copy goes.
func _probe() -> void:
	if _probing.is_empty():
		_drop_probe()
		return
	if _gun_node == null or not is_instance_valid(_gun_node):
		return
	if _copy == null or not is_instance_valid(_copy):
		var visual := Placeholder.visual_for(ItemDB.get_item(_gun))
		if visual == null:
			_probing.clear()
			return
		_copy = visual
		_copy.position = Vector3(0.0, 500.0, 0.0)
		_view.add_child(_copy)
		return
	var slot: String = _probing.pop_front()
	var opts: Array = mod.call(&"menu_options", _gun, slot)
	if opts.is_empty():
		return
	mod.call(&"fit_preview", _copy, _gun, {slot: String(opts[0])})
	var part := _copy.find_child(String(HOLDERS[slot]), true, false) as Node3D
	var mid: Variant = _middle(part)
	if mid != null and slot in ["muzzle", "stock", "optic"]:
		mid = part.global_position          # where it is mounted: these can be long
	if mid != null:
		_spots[slot] = _on_gun(_copy.global_transform.affine_inverse() * (mid as Vector3))


# The nearest point on the gun itself, so no marker hangs in the air beside it.
func _on_gun(where: Vector3) -> Vector3:
	var best := where
	var near := INF
	for p: Vector3 in _pts:
		var d := p.distance_squared_to(where)
		if d < near:
			near = d
			best = p
	return best


func _drop_probe() -> void:
	if _copy != null and is_instance_valid(_copy):
		_copy.queue_free()
	_copy = null


# The middle of what is drawn under a node, null if nothing is.
static func _middle(part: Node3D) -> Variant:
	if part == null or not part.is_visible_in_tree():
		return null
	var box := AABB()
	var have := false
	for n: Node in part.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh != null:
			var b := mi.global_transform * mi.mesh.get_aabb()
			box = box.merge(b) if have else b
			have = true
	return box.get_center() if have else null


# Where each slot is on the bare gun, for its marker while nothing is fitted there (barrel along +Z, up +Y).
func _find_spots() -> Dictionary:
	var pts := PackedVector3Array()
	var inv := _gun_node.global_transform.affine_inverse()
	for node: Node in _gun_node.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var faces := mi.mesh.get_faces()
		var xf := inv * mi.global_transform
		for i in range(0, faces.size(), maxi(1, faces.size() / 6000)):
			pts.append(xf * faces[i])
	if pts.is_empty():
		return {}
	_pts = pts
	var box := AABB(pts[0], Vector3.ZERO)
	for p: Vector3 in pts:
		box = box.expand(p)
	var item := ItemDB.get_item(_gun)
	var short := item != null and not bool(item.get(&"long_gun"))
	# [from, to: share of the gun's length from the back, height in that slice (0 bottom, 1 top)]
	var where := {"muzzle": [0.97, 1.0, 0.5], "laser": [0.70, 0.78, 0.45], "optic": [0.42, 0.52, 1.0], "magazine": [0.38, 0.55, 0.15],
		"grip": [0.62, 0.70, 0.1], "tape": [0.24, 0.34, 0.3], "stock": [0.0, 0.06, 0.6], "switch": [0.0, 0.1, 0.9], "peq": [0.7, 0.8, 0.9]}
	if short:
		where.merge({"optic": [0.3, 0.45, 1.0], "magazine": [0.05, 0.3, 0.05], "grip": [0.6, 0.75, 0.1], "tape": [0.08, 0.3, 0.4], "stock": [0.0, 0.08, 0.5]}, true)
	var out := {}
	for slot: String in where:
		var w: Array = where[slot]
		var a := box.position.z + box.size.z * float(w[0])
		var b := box.position.z + box.size.z * float(w[1])
		var low := INF
		var high := -INF
		for p: Vector3 in pts:
			if p.z >= a and p.z <= b:
				low = minf(low, p.y)
				high = maxf(high, p.y)
		if low > high:
			low = box.position.y
			high = box.end.y
		var guess := Vector3(box.get_center().x, lerpf(low, high, float(w[2])), (a + b) * 0.5)
		out[slot] = _on_gun(guess)
	return out


# The markers follow the gun as it turns: on the fitted part, or where one would go.
func _move_pins() -> void:
	var at := {}
	if _gun_node != null and is_instance_valid(_gun_node) and _gun_node.is_inside_tree() and _view.size.x > 1:
		for slot: String in _spots:
			var t: Dictionary = _tiles.get(slot, {})
			if t.is_empty() or not (t.button as Button).visible or (t.button as Button).disabled:
				continue
			var p: Vector3 = _gun_node.global_transform * (_spots[slot] as Vector3)
			var part := _gun_node.find_child(String(HOLDERS.get(slot, "-")), true, false) as Node3D
			var filled := (t.value as Label).text != "Empty"
			var mid: Variant = _middle(part)
			if mid != null:
				p = mid
			at[slot] = {"pos": _camera.unproject_position(p) / _k, "on": slot == _slot, "fitted": filled,
				"name": (t.name as Label).text if (t.value as Label).text == "Empty" else (t.value as Label).text,
				"hover": (t.button as Button).is_hovered()}
	# markers that would lie on top of each other are moved apart
	var keys := at.keys()
	for i in keys.size():
		for j in i:
			var gap: Vector2 = at[keys[i]].pos - at[keys[j]].pos
			if gap.length() < 22.0:
				at[keys[i]].pos = at[keys[j]].pos + (gap.normalized() if gap.length() > 0.5 else Vector2.DOWN) * 22.0
	_pins.at = at
	_pins.queue_redraw()


# Centres the gun and sizes the camera to it (again whenever the fitted attachments change).
func _frame(sig: String) -> void:
	if _gun_node == null or not is_instance_valid(_gun_node) or not _gun_node.is_inside_tree() or sig == _framed:
		return
	var inv := _gun_node.global_transform.affine_inverse()
	var box := AABB()
	var have := false
	for node: Node in _gun_node.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var b: AABB = (inv * mi.global_transform) * mi.mesh.get_aabb()
		box = box.merge(b) if have else b
		have = true
	if not have:
		return
	_framed = sig
	_gun_node.position = -(_gun_node.basis * box.get_center())
	var aspect := 1.6
	if _view.size.y > 0:
		aspect = float(_view.size.x) / float(_view.size.y)
	var long_side := maxf(box.size.z, box.size.x)
	_span = maxf(box.size.y * 1.35, long_side * 1.14 / maxf(aspect, 0.1))
	_camera.position = Vector3(maxf(long_side, 1.0) * 3.0, 0.0, 0.0)
	_camera.far = maxf(long_side, 1.0) * 6.0


func _on_preview_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null:
		if click.button_index == MOUSE_BUTTON_WHEEL_UP and click.pressed:
			_zoom = minf(_zoom * 1.12, 2.6)
		elif click.button_index == MOUSE_BUTTON_WHEEL_DOWN and click.pressed:
			_zoom = maxf(_zoom / 1.12, 0.8)
		elif click.button_index == MOUSE_BUTTON_LEFT or click.button_index == MOUSE_BUTTON_RIGHT:
			if click.pressed:
				_pressed_at = click.position
			elif _pressed_at.distance_to(click.position) < 5.0:
				var slot := _pin_under(click.position / _k)
				if slot != "" and click.button_index == MOUSE_BUTTON_LEFT:
					_on_tile(slot)
				elif slot != "":
					_take_off(slot)
		return
	var motion := event as InputEventMouseMotion
	if motion != null and (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_yaw = wrapf(_yaw + motion.relative.x * 0.01, -PI, PI)
		_tilt = clampf(_tilt + motion.relative.y * 0.006, -0.7, 0.7)


func _pin_under(where: Vector2) -> String:
	var best := ""
	var near := 16.0
	for slot: String in _pins.at:
		var d := where.distance_to(_pins.at[slot].pos)
		if d < near:
			near = d
			best = slot
	return best


func refresh() -> void:
	if mod == null or not is_instance_valid(mod) or _gun == &"":
		return
	var player: Node = mod.call(&"local_player")
	var defs: Dictionary = mod.call(&"menu_defs", _gun)
	var fitted: Dictionary = mod.call(&"menu_fitted", player, _gun)
	var state: Array[String] = [String(_gun), _slot, var_to_str(fitted), String(mod.call(&"laser_color_of", player, _gun))]
	for slot: String in _tiles:
		state.append(str(_wear_left(player, slot)))
	for att: Variant in defs:
		state.append("%s:%d:%s" % [att, int(mod.call(&"menu_owned", player, _gun, String(att))),
			str(mod.call(&"menu_unlocked", String(att)))])
	var now := "|".join(state)
	if page != "parts":
		_options_title.text = PAGES[page] + (_list_page.tally() if page == "skins" else "")
		_list_page.refresh()
	elif now != _shown:
		_shown = now
		_fill_tiles(fitted)
		_fill_options(player, defs, fitted)
	if _gun_node != null and is_instance_valid(_gun_node):
		mod.call(&"fit_preview", _gun_node, _gun, _ours(fitted))
		_frame.call_deferred("%s|%s" % [var_to_str(fitted), str(_view.size)])
	_fill_bars(fitted)


func _fill_tiles(fitted: Dictionary) -> void:
	var names: Dictionary = mod.call(&"slot_names")
	var defs: Dictionary = mod.call(&"menu_defs", _gun)
	var fitted_count := 0
	var open_count := 0
	for slot: String in _tiles:
		var t: Dictionary = _tiles[slot]
		var b := t["button"] as Button
		var state := String(mod.call(&"menu_slot_state", _gun, slot))
		var att := String(fitted.get(slot, ""))
		b.visible = not (RS_ONLY.has(slot) and state == "none")   # v0.19 / v0.21: only on guns with one
		(t["name"] as Label).text = String(names.get(slot, slot.capitalize())).to_upper()
		var value := ""
		var worn := ""
		match state:
			"soon":
				value = "Coming soon"
			"none":
				value = "Not available"
			"needs_tape":
				value = "Fit grip tape first"
			"builtin":
				value = "%s (built in)" % String((defs.get(att, {}) as Dictionary).get("name", att))
			_:
				open_count += 1
				value = String((defs.get(att, {}) as Dictionary).get("name", att)) if att != "" else "Empty"
				if att != "":
					fitted_count += 1
					var left := _wear_left(mod.call(&"local_player"), slot)
					if left >= 0:
						worn = "%d left" % left
		(t["value"] as Label).text = value
		var pic: Texture2D = null
		if att != "":
			pic = mod.call(&"menu_icon", att) as Texture2D
		(t["icon"] as TextureRect).texture = pic
		(t["left"] as Label).text = worn
		var sign_g := t["plus"] as Look.Glyph
		sign_g.visible = pic == null
		sign_g.tint = UITheme.ACCENT if att != "" or slot == _slot else UITheme.TEXT_MUTED
		sign_g.queue_redraw()
		if _had.get(_gun, {}).has(slot) and _had[_gun][slot] != att:
			_pins.flash[slot] = 1.0
		if not _had.has(_gun):
			_had[_gun] = {}
		_had[_gun][slot] = att
		(t["value"] as Label).add_theme_color_override("font_color", UITheme.TEXT if att != "" else UITheme.TEXT_MUTED)
		b.disabled = state != "open"
		Look.card(b, slot == _slot)
		b.modulate = Color(1.0, 1.0, 1.0, 1.0 if state == "open" or state == "builtin" else 0.5)
	_count.text = "%d of %d fitted" % [fitted_count, open_count]
	for pip: Node in _pips.get_children():
		_pips.remove_child(pip)
		pip.queue_free()
	for i in open_count:
		var pip := Panel.new()
		pip.custom_minimum_size = Vector2(20.0, 12.0)
		var slant := Look.box(UITheme.ACCENT if i < fitted_count else Color(1, 1, 1, 0.12), Color(0, 0, 0, 0), 0, 0.0)
		slant.skew = Vector2(0.3, 0.0)
		pip.add_theme_stylebox_override("panel", slant)
		_pips.add_child(pip)


func _fill_options(player: Node, defs: Dictionary, fitted: Dictionary) -> void:
	for child: Node in _options.get_children():
		_options.remove_child(child)
		child.queue_free()
	for child: Node in _colors.get_children():
		_colors.remove_child(child)
		child.queue_free()
	_colors.visible = false
	_options_count.text = ""
	_blurb.text = ""
	var names: Dictionary = mod.call(&"slot_names")
	if _slot == "":
		_options_title.text = "NOTHING TO FIT"
		_card.visible = false
		_blurb.text = "No attachments fit this gun yet."
		_how.text = ""
		return
	_options_title.text = String(names.get(_slot, _slot)).to_upper()
	_options_sign.kind = _slot
	_options_sign.queue_redraw()
	var current := String(fitted.get(_slot, ""))
	var opts: Array = mod.call(&"menu_options", _gun, _slot)
	var bare := _ours(fitted)
	bare.erase(_slot)
	var yours := 0
	var first := current
	for att: Variant in opts:
		var id := String(att)
		var def: Dictionary = defs.get(id, {})
		var have := int(mod.call(&"menu_owned", player, _gun, id))
		var on := current == id
		var left := _wear_left(player, _slot) if on else -1
		var badge: Array = []
		yours += 1 if on or have > 0 else 0
		if first == "" and have > 0:
			first = id
		if on:
			badge = ["FITTED" if left < 0 else "%d LEFT" % left, UITheme.ACCENT, "on"]
		elif have > 0:
			badge = ["OWNED" if have == 1 else "OWNED x%d" % have, Look.GOOD, "have"]
		elif bool(mod.call(&"is_crafted", id)):
			badge = ["CRAFT", Color(0.55, 0.75, 0.95), "craft"]
		elif not bool(mod.call(&"menu_unlocked", id)):
			badge = ["LOCKED", Look.LOCK, "locked"]
		else:
			badge = [_price_of(id), UITheme.TEXT_DIM, "buy"]
		_options.add_child(_option_button(id, String(def.get("name", id)), badge, mod.call(&"menu_icon", id) as Texture2D, on, on or have > 0))
	_options_count.text = "%d of %d yours" % [yours, opts.size()] if not opts.is_empty() else ""
	if not opts.has(_look):
		_look = first if first != "" else (String(opts[0]) if not opts.is_empty() else "")
	_card.visible = not opts.is_empty()
	if opts.is_empty():
		_blurb.text = "Nothing fits this gun here."
	if _slot == "laser" and current != "" and bool(mod.call(&"laser_has_color", current)):
		_color_row(String(mod.call(&"laser_color_of", player, _gun)))
		_colors.visible = true


# The fitted laser's colours: a button each (free to change, the host does it).
func _color_row(now: String) -> void:
	_colors.add_child(Look.cut_short(Look.label("Laser colour", UITheme.FONT_SM - 1, UITheme.TEXT_DIM)))
	for c: Variant in mod.call(&"laser_colors"):
		var color_name := String(c)
		var b := Button.new()
		b.custom_minimum_size = Vector2(24.0, 24.0)
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = color_name.capitalize()
		var col: Color = mod.call(&"laser_color_value", color_name)
		var on := color_name == now
		b.add_theme_stylebox_override("normal", Look.box(col, UITheme.ACCENT if on else UITheme.BORDER, 3 if on else 1))
		b.add_theme_stylebox_override("hover", Look.box(col.lightened(0.2), UITheme.ACCENT, 2))
		b.add_theme_stylebox_override("pressed", Look.box(col, UITheme.ACCENT, 3))
		b.pressed.connect(_on_color.bind(color_name))
		_colors.add_child(b)


func _on_color(color_name: String) -> void:
	if mod == null or not is_instance_valid(mod):
		return
	Sfx.play_ui(&"ui_click", -12.0)
	mod.call(&"request_color", _gun, color_name)


# Shots left before what is in this slot falls apart, -1 if it doesn't wear out.
func _wear_left(player: Node, slot: String) -> int:
	if mod == null or not is_instance_valid(mod) or player == null:
		return -1
	return int(mod.call(&"wear_left", player, _gun, slot))


# What a part does to the bars, the biggest changes first: [["Control", 12], ["Reload", -4], ...]
func _changes(plain: Array, with: Array) -> Array:
	var out: Array = []
	for i in mini(plain.size(), with.size()):
		var by := roundi(float((with[i] as Dictionary).get("value", 0.0)) * 100.0) - roundi(float((plain[i] as Dictionary).get("value", 0.0)) * 100.0)
		if by != 0:
			out.append([String((plain[i] as Dictionary).get("name", "")), by])
	out.sort_custom(func(a: Array, b: Array) -> bool: return absi(a[1]) > absi(b[1]))
	return out


func _price_of(att: String) -> String:
	var item := ItemDB.get_item(StringName(mod.call(&"item_id_of", att)))
	var price: Variant = item.get(&"buy_price") if item != null else null
	return String(GameState.format_money(int(price))) if price != null and int(price) > 0 else "BUY"


# One part: its picture on a light in the colour of what you can do with it, its name, and that in words on a strip below.
func _option_button(att: String, title: String, badge: Array, icon: Texture2D, on: bool, usable: bool) -> Button:
	var b := Button.new()
	b.name = "Opt_" + att
	b.custom_minimum_size = Vector2(0.0, 92.0)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_contents = true
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = not usable
	var tint: Color = badge[1]
	var lines := {"normal": UITheme.ACCENT if on else (Color(tint, 0.45) if usable else Color(1, 1, 1, 0.10)), "hover": UITheme.ACCENT.lightened(0.2),
		"pressed": Color.WHITE, "disabled": Color(1, 1, 1, 0.10)}
	for state: String in lines:
		var fill := Look.LIT if on or state in ["hover", "pressed"] else (Color(0.105, 0.108, 0.122, 0.94) if usable else Color(0.065, 0.067, 0.076, 0.9))
		b.add_theme_stylebox_override(state, Look.plate(fill, lines[state], 2 if on else 1, 0.0))
	var shine := TextureRect.new()
	shine.texture = _glow(tint if usable else Color(0.55, 0.62, 0.75))
	shine.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(shine, [0.0, 0.0, 1.0, 0.0], [-4.0, -10.0, 4.0, 62.0])
	b.add_child(shine)
	var pic := TextureRect.new()
	pic.name = "Pic"
	pic.texture = icon
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.modulate = Color(1.35, 1.35, 1.35) if usable else Color(0.95, 0.95, 0.95, 0.85)
	_place(pic, [0.0, 0.0, 1.0, 0.0], [8.0, 2.0, -8.0, 56.0])
	b.add_child(pic)
	var words := title.split(" ")            # "Rangefinder Laser" is "Rangefinder" here: the heading says laser
	if title.length() > 14 and words.size() == 2:
		title = words[0]
	var name_l := Look.cut_short(Look.label(title, UITheme.FONT_SM - 2, UITheme.TEXT if usable else UITheme.TEXT_DIM))
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(name_l, [0.0, 0.0, 1.0, 0.0], [4.0, 55.0, -4.0, 73.0])
	b.add_child(name_l)
	var strip := PanelContainer.new()
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var under := Look.box(tint if on else Color(tint, 0.16 if usable else 0.07), Color(0, 0, 0, 0), 0, 0.0)
	under.corner_radius_bottom_left = 9
	under.corner_detail = 1
	strip.add_theme_stylebox_override("panel", under)
	_place(strip, [0.0, 1.0, 1.0, 1.0], [1.0, -20.0, -1.0, -1.0])
	b.add_child(strip)
	var says := HBoxContainer.new()
	says.alignment = BoxContainer.ALIGNMENT_CENTER
	says.mouse_filter = Control.MOUSE_FILTER_IGNORE
	says.add_theme_constant_override("separation", 5)
	strip.add_child(says)
	if badge[2] == "locked":
		var lock := Lock.new()
		lock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		says.add_child(lock)
	says.add_child(Look.label(badge[0], UITheme.FONT_SM - 3, Look.INK if on else tint))
	b.pressed.connect(_on_option.bind(att))
	b.mouse_entered.connect(_on_option_hover.bind(att, true))
	b.mouse_exited.connect(_on_option_hover.bind(att, false))
	return b


# The card under the list, for the part looked at last.
func _fill_card(fitted: Dictionary) -> void:
	var def: Dictionary = (mod.call(&"menu_defs", _gun) as Dictionary).get(_look, {})
	_card_name.text = String(def.get("name", _look))
	_card_pic.texture = mod.call(&"menu_icon", _look) as Texture2D
	var bare := _ours(fitted)
	bare.erase(_slot)
	var with := bare.duplicate()
	with[_slot] = _look
	var changes := _changes(mod.call(&"menu_bars", _gun, bare), mod.call(&"menu_bars", _gun, with))
	for i in _card_rows.size():
		var row: Array = _card_rows[i]
		(row[0] as Control).visible = i < changes.size() or (i == 0 and changes.is_empty())
		(row[2] as Control).visible = i < changes.size()
		(row[3] as Control).visible = i < changes.size()
		(row[1] as Label).text = String(changes[i][0]) if i < changes.size() else "No change to the stats"
		if i < changes.size():
			var by: int = changes[i][1]
			(row[2] as DeltaBar).show_by(by)
			(row[3] as Label).text = "%s%d" % ["+" if by > 0 else "-", absi(by)]
			(row[3] as Label).add_theme_color_override("font_color", Look.GOOD if by > 0 else Look.BAD)
	_blurb.text = String(def.get("blurb", ""))
	_how.text = _how_to(_look, fitted)
	var ready_now := String(fitted.get(_slot, "")) == _look or int(mod.call(&"menu_owned", mod.call(&"local_player"), _gun, _look)) > 0
	_how.add_theme_color_override("font_color", UITheme.ACCENT if ready_now else UITheme.TEXT_DIM)


# Under the list: how to get the part under the mouse, or fit it, or take it off.
func _how_to(att: String, fitted: Dictionary) -> String:
	if String(fitted.get(_slot, "")) == att:
		return "Click to take it off"
	if int(mod.call(&"menu_owned", mod.call(&"local_player"), _gun, att)) > 0:
		return "Click to fit it"
	if bool(mod.call(&"is_crafted", att)):
		return "Craft it in your inventory (Crafting tab)"
	if not bool(mod.call(&"menu_unlocked", att)):
		return "Unlock it in UPGRADES first"
	return "Sold at the black market"


func _fill_bars(fitted: Dictionary) -> void:
	var shown := fitted.duplicate()
	if _hover != "" and _slot != "" and page == "parts":
		shown[_slot] = _hover
	var base: Array = mod.call(&"stat_bars", _gun, mod.call(&"base_row", _gun))
	var now: Array = mod.call(&"menu_bars", _gun, shown)   # v0.19.1: Reshape's parts count on its guns
	for i in _bars.size():
		var bar: StatBar = _bars[i][1]
		var there := i < base.size() and i < now.size()
		(_bars[i][4] as Control).visible = there
		if not there:
			continue
		var from := float((base[i] as Dictionary).get("value", 0.0))
		var to := float((now[i] as Dictionary).get("value", 0.0))
		bar.show_values(from, to)
		(_bars[i][0] as Label).text = String((base[i] as Dictionary).get("name", ""))
		(_bars[i][2] as Label).text = str(roundi(to * 100.0))
		var by := roundi(to * 100.0) - roundi(from * 100.0)
		var change := _bars[i][3] as Label
		change.text = "" if by == 0 else ("+%d" % by if by > 0 else str(by))
		change.add_theme_color_override("font_color", Look.GOOD if by > 0 else Look.BAD)
	if _slot != "" and page == "parts":
		if _hover != "":
			_look = _hover
		if _look != "":
			_fill_card(fitted)


func _on_tile(slot: String) -> void:
	if _slot == slot:
		return
	_slot = slot
	_hover = ""
	_look = ""
	Sfx.play_ui(&"ui_click", -12.0)
	_shown = ""
	refresh()


func _on_tile_input(event: InputEvent, slot: String) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_RIGHT:
		_take_off(slot)


func _take_off(slot: String) -> void:
	if mod == null or not is_instance_valid(mod) or String(mod.call(&"menu_slot_state", _gun, slot)) != "open":
		return
	var player: Node = mod.call(&"local_player")
	var fitted: Dictionary = mod.call(&"menu_fitted", player, _gun)
	if String(fitted.get(slot, "")) != "":
		mod.call(&"menu_fit", _gun, slot, "")
		Sfx.play_ui(&"ui_click", -10.0)
		_wait = 0.1


func _on_option(att: String) -> void:
	if mod == null or not is_instance_valid(mod) or _slot == "":
		return
	var player: Node = mod.call(&"local_player")
	var fitted: Dictionary = mod.call(&"menu_fitted", player, _gun)
	var current := String(fitted.get(_slot, ""))
	var want := "" if att == current else att
	if want == current:
		return
	mod.call(&"menu_fit", _gun, _slot, want)
	Sfx.play_ui(&"ui_click", -10.0)
	_wait = 0.1                         # look again soon: the host answers in a moment


func _on_option_hover(att: String, inside: bool) -> void:
	if inside:
		_hover = att
	elif _hover == att:
		_hover = ""


func _process(delta: float) -> void:
	if not is_open:
		return
	if page == "upgrades" or page == "range":
		pass
	elif is_instance_valid(_pivot):
		_spin = lerpf(_spin, 0.0, minf(1.0, delta * 5.0))
		_pivot.rotation.y = lerp_angle(_pivot.rotation.y, _yaw + _spin, minf(1.0, delta * 12.0))
		_table.set_turn(_pivot.rotation.y)
		_pivot.rotation.z = lerpf(_pivot.rotation.z, _tilt, minf(1.0, delta * 12.0))
		_camera.size = lerpf(_camera.size, _span / _zoom, minf(1.0, delta * 14.0))
		_probe()
		_move_pins()
	_wait -= delta
	if _wait > 0.0:
		if mod != null and is_instance_valid(mod) and _gun != &"":
			_fill_bars(mod.call(&"menu_fitted", mod.call(&"local_player"), _gun))
		return
	_wait = REFRESH_SECONDS
	if mod == null or not is_instance_valid(mod):
		close()
		return
	var player: Node = mod.call(&"local_player")
	var item: ItemData = null
	if player != null and player.has_method(&"drawn_weapon"):
		item = player.call(&"drawn_weapon") as ItemData
	if _gun == &"":
		return                          # opened without a gun: the upgrade path stays up
	if item == null or not item.is_gun():
		close()                         # the gun was put away
		return
	if item.id != _gun:
		show_gun(item.id)
		return
	if not page in ["range", "upgrades"]:
		refresh()


# v0.19: only this mod's attachments (no Reshape Arms parts, "rs:...") for the preview and the bars.
static func _ours(row: Dictionary) -> Dictionary:
	var out := {}
	for slot: Variant in row:
		if not String(row[slot]).begins_with("rs:"):
			out[slot] = row[slot]
	return out
