extends PerkTreeView
## Shared mod unlocks (v1): the planner's UPGRADES tree, showing the mods' extra columns and perks
## from Engine meta "hood_mod_unlocks" (merged by the Heists add-on, unlocks_heists.gd). Only the
## planner's tree gets this script (the store upgrades tree, ShopPerkTreeView, is left alone).
## Any mod with the same copy of this file can install it; the others see hood_mod_unlocks().
## v1.2 (Gun Attachments 0.16.1): if the planner's UPGRADES tree is a class built on PerkTreeView
## rather than PerkTreeView itself, Gun Attachments builds this file on top of that class (_ext_for
## changes only the extends line). The mods' columns are then only added while the tree shows the
## game's own family perks (_hmu_planner); any other tree is drawn exactly as the game draws it.


## v2 (Gun Attachments 0.17): rows that take over a game perk (Heists.hmu_row), path locks drawn as
## LOCKED, and the "reset_paths" action. A v1 copy put on by another mod is upgraded in place.
## v3 (Gun Attachments 0.17.2): a row with "glyph": "reset" is drawn with a circular reset arrow
## instead of the game's dashed "?" box (rows with no item, like "Reset gun paths").


## v4 (Gun Attachments 0.21): a "craft" goal row (unlocks_heists.gd v3) is drawn LOCKED until every item
## on it is crafted, then unlocked; pressing it says what is left to craft. "glyph": "craft" draws a hammer.


## v5 (Gun Attachments 0.23): an "action": "toggle" row (unlocks_heists.gd v4) is an on/off switch: pressing
## it asks to switch it on or off; "glyph": "switch" draws a little switch, lit and pushed right when on.


func hood_mod_unlocks() -> int:
	return 5


func _ready() -> void:
	super._ready()
	hmu_attach()


## Listens to the tree's own presses (called again by the installing mod if the tree was ready already).
func hmu_attach() -> void:
	if not perk_pressed.is_connected(_hmu_on_pressed):
		perk_pressed.connect(_hmu_on_pressed)


func _hmu_heists() -> Object:
	return Heists if Heists != null and Heists.has_method(&"hmu_columns") else null


## True if this tree shows the family perks (the game's own perk ids), not a store's upgrades.
func _hmu_planner() -> bool:
	for col: Dictionary in super._columns():
		for row: Variant in col.get("perks", []):
			var id := StringName((row as Dictionary).get("id", &"")) if row is Dictionary else &""
			if id != &"":
				return Perks.has_perk(id)
	return false


func _columns() -> Array[Dictionary]:
	var heists := _hmu_heists()
	if heists == null or not _hmu_planner():
		return super._columns()
	var cols: Array[Dictionary] = []
	cols.assign(heists.call(&"hmu_columns"))
	return cols


func _hmu_row(id: StringName) -> Dictionary:
	if not _hmu_planner():
		return {}
	var heists := _hmu_heists()
	if heists != null and heists.has_method(&"hmu_row"):
		return heists.call(&"hmu_row", id)      # v2: mod perks and game perks a row takes over
	if Perks.has_perk(id):
		return {}
	for col: Dictionary in _columns():
		for row: Variant in col.get("perks", []):
			if StringName((row as Dictionary).get("id", &"")) == id:
				return row as Dictionary
	return {}


# v2: a perk on a path that was not chosen is drawn LOCKED (like one whose previous perk is missing).
func _state_of(id: StringName) -> int:
	var heists := _hmu_heists()
	if heists != null and heists.has_method(&"hmu_craft_missing") and _hmu_planner() \
			and not (heists.call(&"hmu_craft_missing", id) as Array).is_empty():
		return 2                        # v4: a goal not crafted yet
	if heists != null and heists.has_method(&"hmu_path_locked") and _hmu_planner() \
			and bool(heists.call(&"hmu_path_locked", id)):
		return 2
	return super._state_of(id)


func _price(id: StringName) -> int:
	var row := _hmu_row(id)
	if row.is_empty():
		return super._price(id)
	return 0 if bool(row.get("default", false)) else maxi(0, int(row.get("price", 0)))


func _previous(id: StringName) -> StringName:
	if (Perks.has_perk(id) and _hmu_heists() == null) or not _hmu_planner():
		return super._previous(id)
	var own := _hmu_row(id)
	if Perks.has_perk(id) and own.is_empty():
		return super._previous(id)     # a game perk no row takes over: the game's own order
	if String(own.get("action", "")) != "":
		return &""                              # v5: a reset or a switch needs nothing before it
	if own.has("requires") and StringName(own["requires"]) != &"":
		return StringName(own["requires"])      # v1.1: a perk in another column (e.g. the Shotgun)
	for col: Dictionary in _columns():
		var prev := &""
		for row: Variant in col.get("perks", []):
			var rid := StringName((row as Dictionary).get("id", &""))
			if rid == id:
				return prev
			prev = rid
	return super._previous(id)


func _is_soon(id: StringName) -> bool:
	var row := _hmu_row(id)
	return super._is_soon(id) if row.is_empty() else bool(row.get("soon", false))


func _is_default(id: StringName) -> bool:
	var row := _hmu_row(id)
	return super._is_default(id) if row.is_empty() else bool(row.get("default", false))


func _tooltip_for(id: StringName) -> String:
	var row := _hmu_row(id)
	if row.is_empty():
		return super._tooltip_for(id)
	var out := "%s\n%s" % [Loc.text(String(row.get("name", ""))), Loc.text(String(row.get("blurb", "")))]
	if Heists != null and not Heists.perk_unlocked(id):
		var why := Heists.perk_blocker(id)
		if not why.is_empty():
			out += "\n\n" + Loc.text(why)
	return out


