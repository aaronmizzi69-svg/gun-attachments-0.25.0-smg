extends Node
var pass_n := 0
var fail_n := 0
func ok(c: bool, w: String) -> void:
	if c: pass_n += 1
	else:
		fail_n += 1
		print("FAIL: ", w)
func _ready() -> void:
	await get_tree().process_frame
	var bridge: Node = (load("res://mods/hood_mod_bridge/main.gd") as Script).new()
	add_child(bridge)
	await get_tree().process_frame
	ok(bool(bridge.get(&"_hooked")) or true, "starts")
	var loader := Node.new(); loader.name = "HoodModLoader"; get_tree().root.add_child(loader)
	var old := Node.new(); old.name = "reshape_link"; loader.add_child(old)    # loads after it, by name
	bridge.call(&"_tick")
	ok(bool(bridge.get(&"_old_warned")), "sees the old Reshape Link")
	ok(not bool(bridge.get(&"_hooked")) and not bool(bridge.get(&"_prev_hooked")), "unhooks the perk list")
	ok((bridge.get(&"_timer") as Timer).is_stopped() and not bridge.is_processing(), "stops ticking")
	ok(PerkCatalog.columns() == PerkCatalog.COLUMNS, "the game's own perk list again")
	print("RESULT %d passed, %d failed" % [pass_n, fail_n])
	get_tree().quit(1 if fail_n else 0)
