extends "res://scripts/autoload/heists.gd"
## Shared mod unlocks (v1): the game's Heists autoload, plus unlocks that mods add to the planner's
## UPGRADES tab. The game's perk list (PerkCatalog.COLUMNS) is a constant, so mods list their extra
## columns and perks in Engine meta "hood_mod_unlocks" and one mod gives Heists this script, keeping
## all its values. Any mod with the same copy of this file can install it; the others see
## hood_mod_unlocks() and only add to the list. Game perks go to the game's own code (super).
## Unlocked mod perks are kept in the same _perks list as the game's, so they are saved with them.
##
## A perk row: {"id", "name", "price", "blurb", "column", "after", "item" or "items", "default", "soon",
## "requires"}. "requires" (v1.1, optional): a perk in any column that must be unlocked first; without
## it, the perk before this one in its column must be.
##
## v2 (Gun Attachments 0.17): a row may take over one of the game's own perks (same id, e.g.
## "weapon_pistol"): its name, price, column and order then come from the row, and the game's copy is
## left out of its column. A column may "replace" a game column (it takes its place; the game's perks
## in it are dropped unless a row lists them). Rows with a "path" (v2): once a perk on one path is
## unlocked, the perks on every other path are locked until the paths are reset. A row with
## "action": "reset_paths" is not a perk: buying it takes back every unlocked perk that has a path.
## A copy of v1 (hood_mod_unlocks() == 1) installed by another mod is upgraded in place by Gun
## Attachments, keeping every value.
##
## v3 (Gun Attachments 0.21): a row with "craft": [item ids] is a goal, not a purchase: it counts as
## unlocked once every one of those items has been made (the host marks each the first time a player
## of the crew has it: hmu_mark_made), and it can't be bought. Rows after it in its column (or that
## "require" it) open then. The marks are kept in the same saved _perks list ("hmu_made:<item>").
##
## v4 (Gun Attachments 0.23): a row with "action": "toggle" is an on/off switch, not a perk: it is never
## "owned", costs nothing, needs no perk before it, and buying it flips its mark ("hmu_on:<id>", in the
## same saved _perks list). hmu_toggle_on(id) reads it. Its "toast_on" / "toast_off" are told to the crew.
## Also v4: action rows ("toggle", "reset_paths") never need the row above them and can always be
## bought (a reset with no path chosen just takes nothing back), and a row with "first": true is put at
## the top of its column.

const HMU_META := &"hood_mod_unlocks"

var _hmu_serial := -1
var _hmu_cols: Array[Dictionary] = []


func hood_mod_unlocks() -> int:
	return 4


const HMU_ON := "hmu_on:"


## v4: true when the "toggle" row [param id] is switched on (off until it is first switched).
func hmu_toggle_on(id: StringName) -> bool:
	return bool(_perks.get(HMU_ON + String(id), false))


const HMU_MADE := "hmu_made:"