# The planner fills its confirm box from the game's perk list, which has no mod perks. This runs
# after it (the planner connects first) and writes the mod perk's own name, price and blurb.
func _hmu_on_pressed(id: StringName) -> void:
	var row := _hmu_row(id)
	if row.is_empty():
		return
	var planner := get_parent()
	while planner != null and not ("_confirm_body" in planner):
		planner = planner.get_parent()
	if planner == null or StringName(planner.get("_perk_pending")) != id:
		return
	var body: Variant = planner.get("_confirm_body")
	if body is Label:
		if not (row.get("craft", []) as Array).is_empty():
			var why := Heists.perk_blocker(id) if not Heists.perk_unlocked(id) else "Done."
			(body as Label).text = "%s\n%s\n%s" % [String(row.get("name", "Goal")), String(row.get("blurb", "")), why]
		elif String(row.get("action", "")) == "toggle":
			var on := Heists.has_method(&"hmu_toggle_on") and bool(Heists.call(&"hmu_toggle_on", id))
			(body as Label).text = "%s\n%s\nSwitch it %s? (Free; you can switch it back any time.)" % [
				String(row.get("name", "Switch")), String(row.get("blurb", "")), "off" if on else "on"]
		elif String(row.get("action", "")) == "reset_paths":
			(body as Label).text = "Reset the gun paths for %s?\nEvery gun unlocked on any path is locked again (nothing else is touched)." % \
				GameState.format_money(_price(id))
		else:
			(body as Label).text = "Unlock %s for %s?\n%s" % [String(row.get("name", "this perk")),
				GameState.format_money(_price(id)), String(row.get("blurb", ""))]


# v3: a drawn glyph for a row that has no item picture ("glyph": "reset" = a circular arrow, like the
# game's own line icons: same colours as its clock and $ glyphs, greyed when locked).
func _draw_icon(area: Rect2, row: Dictionary, kind: StringName, state: int) -> void:
	if String(row.get("glyph", "")) == "craft":
		_hmu_draw_hammer(area, state)
		return
	if String(row.get("glyph", "")) == "switch":
		var on := Heists.has_method(&"hmu_toggle_on") and bool(Heists.call(&"hmu_toggle_on", StringName(row.get("id", &""))))
		_hmu_draw_switch(area, state, on)
		return
	if String(row.get("glyph", "")) != "reset":
		super._draw_icon(area, row, kind, state)
		return
	var ink := UITheme.ACCENT if state <= 1 else UITheme.TEXT_MUTED
	var center := area.get_center()
	var r := minf(area.size.x, area.size.y) * 0.32
	var width := maxf(2.0, r * 0.22)
	var a0 := deg_to_rad(-40.0)
	var a1 := deg_to_rad(250.0)          # the arc runs clockwise on screen from a0 to a1
	draw_arc(center, r, a0, a1, 32, ink, width, true)
	var tip_at := center + Vector2(cos(a1), sin(a1)) * r
	var along := Vector2(-sin(a1), cos(a1))  # the way the arc is going at its end
	var out := Vector2(cos(a1), sin(a1))
	var head := r * 0.62
	var pts := PackedVector2Array([
		tip_at + along * head * 0.75,
		tip_at - along * head * 0.25 + out * head * 0.6,
		tip_at - along * head * 0.25 - out * head * 0.6,
	])
	draw_colored_polygon(pts, ink)



# v4: a hammer (a craft goal): a tilted handle and a head across its top, in the reset arrow's colours.
func _hmu_draw_hammer(area: Rect2, state: int) -> void:
	var ink := UITheme.ACCENT if state <= 1 else UITheme.TEXT_MUTED
	var c := area.get_center()
	var r := minf(area.size.x, area.size.y) * 0.34
	var along := Vector2(1.0, -1.0).normalized()        # handle: lower left to upper right
	var across := Vector2(along.y, -along.x) * -1.0
	var w := maxf(2.0, r * 0.2)
	var base := c - along * r
	var top := c + along * r * 0.7
	draw_line(base, top, ink, w, true)
	var hw := r * 0.55
	var hd := r * 0.22
	var head := PackedVector2Array([
		top - across * hw - along * hd, top + across * hw * 0.7 - along * hd,
		top + across * hw * 0.7 + along * hd, top - across * hw + along * hd,
	])
	draw_colored_polygon(head, ink)


# v5: an on/off switch: a rounded track with a knob, pushed right and lit when on.
func _hmu_draw_switch(area: Rect2, state: int, on: bool) -> void:
	var ink := UITheme.ACCENT if state <= 1 else UITheme.TEXT_MUTED
	var c := area.get_center()
	var r := minf(area.size.x, area.size.y) * 0.34
	var half := Vector2(r, r * 0.5)
	var w := maxf(2.0, r * 0.16)
	var lx := c.x - half.x + half.y
	var rx := c.x + half.x - half.y
	draw_arc(Vector2(lx, c.y), half.y, PI * 0.5, PI * 1.5, 16, ink, w, true)
	draw_arc(Vector2(rx, c.y), half.y, -PI * 0.5, PI * 0.5, 16, ink, w, true)
	draw_line(Vector2(lx, c.y - half.y), Vector2(rx, c.y - half.y), ink, w, true)
	draw_line(Vector2(lx, c.y + half.y), Vector2(rx, c.y + half.y), ink, w, true)
	if on:
		draw_rect(Rect2(Vector2(lx, c.y - half.y * 0.55), Vector2(rx - lx, half.y * 1.1)), Color(ink, 0.35))
	draw_circle(Vector2(rx if on else lx, c.y), half.y * 0.62, ink if on else Color(ink, 0.7))
