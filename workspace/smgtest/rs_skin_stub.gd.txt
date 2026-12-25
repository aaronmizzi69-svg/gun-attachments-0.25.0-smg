extends Control
## Stand-in for Reshape UI's inventory screen: a header with its three tabs, a footer, its page.
var _header: HBoxContainer
var _tabs: Array = []
var _foot: Control
var _page := &"inventory"
var active := true
var _storage := false
var _quest_catalog := {}
var styled := 0
func _init() -> void:
	size = Vector2(1600, 900)
	_header = HBoxContainer.new()
	_header.position = Vector2(100, 40)
	_header.size = Vector2(900, 40)
	add_child(_header)
	for t in ["Inventory", "Skills", "Quests"]:
		var b := Button.new()
		b.text = t
		var tab := StringName(t.to_lower())
		b.pressed.connect(func() -> void: _page = tab)
		_header.add_child(b)
		_tabs.append(b)
	var gap := Control.new()
	_header.add_child(gap)
	_foot = Control.new()
	_foot.position = Vector2(100, 840)
	_foot.size = Vector2(900, 30)
	add_child(_foot)
	_style_tabs()
func _style_tabs() -> void:
	styled += 1
	for i in _tabs.size():
		var b: Button = _tabs[i]
		var lit: bool = ["inventory", "skills", "quests"][i] == String(_page)
		b.add_theme_color_override("font_color", Color.WHITE if lit else Color.GRAY)
