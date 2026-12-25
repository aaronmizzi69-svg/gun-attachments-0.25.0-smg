class_name UITheme
const PANEL := Color("121212")
const BORDER := Color("3a3a3a")
const TEXT := Color("ececec")
const FONT_LG := 20
static func apply_control_font(_c: Control) -> void:
	pass
static func apply_primary_button(b: Button) -> void:
	b.add_theme_color_override("font_color", Color.WHITE)
	b.set_meta(&"primary", true)