## v3: the items of a "craft" row not made yet ([] when the row has none or all are made).
func hmu_craft_missing(id: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for item: Variant in _hmu_perk(id).get("craft", []):
		if not bool(_perks.get(HMU_MADE + String(item), false)):
			out.append(StringName(item))
	return out


## v3: true if the row is a "craft" goal.
func hmu_is_craft(id: StringName) -> bool:
	return not (_hmu_perk(id).get("craft", []) as Array).is_empty()


## v3 (host): this item was made (or a player of the crew has it). Returns true if that is new.
func hmu_mark_made(item_id: StringName) -> bool:
	if not NetUtil.is_server(self) or item_id == &"" or bool(_perks.get(HMU_MADE + String(item_id), false)):
		return false
	var goals: Array[Dictionary] = []
	for row: Dictionary in _hmu_rows():
		if (row.get("craft", []) as Array).has(item_id) or (row.get("craft", []) as Array).has(String(item_id)):
			if not hmu_craft_missing(StringName(row.get("id", &""))).is_empty():
				goals.append(row)
	_perks[HMU_MADE + String(item_id)] = true
	for row: Dictionary in goals:
		if hmu_craft_missing(StringName(row.get("id", &""))).is_empty():
			_toast_all("%s done: the next unlocks are open." % String(row.get("name", "Goal")), true)
	_notify()
	_push_state()
	return true


func _hmu_item_name(id: StringName) -> String:
	var it := ItemDB.get_item(id)
	return it.display_name if it != null else String(id)


## v2: the shared row for this id (a mod's perk, or a game perk a row takes over), or {}.
func hmu_row(id: StringName) -> Dictionary:
	return _hmu_perk(id)


## v2: the path this perk is on, or &"".
func hmu_path_of(id: StringName) -> StringName:
	return StringName(_hmu_perk(id).get("path", &""))


## v2: the path already chosen (the one with an unlocked perk), or &"" if none is.
func hmu_chosen_path() -> StringName:
	for row: Dictionary in _hmu_rows():
		var path := StringName(row.get("path", &""))
		if path != &"" and String(row.get("action", "")) == "" and bool(_perks.get(String(row.get("id", "")), false)):
			return path
	return &""


## v2: true if this perk's path is locked because another path was chosen.
func hmu_path_locked(id: StringName) -> bool:
	var path := hmu_path_of(id)
	if path == &"" or perk_unlocked(id):
		return false
	for row: Dictionary in _hmu_rows():
		var other := StringName(row.get("path", &""))
		if other != &"" and other != path and String(row.get("action", "")) == "" \
				and bool(_perks.get(String(row.get("id", "")), false)):
			return true
	return false


func _hmu_path_name(path: StringName) -> String:
	for col: Dictionary in hmu_columns():
		if StringName(col.get("id", &"")) == path:
			return String(col.get("name", String(path).to_upper()))
	return String(path).to_upper()


func perk_unlocked(id: StringName) -> bool:
	var row := _hmu_perk(id)
	if row.is_empty():
		return super.perk_unlocked(id)
	if String(row.get("action", "")) != "":
		return false                    # an action (reset) is never "owned"
	if not (row.get("craft", []) as Array).is_empty():
		return hmu_craft_missing(id).is_empty()     # v3: a goal is reached by crafting, never bought
	return bool(row.get("default", false)) or bool(_perks.get(String(id), false))


func perk_blocker(id: StringName) -> String:
	var row := _hmu_perk(id)
	if row.is_empty():
		return super.perk_blocker(id)
	if perk_unlocked(id):
		return "Already unlocked."
	if bool(row.get("soon", false)):
		return "Coming soon."
	var missing := hmu_craft_missing(id)
	if not missing.is_empty():
		var names: Array[String] = []
		for item: StringName in missing:
			names.append(_hmu_item_name(item))
		return "Craft these first (inventory, Crafting tab): %s." % ", ".join(names)
	var gate := Unlocks.lock_reason(UnlockCatalog.PLANNER_UPGRADES)
	if not gate.is_empty():
		return gate
	if String(row.get("action", "")) == "toggle":
		return ""                       # v4: a switch is always free to flip
	var is_action := String(row.get("action", "")) != ""
	if not is_action and hmu_path_locked(id):
		return "Locked: you went down the %s path. Reset the gun paths to switch." % _hmu_path_name(hmu_chosen_path())
	var prev := _hmu_previous(id) if not is_action else &""
	if prev != &"" and not perk_unlocked(prev):
		return "Unlock %s first." % _hmu_name(prev)
	var price := _hmu_price(row)
	if GameState == null or GameState.bank_balance() < price:
		return "Need %s in the family bank." % GameState.format_money(price)
	return ""


func _server_unlock_perk(id: StringName, player: Player) -> void:
	var row := _hmu_perk(id)
	if row.is_empty():
		super._server_unlock_perk(id, player)
		return
	if not NetUtil.is_server(self) or perk_unlocked(id):
		return
	var why := perk_blocker(id)
	if not why.is_empty():
		_tell(player, why, false)
		return
	if String(row.get("action", "")) == "toggle":
		var on := not hmu_toggle_on(id)
		if on:
			_perks[HMU_ON + String(id)] = true
		else:
			_perks.erase(HMU_ON + String(id))
		var said := String(row.get("toast_on" if on else "toast_off", ""))
		_toast_all(said if said != "" else "%s: %s." % [String(row.get("name", "Switch")), "on" if on else "off"], true)
		_notify()
		_push_state()
		return
	var price := _hmu_price(row)
	if price > 0 and not GameState.bank_try_spend(price):
		_tell(player, "Need %s in the family bank." % GameState.format_money(price), false)
		return
	if String(row.get("action", "")) == "reset_paths":
		var gone := 0
		for other: Dictionary in _hmu_rows():
			var oid := String(other.get("id", ""))
			if StringName(other.get("path", &"")) != &"" and String(other.get("action", "")) == "" and _perks.has(oid):
				_perks.erase(oid)
				gone += 1
		_toast_all("Gun paths reset (%d unlock%s taken back)." % [gone, "" if gone == 1 else "s"], true)
		_notify()
		_push_state()
		return
	_perks[String(id)] = true
	_toast_all("%s unlocked." % String(row.get("name", "Perk")), true)
	_notify()
	_push_state()


func item_locked(item_id: StringName) -> bool:
	if item_id != &"":
		for row: Dictionary in _hmu_rows():
			if _hmu_items(row).has(item_id):
				return not perk_unlocked(StringName(row.get("id", &"")))
	return super.item_locked(item_id)


# ---- the merged list ----------------------------------------------------------------

func _hmu_reg() -> Dictionary:
	if not Engine.has_meta(HMU_META):
		return {}
	var reg: Variant = Engine.get_meta(HMU_META)
	return reg if reg is Dictionary else {}


# Only the mods' perk rows (each with its "column").
func _hmu_rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for row: Variant in _hmu_reg().get("perks", []):
		if row is Dictionary:
			out.append(row as Dictionary)
	return out


func _hmu_perk(id: StringName) -> Dictionary:
	if id == &"":
		return {}
	for row: Dictionary in _hmu_rows():
		if StringName(row.get("id", &"")) == id:
			return row
	return {}


func _hmu_items(row: Dictionary) -> Array[StringName]:
	var out: Array[StringName] = []
	if row.has("item") and StringName(row["item"]) != &"":
		out.append(StringName(row["item"]))
	for id: Variant in row.get("items", []):
		if not out.has(StringName(id)):
			out.append(StringName(id))
	return out


func _hmu_price(row: Dictionary) -> int:
	return 0 if bool(row.get("default", false)) else maxi(0, int(row.get("price", 0)))


func _hmu_name(id: StringName) -> String:
	for col: Dictionary in hmu_columns():
		for row: Variant in col.get("perks", []):
			if StringName((row as Dictionary).get("id", &"")) == id:
				return String((row as Dictionary).get("name", "the previous perk"))
	return "the previous perk"


# The perk that must be unlocked first: the row's "requires" if it has one, otherwise the perk
# before it in its column, like the game's own perks.
func _hmu_previous(id: StringName) -> StringName:
	var own := _hmu_perk(id)
	if own.has("requires") and StringName(own["requires"]) != &"":
		return StringName(own["requires"])
	for col: Dictionary in hmu_columns():
		var prev := &""
		for row: Variant in col.get("perks", []):
			var rid := StringName((row as Dictionary).get("id", &""))
			if rid == id:
				return prev
			prev = rid
	return &""


## The game's columns with the mods' columns and perks put in. Same for every copy of this file.
func hmu_columns() -> Array[Dictionary]:
	var reg := _hmu_reg()
	var serial := int(reg.get("serial", 0))
	if serial == _hmu_serial and not _hmu_cols.is_empty():
		return _hmu_cols
	var cols: Array[Dictionary] = []
	var taken := {}                     # v2: game perks that a row takes over
	for row: Dictionary in _hmu_rows():
		taken[String(row.get("id", ""))] = true
	for col: Dictionary in PerkCatalog.columns():
		var copy: Dictionary = col.duplicate(true)
		var keep: Array = []
		for row: Variant in copy.get("perks", []):
			if not taken.has(String((row as Dictionary).get("id", ""))):
				keep.append(row)
		copy["perks"] = keep
		cols.append(copy)
	for extra: Variant in reg.get("columns", []):
		if not (extra is Dictionary):
			continue
		var cid := StringName((extra as Dictionary).get("id", &""))
		if cid == &"" or _hmu_col_index(cols, cid) >= 0:
			continue
		var replaces := _hmu_col_index(cols, StringName((extra as Dictionary).get("replace", &"")))
		if replaces >= 0:               # v2: takes the game column's place; its own perks go
			cols[replaces] = {
				"id": cid,
				"name": String((extra as Dictionary).get("name", String(cid).to_upper())),
				"kind": StringName((extra as Dictionary).get("kind", &"unlock")),
				"perks": [],
			}
			continue
		var col := {
			"id": cid,
			"name": String((extra as Dictionary).get("name", String(cid).to_upper())),
			"kind": StringName((extra as Dictionary).get("kind", &"unlock")),
			"perks": [],
		}
		var at := _hmu_col_index(cols, StringName((extra as Dictionary).get("after", &"")))
		if at >= 0:
			cols.insert(at + 1, col)
		else:
			cols.append(col)
	for row: Dictionary in _hmu_rows():
		var at := _hmu_col_index(cols, StringName(row.get("column", &"")))
		if at < 0:
			continue
		var perks: Array = cols[at].get("perks", [])
		var id := StringName(row.get("id", &""))
		var known := false
		for old: Variant in perks:
			if StringName((old as Dictionary).get("id", &"")) == id:
				known = true
		if id == &"" or known:
			continue
		var copy: Dictionary = row.duplicate(true)
		copy.erase("column")
		copy.erase("after")
		var after := StringName(row.get("after", &""))
		var put := perks.size()
		if bool(row.get("first", false)):
			put = 0                     # v4: top of its column
		else:
			for i in perks.size():
				if after != &"" and StringName((perks[i] as Dictionary).get("id", &"")) == after:
					put = i + 1
					break
		perks.insert(put, copy)
		cols[at]["perks"] = perks
	_hmu_cols = cols
	_hmu_serial = serial
	return _hmu_cols


func _hmu_col_index(cols: Array[Dictionary], id: StringName) -> int:
	if id == &"":
		return -1
	for i in cols.size():
		if StringName(cols[i].get("id", &"")) == id:
			return i
	return -1
