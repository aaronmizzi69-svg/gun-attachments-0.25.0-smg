extends Node
## Gun Attachments 0.37.0: skins, saved builds and kill counts for main.gd. What is the player's own (player_file.gd) stays on
## their machine; which skin is on whose gun goes through the host, like the attachments, so everyone sees it.

const PlayerFile := preload("res://mods/gun_attachments/player_file.gd")
const Skins := preload("res://mods/gun_attachments/skins.gd")
const META := &"ga_extras"
const SAVE_EVERY := 2.0

var mod: Node                            # main.gd
var mine: PlayerFile
var skins: Skins
var try_on := {}                         # gun -> skin shown in the gunsmith only (under the mouse); "gun+" -> the same for its attachments
var quiet_until := 0                     # msec: "fitted" toasts are left out while a build goes on
var _table := {}                         # host: peer -> {gun: skin}
var _seen := {}                          # clients: the same, from the host
var _told := ""
var _sent := ""
var _t := 0.0
var _save_t := 0.0


func _init() -> void:
	name = "Extras"
	mine = PlayerFile.new()
	skins = Skins.new()
	skins.name = "Skins"
	add_child(skins)


func start(main: Node) -> void:
	mod = main
	skins.log_fn = Callable(mod, &"_err")
	var said := mine.load_file()
	if said != "":
		mod.call(&"_err", said)
	Engine.set_meta(META, self)
	mod.call(&"_log", "your own file: %d guns with a skin, %d builds, %d kills counted (the same in every save)" % [mine.skins.size(),
		mine.builds.values().reduce(func(n: int, l: Array) -> int: return n + l.size(), 0), mine.total_kills()])


func _exit_tree() -> void:
	mine.save_if_needed()
	if Engine.has_meta(META) and Engine.get_meta(META) == self:
		Engine.remove_meta(META)


func _process(delta: float) -> void:
	_save_t -= delta
	if _save_t <= 0.0:
		_save_t = SAVE_EVERY
		var bad := mine.save_if_needed()
		if bad != "" and mod != null:
			mod.call(&"_err", bad)
	_t -= delta
	if _t <= 0.0 and mod != null and is_inside_tree():
		_t = 0.5
		_share()


# ---- SKINS ------------------------------------------------------------------------------------------

func skin_of(player: Node, gun: StringName) -> String:
	return _worn(player, String(gun))


## v0.39.0: the skin on what is fitted on this gun.
func part_skin_of(player: Node, gun: StringName) -> String:
	return _worn(player, String(gun) + "+")


func _worn(player: Node, key: String) -> String:
	if player == null or not is_instance_valid(player):
		return ""
	if bool(player.get(&"is_local")):
		return String(mine.skins.get(key, ""))
	var peer := int(player.get(&"peer_id"))
	var from: Dictionary = _table if bool(mod.call(&"_is_host")) else _seen
	return String((from.get(peer, {}) as Dictionary).get(key, ""))


## Main.gd, after it has fitted a gun: its skin goes on (or off).
func dress(player: Node, host: Node3D, item: ItemData, look_again: bool) -> void:
	skins.paint(host, item, skin_of(player, item.id), look_again, part_skin_of(player, item.id))


func dress_preview(host: Node3D, item: ItemData) -> void:
	var id := String(item.id)
	skins.paint(host, item, String(try_on.get(id, mine.skins.get(id, ""))), true, String(try_on.get(id + "+", mine.skins.get(id + "+", ""))))


## The set the gun and its attachments wear now, "" for none.
func set_on(gun: StringName) -> String:
	return Skins.set_of(String(mine.skins.get(String(gun), "")), String(mine.skins.get(String(gun) + "+", "")))


static func _row(skin: String) -> Dictionary:
	return Skins.SKINS.get(skin, Skins.PARTS.get(skin, {"need": {"kills": 1 << 30}}))


func skin_open(gun: StringName, skin: String) -> bool:
	if skin == "":
		return true
	var need: Dictionary = _row(skin).need
	if need.has("kills"):
		return int(mine.kills.get(String(gun), 0)) >= int(need.kills)
	if need.has("total"):
		return mine.total_kills() >= int(need.total)
	if need.has("medal"):
		return mine.medal(String(gun)) >= int(need.medal)
	return true


