extends Node
## Gun Attachments 0.37.0: keeps the upgrade path there whatever other mods do. Once a second it looks at the game's Heists node
## and at the shared list of unlocks: if another mod's script pushed the shared add-on off, it goes back on top of that script; if
## rows or columns of this mod went missing from the list, they are put back. The gunsmith's UPGRADES page (upgrades_page.gd) reads
## the path from here and not from the planner's screen, so it works even if another mod replaces that screen.

const REG := &"hood_mod_unlocks"

var mod: Node
var _t := 3.0
var _exts := {}
var _cols: Array = []                    # this mod's columns and rows, as they were registered
var _rows: Array = []
var _said := {}


func _init() -> void:
	name = "PathGuard"


## Called after every registration: what has to be there from now on.
func remember(col_ids: Array, row_ids: Array) -> void:
	var reg := _reg()
	_cols = (reg.get("columns", []) as Array).filter(func(c: Variant) -> bool: return c is Dictionary and col_ids.has(String((c as Dictionary).get("id", "")))).map(func(c: Dictionary) -> Dictionary: return c.duplicate(true))
	_rows = (reg.get("perks", []) as Array).filter(func(r: Variant) -> bool: return r is Dictionary and row_ids.has(String((r as Dictionary).get("id", "")))).map(func(r: Dictionary) -> Dictionary: return r.duplicate(true))


func _reg() -> Dictionary:
	var reg: Variant = Engine.get_meta(REG) if Engine.has_meta(REG) else null
	return reg if reg is Dictionary else {}


func heists() -> Node:
	return get_node_or_null(^"/root/Heists")


func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0 and mod != null:
		_t = 1.0
		look()


func look() -> void:
	var put := 0
	for pair: Array in [["columns", _cols], ["perks", _rows]]:
		var there := {}
		for row: Variant in _reg().get(pair[0], []):
			if row is Dictionary:
				there[String((row as Dictionary).get("id", ""))] = true
		for row: Dictionary in pair[1]:
			if not there.has(String(row.id)):
				mod.call(&"_hmu_put", pair[0], row.duplicate(true), "id")
				put += 1
	if put > 0:
		_note("UPGRADES: %d of this mod's entries had gone from the shared list and were put back" % put)
	var h := heists()
	if h == null or h.has_method(&"hood_mod_unlocks"):
		return
	var s := h.get_script() as Script
	var ext: Script = mod.call(&"_ext_for", s, "unlocks_heists.gd", _exts) if s != null else null
	if ext != null and bool(mod.call(&"_swap_script", h, ext)):
		_note("UPGRADES: another mod's script (%s) had taken the unlocks off; they are back on top of it" % s.resource_path)
	else:
		_note("UPGRADES: another mod's script (%s) is on the game's unlocks and this mod's can't go on top of it" % (s.resource_path if s != null else "none"))


func _note(text: String) -> void:
	if not _said.has(text):
		_said[text] = true
		mod.call(&"_err", text)


## This mod's columns with their rows, in order: from the game's Heists node, or put together here if that can't give them.
func path() -> Array:
	var mine := {}
	for c: Dictionary in _cols:
		mine[String(c.id)] = true
	var h := heists()
	if h != null and h.has_method(&"hmu_columns"):
		var out: Array = (h.call(&"hmu_columns") as Array).filter(func(c: Dictionary) -> bool: return mine.has(String(c.get("id", ""))))
		if out.size() == _cols.size():
			return out
	return _cols.map(func(c: Dictionary) -> Dictionary: return {"id": c.id, "name": c.name, "perks": _rows.filter(func(r: Dictionary) -> bool: return String(r.get("column", "")) == String(c.id))})


## "done", "open" (can be bought now), "poor" (only money is missing), "locked", "goal" (to be crafted) or "action".
func state(row: Dictionary) -> Array:
	var h := heists()
	var id := StringName(row.id)
	if h == null or not h.has_method(&"hmu_row"):
		return ["locked", "The game's unlocks can't be reached right now."]
	if String(row.get("action", "")) != "":
		var on := h.has_method(&"hmu_toggle_on") and bool(h.call(&"hmu_toggle_on", id))
		return ["action", "On" if on else String(h.call(&"perk_blocker", id))]
	if bool(h.call(&"perk_unlocked", id)):
		return ["done", ""]
	var why := String(h.call(&"perk_blocker", id))
	if not (h.call(&"hmu_craft_missing", id) as Array).is_empty():
		return ["goal", why]
	return ["open" if why == "" else ("poor" if why.begins_with("Need ") else "locked"), why]


func buy(id: StringName) -> void:
	if bool(mod.call(&"_is_host")):
		_server_buy(id, mod.call(&"local_player"))
	else:
		_rpc_buy.rpc_id(NetUtil.SERVER_ID, String(id))


@rpc("any_peer", "call_remote", "reliable")
func _rpc_buy(id: String) -> void:
	if bool(mod.call(&"_is_host")):
		_server_buy(StringName(id), mod.call(&"_player_of_peer", multiplayer.get_remote_sender_id()))


func _server_buy(id: StringName, player: Node) -> void:
	var h := heists()
	if h == null or player == null or not h.has_method(&"hmu_row") or (h.call(&"hmu_row", id) as Dictionary).is_empty():
		return
	h.call(&"_server_unlock_perk", id, player)       # the game's own check, price and message
