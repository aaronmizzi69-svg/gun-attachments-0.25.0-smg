extends RefCounted
## Gun Attachments 0.36.0: the shared look of the gunsmith and the Crafting page: the game's own colours (UITheme), darker wells
## for pictures, small labels, coloured edges. Only UI: nothing is read or written here.
## 0.37.0: cut corners, slanted tabs, a drawn backdrop (Back), a turntable (Table), small drawn signs (Glyph) and medals.

const GOOD := Color(0.47, 0.83, 0.45)
const BAD := Color(0.89, 0.38, 0.33)
const LOCK := Color(0.90, 0.71, 0.25)
const WELL := Color(0.025, 0.027, 0.033)
const LIT := Color(0.175, 0.155, 0.115, 0.97)      # a chosen card
const INK := Color(0.07, 0.065, 0.05)               # writing on the accent colour


## A flat box. `edge`: a thicker stripe down its left side.
static func box(fill: Color, line: Color, width: int = 1, pad: float = 8.0, edge: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = line
	s.set_border_width_all(width)
	if edge > 0:
		s.border_width_left = edge
	s.set_corner_radius_all(2)
	s.set_content_margin_all(pad)
	return s


## The same with two corners cut off, like a dog tag: cards, buttons and panels.
static func plate(fill: Color, line: Color, width: int = 1, pad: float = 8.0, edge: int = 0, cut: int = 10) -> StyleBoxFlat:
	var s := box(fill, line, width, pad, edge)
	s.corner_radius_top_right = cut
	s.corner_radius_bottom_left = cut if edge <= 0 else 0
	s.corner_detail = 1
	return s


## A big panel: dark, cut corners, a bright line on top.
static func panel(pad: float = 14.0) -> StyleBoxFlat:
	var s := plate(Color(0.055, 0.057, 0.066, 0.93), Color(1, 1, 1, 0.10), 1, pad, 0, 18)
	s.border_width_top = 2
	return s


static func label(text: String, size: int, color: Color, heading: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if heading and ResourceLoader.exists(UITheme.FONT_TITLE_PATH):
		l.add_theme_font_override("font", load(UITheme.FONT_TITLE_PATH) as Font)
	return l


static func cut_short(l: Label) -> Label:
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## A picture in a dark well.
static func picture(side: float, tex: Texture2D, sharp: bool = false) -> PanelContainer:
	var well := PanelContainer.new()
	well.custom_minimum_size = Vector2(side, side)
	well.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	well.add_theme_stylebox_override("panel", plate(WELL, Color(1, 1, 1, 0.09), 1, 4.0, 0, 7))
	var pic := TextureRect.new()
	pic.name = "Pic"
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.texture = tex
	if sharp:
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	well.add_child(pic)
	return well


## A small tag: FITTED, x2, LOCKED ...
static func tag(text: String, color: Color, solid: bool = false) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var s := box(color if solid else Color(color, 0.13), Color(color, 0.0 if solid else 0.5), 1, 2.0)
	s.content_margin_left = 6.0
	s.content_margin_right = 6.0
	p.add_theme_stylebox_override("panel", s)
	p.add_child(label(text, UITheme.FONT_SM - 2, Color(0.06, 0.06, 0.06) if solid else color))
	return p


## The four states of a card you can press.
static func card(b: Button, on: bool, pad: float = 8.0) -> void:
	var stripe := 4 if on else 1
	b.add_theme_stylebox_override("normal", plate(LIT if on else Color(0.105, 0.108, 0.122, 0.94), UITheme.ACCENT if on else Color(1, 1, 1, 0.11), 1, pad, stripe if on else 0))
	b.add_theme_stylebox_override("hover", plate(LIT.lightened(0.04), UITheme.ACCENT.lightened(0.15), 1, pad, 4))
	b.add_theme_stylebox_override("pressed", plate(LIT.lightened(0.1), Color.WHITE, 1, pad, 4))
	b.add_theme_stylebox_override("disabled", plate(Color(0.06, 0.062, 0.07, 0.8), Color(1, 1, 1, 0.055), 1, pad))


## The one button to press: filled with the accent colour.
static func main_button(b: Button, pad: float = 4.0) -> void:
	b.add_theme_stylebox_override("normal", plate(UITheme.ACCENT, UITheme.ACCENT.lightened(0.35), 1, pad))
	b.add_theme_stylebox_override("hover", plate(UITheme.ACCENT.lightened(0.2), Color.WHITE, 1, pad))
	b.add_theme_stylebox_override("pressed", plate(UITheme.ACCENT.darkened(0.2), Color.WHITE, 1, pad))
	b.add_theme_stylebox_override("disabled", plate(Color(0.06, 0.062, 0.07, 0.8), Color(1, 1, 1, 0.055), 1, pad))
	for part: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color"]:
		b.add_theme_color_override(part, INK)


## A slanted tab: filled when it is the page that shows.
static func tab(b: Button, on: bool) -> void:
	var looks := {"normal": [UITheme.ACCENT if on else Color(0.105, 0.108, 0.122, 0.9), UITheme.ACCENT if on else Color(1, 1, 1, 0.10)],
		"hover": [UITheme.ACCENT.lightened(0.12) if on else LIT.lightened(0.05), UITheme.ACCENT], "pressed": [UITheme.ACCENT.darkened(0.15), Color.WHITE],
		"disabled": [Color(0.06, 0.062, 0.07, 0.7), Color(1, 1, 1, 0.05)]}
	for state: String in looks:
		var s := box(looks[state][0], looks[state][1], 1, 6.0)
		s.skew = Vector2(0.22, 0.0)
		s.content_margin_left = 40.0
		s.content_margin_right = 18.0
		b.add_theme_stylebox_override(state, s)
	for part: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color"]:
		b.add_theme_color_override(part, INK if on else UITheme.TEXT)
	var g := b.get_node_or_null(^"Glyph") as Glyph
	if g != null:
		g.tint = INK if on else (UITheme.TEXT_MUTED if b.disabled else UITheme.ACCENT)
		g.queue_redraw()


## What a thing costs to get, as a colour: free, easy, hard, rare, the best.
static func rarity(steps: int) -> Color:
	return [Color(0.62, 0.65, 0.70), Color(0.36, 0.66, 0.96), Color(0.70, 0.42, 0.96), Color(0.96, 0.36, 0.62), Color(1.0, 0.76, 0.24)][clampi(steps, 0, 4)]


## Small signs, drawn: one per page of the gunsmith, one per slot.
class Glyph extends Control:
	var kind := ""
	var tint := Color.WHITE

	func _init(what: String = "", color: Color = Color.WHITE, side: float = 18.0) -> void:
		name = "Glyph"
		kind = what
		tint = color
		custom_minimum_size = Vector2(side, side)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _line(pts: Array, wide: float = 0.09) -> void:
		var out := PackedVector2Array()
		for p: Vector2 in pts:
			out.append(p * size)
		draw_polyline(out, tint, maxf(size.x * wide, 1.4), true)

	func _ring(at: Vector2, r: float, wide: float = 0.09) -> void:
		draw_arc(at * size, r * size.x, 0.0, TAU, 28, tint, maxf(size.x * wide, 1.4), true)

	func _block(x: float, y: float, w: float, h: float) -> void:
		draw_rect(Rect2(Vector2(x, y) * size, Vector2(w, h) * size), tint)

	func _draw() -> void:
		match kind:
			"parts":                                     # a nut
				var hexa: Array = []
				for i in 7:
					hexa.append(Vector2(0.5, 0.5) + Vector2.from_angle(TAU * i / 6.0) * 0.44)
				_line(hexa)
				_ring(Vector2(0.5, 0.5), 0.17)
			"skins":                                     # a brush stroke in three bands
				for i in 3:
					_line([Vector2(0.05, 0.38 + i * 0.26), Vector2(0.35, 0.16 + i * 0.26), Vector2(0.62, 0.36 + i * 0.26), Vector2(0.95, 0.12 + i * 0.26)], 0.12)
			"builds":                                    # a stack of cards
				_line([Vector2(0.22, 0.12), Vector2(0.94, 0.12), Vector2(0.94, 0.68)])
				_line([Vector2(0.06, 0.32), Vector2(0.76, 0.32), Vector2(0.76, 0.92), Vector2(0.06, 0.92), Vector2(0.06, 0.32)])
				_block(0.2, 0.55, 0.42, 0.12)
			"range", "optic":
				_ring(Vector2(0.5, 0.5), 0.36)
				for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
					_line([Vector2(0.5, 0.5) + d * 0.22, Vector2(0.5, 0.5) + d * 0.5])
				_block(0.45, 0.45, 0.1, 0.1)
			"upgrades":                                  # up, and up again
				for y: float in [0.12, 0.46]:
					_line([Vector2(0.1, y + 0.4), Vector2(0.5, y), Vector2(0.9, y + 0.4)], 0.13)
			"muzzle":
				_line([Vector2(0.34, 0.34), Vector2(0.98, 0.34), Vector2(0.98, 0.66), Vector2(0.34, 0.66), Vector2(0.34, 0.34)])
				for y: float in [0.2, 0.5, 0.8]:
					_line([Vector2(0.2, 0.5 + (y - 0.5) * 0.5), Vector2(0.0, y)])
			"laser":
				_block(0.0, 0.34, 0.34, 0.32)
				_line([Vector2(0.42, 0.5), Vector2(0.72, 0.5)], 0.06)
				_ring(Vector2(0.88, 0.5), 0.08)
			"magazine":
				_line([Vector2(0.3, 0.04), Vector2(0.72, 0.04), Vector2(0.86, 0.94), Vector2(0.44, 0.94), Vector2(0.3, 0.04)])
				for i in 3:
					_line([Vector2(0.42 + i * 0.03, 0.26 + i * 0.22), Vector2(0.68 + i * 0.03, 0.26 + i * 0.22)], 0.07)
			"grip":
				_line([Vector2(0.06, 0.12), Vector2(0.94, 0.12)], 0.14)
				_line([Vector2(0.36, 0.2), Vector2(0.4, 0.94), Vector2(0.66, 0.94), Vector2(0.66, 0.2)])
			"tape":
				_ring(Vector2(0.46, 0.5), 0.4)
				_ring(Vector2(0.46, 0.5), 0.16)
				_line([Vector2(0.5, 0.9), Vector2(0.98, 0.9)])
			"stock":
				_line([Vector2(0.02, 0.28), Vector2(0.6, 0.2), Vector2(0.94, 0.14), Vector2(0.94, 0.86), Vector2(0.66, 0.8), Vector2(0.44, 0.46), Vector2(0.02, 0.44)])
			_:
				_line([Vector2(0.5, 0.15), Vector2(0.5, 0.85)])
				_line([Vector2(0.15, 0.5), Vector2(0.85, 0.5)])


## A medal on its ribbon; grey while it isn't won.
class Medal extends Control:
	var tint := Color(0.3, 0.31, 0.34)
	var won := false

	func _init(side: float = 54.0) -> void:
		custom_minimum_size = Vector2(side, side * 1.2)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_to(color: Color, is_won: bool) -> void:
		tint = color if is_won else Color(0.27, 0.28, 0.31)
		won = is_won
		queue_redraw()

	func _draw() -> void:
		paint(self, Vector2(size.x * 0.5, size.y * 0.66), minf(size.x, size.y / 1.2) * 0.36, tint, won)

	static func paint(on: Control, at: Vector2, r: float, color: Color, is_won: bool) -> void:
		for side: float in [-1.0, 1.0]:
			on.draw_colored_polygon(PackedVector2Array([at + Vector2(side * r * 0.95, -r * 1.85), at + Vector2(side * r * 0.35, -r * 1.85), at + Vector2(-side * r * 0.15, -r * 0.6),
				at + Vector2(side * r * 0.4, -r * 0.6)]), color.darkened(0.45))
		on.draw_circle(at, r, color.darkened(0.35), true, -1.0, true)
		on.draw_circle(at, r * 0.86, color, true, -1.0, true)
		on.draw_circle(at, r * 0.66, color.darkened(0.22), true, -1.0, true)
		var star := PackedVector2Array()
		for i in 10:
			star.append(at + Vector2.from_angle(-PI * 0.5 + TAU * i / 10.0) * r * (0.52 if i % 2 == 0 else 0.22))
		on.draw_colored_polygon(star, color.lightened(0.45) if is_won else color.lightened(0.1))


## Behind everything: a dark room, a drawing-board grid, slanted light, the gun's name in huge faint letters, sparks going up.
class Back extends Control:
	var word := ""
	var font: Font
	var tint := UITheme.ACCENT
	var _bits: Array = []
	var _t := 0.0
	var _still: Control

	func _init() -> void:
		name = "Room"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)
		_still = Control.new()                           # what doesn't move is drawn once
		_still.set_anchors_preset(Control.PRESET_FULL_RECT)
		_still.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_still.draw.connect(_draw_room)
		add_child(_still)
		_still.show_behind_parent = true
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for i in 34:
			_bits.append([rng.randf(), rng.randf(), rng.randf_range(0.012, 0.05), rng.randf_range(0.8, 2.2), rng.randf() * TAU])

	func say(text: String) -> void:
		if text != word:
			word = text
			_still.queue_redraw()

	func _draw_room() -> void:
		var on := _still
		var s := size
		var clear := Color(tint, 0.0)
		# a slanted band of warm light from the top right, a cool one from the lower left
		on.draw_polygon(PackedVector2Array([Vector2(s.x * 0.50, 0), Vector2(s.x, 0), Vector2(s.x, s.y * 0.75), Vector2(s.x * 0.32, s.y)]), PackedColorArray([Color(tint, 0.10), Color(tint, 0.05), clear, clear]))
		on.draw_polygon(PackedVector2Array([Vector2(0, s.y * 0.35), Vector2(s.x * 0.30, 0), Vector2(s.x * 0.62, s.y), Vector2(0, s.y)]), PackedColorArray([Color(0.35, 0.5, 0.8, 0.055), Color(0.35, 0.5, 0.8, 0.0), Color(0.35, 0.5, 0.8, 0.0), Color(0.35, 0.5, 0.8, 0.07)]))
		var step := maxf(s.y / 24.0, 12.0)
		var i := 0
		var x := 0.0
		while x < s.x:
			on.draw_line(Vector2(x, 0), Vector2(x, s.y), Color(1, 1, 1, 0.032 if i % 4 == 0 else 0.012), 1.0)
			x += step
			i += 1
		i = 0
		var y := 0.0
		while y < s.y:
			on.draw_line(Vector2(0, y), Vector2(s.x, y), Color(1, 1, 1, 0.032 if i % 4 == 0 else 0.012), 1.0)
			y += step
			i += 1
		if word != "":
			var f := font if font != null else get_theme_default_font()
			var big := int(s.y * 0.30)
			var wide := f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
			if wide > s.x * 0.94:
				big = int(big * s.x * 0.94 / wide)
				wide = s.x * 0.94
			on.draw_string(f, Vector2((s.x - wide) * 0.5, s.y * 0.44 + big * 0.35), word, HORIZONTAL_ALIGNMENT_LEFT, -1, big, Color(1, 1, 1, 0.028))
		# stripes in the top corner, darker edges all round
		for k in 7:
			var at := s.x * 0.30 + k * step * 0.75
			on.draw_polygon(PackedVector2Array([Vector2(at + step * 0.5, 0), Vector2(at + step * 0.9, 0), Vector2(at + step * 0.65, step * 0.42), Vector2(at + step * 0.25, step * 0.42)]), PackedColorArray([Color(tint, 0.30 - k * 0.04)]))
		var dark := Color(0, 0, 0, 0.55)
		var none := Color(0, 0, 0, 0.0)
		on.draw_polygon(PackedVector2Array([Vector2(0, s.y * 0.72), Vector2(s.x, s.y * 0.72), s, Vector2(0, s.y)]), PackedColorArray([none, none, dark, dark]))
		on.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(s.x * 0.18, 0), Vector2(s.x * 0.18, s.y), Vector2(0, s.y)]), PackedColorArray([dark, none, none, dark]))

	func _process(delta: float) -> void:
		if is_visible_in_tree():
			_t += delta
			queue_redraw()

	func _draw() -> void:
		for b: Array in _bits:
			var y := fposmod(float(b[1]) - _t * float(b[2]), 1.0)
			var at := Vector2((float(b[0]) + sin(_t * 0.5 + float(b[4])) * 0.012) * size.x, y * size.y)
			var a := sin(y * PI) * (0.5 + 0.5 * sin(_t * 2.0 + float(b[4])))
			draw_circle(at, float(b[3]) * size.y / 900.0, Color(tint, a * 0.42))