## [what it takes, how far you are 0..1]
func skin_need(gun: StringName, skin: String) -> Array:
	var need: Dictionary = _row(skin).need
	if need.has("kills"):
		var k := int(mine.kills.get(String(gun), 0))
		return ["%d of %d kills with this gun" % [mini(k, need.kills), need.kills], clampf(k / float(need.kills), 0.0, 1.0)]
	if need.has("total"):
		var t := mine.total_kills()
		return ["%d of %d kills with any gun" % [mini(t, need.total), need.total], clampf(t / float(need.total), 0.0, 1.0)]
	if need.has("medal"):
		return ["%s medal on the range with this gun" % ["", "Bronze", "Silver", "Gold"][int(need.medal)], mine.medal(String(gun)) / float(need.medal)]
	return ["Free", 1.0]


## parts: on what is fitted on the gun, not on the gun itself.
func wear_skin(gun: StringName, skin: String, parts := false) -> bool:
	if not skin_open(gun, skin) or not (skin == "" or (Skins.PARTS if parts else Skins.SKINS).has(skin)):
		return false
	var key := String(gun) + ("+" if parts else "")
	if skin == "":
		mine.skins.erase(key)
	else:
		mine.skins[key] = skin
	mine.touch()
	_t = 0.0
	return true


static func clean(data: Variant) -> Dictionary:
	var out := {}
	if data is Dictionary:
		for gun: Variant in data:
			var known: Dictionary = Skins.PARTS if str(gun).ends_with("+") else Skins.SKINS
			if known.has(str((data as Dictionary)[gun])) and out.size() < 128 and str(gun).length() < 40:
				out[str(gun)] = str((data as Dictionary)[gun])
	return out


func _share() -> void:
	if not bool(mod.call(&"_online")):
		_told = ""
		_sent = ""
		return
	if bool(mod.call(&"_is_host")):
		_table[multiplayer.get_unique_id()] = clean(mine.skins)
		var text := var_to_str(_table)
		if text != _sent:
			_sent = text
			_rpc_skins.rpc(_table)
	else:
		var text := var_to_str(clean(mine.skins))
		if text != _told:
			_told = text
			_rpc_my_skins.rpc_id(NetUtil.SERVER_ID, clean(mine.skins))


func peer_came() -> void:
	_sent = ""


func peer_left(peer: int) -> void:
	_table.erase(peer)
	_seen.erase(peer)


func session_over() -> void:
	_table = {}
	_seen = {}
	_told = ""
	_sent = ""


@rpc("any_peer", "call_remote", "reliable")
func _rpc_my_skins(data: Dictionary) -> void:
	if bool(mod.call(&"_is_host")):
		_table[multiplayer.get_remote_sender_id()] = clean(data)


@rpc("authority", "call_remote", "reliable")
func _rpc_skins(table: Dictionary) -> void:
	if not NetUtil.from_server(self):
		return
	_seen = {}
	for peer: Variant in table:
		_seen[int(peer)] = clean(table[peer])


# ---- KILLS --------------------------------------------------------------------------------------------

## The host, from the bullet that did it (headshots/headshot_shot.gd).
func killed(gun: StringName, shooter: int) -> void:
	if gun == &"":
		return
	if not bool(mod.call(&"_online")) or shooter == multiplayer.get_unique_id():
		_count_kill(String(gun))
	elif multiplayer.get_peers().has(shooter):
		_rpc_kill.rpc_id(shooter, String(gun))


@rpc("authority", "call_remote", "reliable")
func _rpc_kill(gun: String) -> void:
	if NetUtil.from_server(self) and ItemDB.get_item(StringName(gun)) != null:
		_count_kill(gun)


func _count_kill(gun: String) -> void:
	var before := _open_on(gun)
	mine.add_kill(gun)
	_tell_new(gun, before)


func _open_on(gun: String) -> Array:
	return (Skins.SKINS.keys() + Skins.PARTS.keys()).filter(func(s: String) -> bool: return skin_open(StringName(gun), s))


func _tell_new(gun: String, before: Array) -> void:
	var item := ItemDB.get_item(StringName(gun))
	for s: String in _open_on(gun):
		if not before.has(s) and item != null:
			UIManager.toast("New %s for the %s: %s" % ["attachment skin" if Skins.PARTS.has(s) else "skin", item.display_name, _row(s).name], UIManager.ToastKind.GOOD, 3.5)


## The range is over: keeps the score. Returns [new best, skins it opened].
func range_result(gun: StringName, drill: String, score: int, medal: int) -> Array:
	var before := _open_on(String(gun))
	var better := mine.add_score(String(gun), drill, score, medal)
	return [better, _open_on(String(gun)).filter(func(s: String) -> bool: return not before.has(s))]


