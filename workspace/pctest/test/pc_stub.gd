extends Node
const CHEST := 5
const RIGS_EXT := "rigs_ext.gd"
const RIGS_SCRIPT := "res://mods/reshape_arms/rigs.gd"
const RIGS_NODE := ^"/root/HoodModLoader/reshape_arms/Rigs"
var _rigs_done := false
var _resynced := {}
var _state := {}
var logs: Array[String] = []
var told: Array[String] = []
func pouches_of(id: String) -> int:
	return {"pc_light": 2, "pc_heavy": 5}.get(id, 0)
func pouches_for(p: Node) -> int:
	return pouches_of(String(p.call(&"worn_id", CHEST)))
func is_ammo(id: StringName) -> bool:
	return ItemDB.is_ammo(id) or String(id).begins_with("rs_mag_")
func _kind_of(id: String) -> String:
	return "carrier" if id.begins_with("pc_") else ""
func tell_owner(_p: Node, t: String) -> void:
	told.append(t)
func _snapshot(player: Node) -> Dictionary:
	var chest := String(player.call(&"worn_id", CHEST))
	return {"chest": chest, "wear": 1.0, "pouches": pouches_of(chest)}
func _load_own(file: String) -> Script:
	return load("res://mods/plate_carriers/" + file) as Script
func _log(m: String) -> void:
	logs.append(m)
	print("  [pc] ", m)
func _err(m: String) -> void:
	logs.append("ERR " + m)
	print("  [pc ERR] ", m)


# 0.2.5 (host): the pouches are laid out again when their count is off and nothing else holds the slots
# after the pockets: after one of Reshape Arms' rigs came off (Reshape takes its slots out a moment
# after this mod's own layout ran), or anything else that changed the inventory's size.
## 0.2.6 (jo): with Reshape Outfitters installed, a note each time you load into a game (on each player's
## own screen) that the vest pouches wait while a backpack is on.
const OUTFITTERS_NODE := ^"/root/HoodModLoader/reshape_outfitters"
const OUTFIT_NOTICE := "Plate Carriers: vest pouches and Outfitters backpacks share the slots after your pockets. To keep Outfitters' backpack save safe, your vest pouches can't change while a backpack is on. Take the backpack off, change vests, then put it back on."
var _noticed_for := 0                   # the local player (instance id) the note was shown to


func _outfit_notice() -> void:
	var me: Node = UIManager.local_player
	if me == null or not is_instance_valid(me) or me.get_instance_id() == _noticed_for \
			or get_node_or_null(OUTFITTERS_NODE) == null:
		return
	_noticed_for = me.get_instance_id()
	UIManager.toast(OUTFIT_NOTICE, UIManager.ToastKind.INFO, 12.0)


var _frozen_told := {}                  # 0.2.6: player instance id -> told the pouches wait for the backpack


func _resync_pouches(player: Node, inv: Node) -> void:
	if inv == null or not inv.has_method(&"pc_layout") or not inv.has_method(&"pc_rig"):
		return
	if not (inv.call(&"pc_rig") as Array).is_empty():
		return
	var want := pouches_of(String(player.call(&"worn_id", CHEST)))
	if int(inv.call(&"pc_count")) == want:
		_frozen_told.erase(player.get_instance_id())
		return
	if inv.has_method(&"pc_frozen") and bool(inv.call(&"pc_frozen")):
		# 0.2.6: a Reshape Outfitters backpack is on: its slots are left where Outfitters put them
		if not _frozen_told.has(player.get_instance_id()):
			_frozen_told[player.get_instance_id()] = true
			tell_owner(player, "Backpack on: your vest pouches change when you take the backpack off.")
		return
	var dropped := int(inv.call(&"pc_layout", want))
	_state[player.get_instance_id()] = _snapshot(player)
	if dropped > 0:
		tell_owner(player, "No room for %d rounds from the vest pouches: dropped." % dropped)
	if not _resynced.has(player.get_instance_id()):
		_resynced[player.get_instance_id()] = true
		_log("%s: vest pouches laid out again (%d)" % [player.name, want])



func _hook_rigs() -> void:
	if _rigs_done:
		return
	var rigs := get_node_or_null(RIGS_NODE)
	if rigs == null:
		return
	_rigs_done = true
	if rigs.has_method(&"plate_carrier_rigs"):
		return
	var base := rigs.get_script() as Script
	if base == null or base.resource_path != RIGS_SCRIPT:
		_err("Reshape Arms' rigs run another script (%s): its rigs may take out the vest pouches" %
			(base.resource_path if base != null else "none"))
		return
	var ext := _load_own(RIGS_EXT)
	if ext == null:
		return
	if not _swap_script(rigs, ext):         # DECLARED in mod.json: rigs_ext.gd on Reshape Arms' Rigs node
		_err("could not extend Reshape Arms' rigs: they may take out the vest pouches")
		return
	var added := Callable(rigs, &"_on_node_added")
	if rigs.has_method(&"_on_node_added") and not rigs.get_tree().node_added.is_connected(added):
		rigs.get_tree().node_added.connect(added)
	var n := int(rigs.call(&"pc_fix_armor"))   # DECLARED in mod.json: Reshape's rig items' armour
	_log("Reshape Arms rigs: vest pouches kept (its rigs' slots only while one is worn) | rig armour from the best game vest (%d rigs)" % n)
# Gives a game node an add-on script (which extends the node's own script), keeping every value and
# every signal connection it has.
func _swap_script(node: Object, script: Script) -> bool:
	var keep := {}
	for prop: Dictionary in node.get_property_list():
		if int(prop.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			keep[prop.name] = node.get(prop.name)
	var links: Array[Dictionary] = []
	for sig: Dictionary in node.get_signal_list():
		for c: Dictionary in node.get_signal_connection_list(StringName(sig.name)):
			links.append(c)
	node.set_script(script)
	if node.get_script() != script:
		return false
	for key: String in keep:
		node.set(key, keep[key])
	for c: Dictionary in links:
		var sig := StringName(c.signal.get_name()) if c.signal is Signal else StringName(c.get("signal_name", ""))
		var target: Callable = c.callable
		if sig != &"" and target.is_valid() and not node.is_connected(sig, target):
			node.connect(sig, target, int(c.get("flags", 0)))
	return true