## The turntable under the gun: rings and ticks that turn with it.
class Table extends Control:
	var turn := 0.0
	var tint := UITheme.ACCENT

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_turn(v: float) -> void:
		if not is_equal_approx(v, turn):
			turn = v
			queue_redraw()

	func _draw() -> void:
		var mid := Vector2(size.x * 0.5, size.y * 0.86)
		var wide := size.x * 0.44
		var flat := minf(size.y * 0.11, wide * 0.24)
		for ring: Array in [[1.0, 0.30, 1.6], [0.90, 0.10, 1.0], [0.55, 0.10, 1.0]]:
			var pts := PackedVector2Array()
			for i in 73:
				pts.append(mid + Vector2(cos(TAU * i / 72.0) * wide, sin(TAU * i / 72.0) * flat) * float(ring[0]))
			draw_polyline(pts, Color(tint, ring[1]), ring[2], true)
		for i in 48:
			var a := TAU * i / 48.0 + turn
			var d := Vector2(cos(a) * wide, sin(a) * flat)
			var long := i % 12 == 0
			draw_line(mid + d * (0.90 if long else 0.95), mid + d, Color(tint, 0.75 if long else 0.22), 2.2 if long else 1.0, true)


## Soft light: bright in the middle, nothing at the edge.
static func glow(color: Color) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([color, Color(color, color.a * 0.4), Color(color, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 256
	t.height = 256
	return t