# ---- BUILDS -------------------------------------------------------------------------------------------

func builds_of(gun: StringName) -> Array:
	return mine.builds.get(String(gun), [])


# What is on the gun now, without what is built into it.
func fitted_now(gun: StringName) -> Dictionary:
	var row: Dictionary = (mod.call(&"menu_fitted", mod.call(&"local_player"), gun) as Dictionary).duplicate()
	for slot: Variant in row.keys():
		if String(row[slot]) == "" or String(mod.call(&"menu_slot_state", gun, String(slot))) == "builtin":
			row.erase(slot)
	return row


## Keeps what is on the gun as a build: a new one, or over build `at`.
func keep_build(gun: StringName, title: String, at := -1) -> bool:
	var list: Array = mine.builds.get_or_add(String(gun), [])
	var b := {"name": title.strip_edges().left(18), "row": fitted_now(gun), "skin": String(mine.skins.get(String(gun), "")), "parts": String(mine.skins.get(String(gun) + "+", "")),
		"color": String(mod.call(&"laser_color_of", mod.call(&"local_player"), gun)) if fitted_now(gun).has("laser") else ""}
	if b.name == "":
		b.name = "Build %d" % (list.size() + 1)
	if at >= 0 and at < list.size():
		list[at] = b
	elif list.size() < PlayerFile.BUILDS_MAX:
		list.append(b)
	else:
		return false
	mine.touch()
	return true


func rename_build(gun: StringName, at: int, title: String) -> void:
	var list := builds_of(gun)
	if at >= 0 and at < list.size() and title.strip_edges() != "":
		list[at].name = title.strip_edges().left(18)
		mine.touch()


func drop_build(gun: StringName, at: int) -> void:
	var list := builds_of(gun)
	if at >= 0 and at < list.size():
		list.remove_at(at)
		mine.touch()


## The parts of a build that are neither on the gun nor in the bag (or don't exist or fit any more).
func missing(gun: StringName, build: Dictionary) -> Array:
	var out: Array = []
	var now := fitted_now(gun)
	var me: Node = mod.call(&"local_player")
	for slot: String in build.row:
		var att: String = build.row[slot]
		if String(now.get(slot, "")) != att and (int(mod.call(&"menu_owned", me, gun, att)) <= 0 or not (mod.call(&"menu_options", gun, slot) as Array).has(att)):
			out.append(att)
	return out


func is_on(gun: StringName, build: Dictionary) -> bool:
	return fitted_now(gun) == build.row and String(mine.skins.get(String(gun), "")) == String(build.skin) and String(mine.skins.get(String(gun) + "+", "")) == String(build.get("parts", ""))


## Puts a build on the gun with what is in the bag; slots whose part is missing keep what they have. Returns how many are missing.
func use_build(gun: StringName, build: Dictionary) -> int:
	var now := fitted_now(gun)
	var short := missing(gun, build)
	var row: Dictionary = build.row
	quiet_until = Time.get_ticks_msec() + 1500
	for slot: String in ["grip", "muzzle", "laser", "optic", "magazine", "stock", "tape"]:      # off first; a grip before the tape under it
		if now.has(slot) and not row.has(slot):
			mod.call(&"menu_fit", gun, slot, "")
	for slot: String in ["tape", "grip", "muzzle", "laser", "optic", "magazine", "stock"]:
		if row.has(slot) and String(now.get(slot, "")) != String(row[slot]) and not short.has(row[slot]):
			mod.call(&"menu_fit", gun, slot, String(row[slot]))
	if String(build.color) != "" and row.has("laser") and not short.has(row.laser):
		mod.call(&"request_color", gun, String(build.color))
	if skin_open(gun, String(build.skin)):
		wear_skin(gun, String(build.skin))
	wear_skin(gun, String(build.get("parts", "")), true)
	return short.size()


## Taking these off would throw them away: they are part worn out (main.gd's rule).
func worn_off(gun: StringName, build: Dictionary) -> int:
	var n := 0
	var now := fitted_now(gun)
	var defs: Dictionary = mod.call(&"menu_defs", gun)
	for slot: String in now:
		var full := int((defs.get(now[slot], {}) as Dictionary).get("wear_shots", 0))
		if full > 0 and String((build.row as Dictionary).get(slot, "")) != String(now[slot]) and int(mod.call(&"wear_left", mod.call(&"local_player"), gun, slot)) < full:
			n += 1
	return n
