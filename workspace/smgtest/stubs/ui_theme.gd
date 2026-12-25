class_name UITheme
const PANEL := Color("121212"); const PANEL_LIGHT := Color("1e1e1e"); const PANEL_HOVER := Color("2a2a2a"); const BORDER := Color("3a3a3a"); const TEXT := Color("ececec"); const TEXT_MUTED := Color("6e6e6e"); const ACCENT_DIM := Color("7a5d26"); const TEXT_DIM := Color("9a9a9a"); const ACCENT := Color("d9a441"); const FONT_SM := 13; const FONT_MD := 16; const FONT_LG := 20; const FONT_TITLE_PATH := "res://none.ttf"
static func get_theme() -> Theme: return Theme.new()
