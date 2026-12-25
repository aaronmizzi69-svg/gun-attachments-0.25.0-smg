extends Node
var ok := 0
var bad := 0
var player: Node
var inv: Node
var rigs: Node
var pc: Node

func check(what: String, cond: bool) -> void:
	if cond:
		ok += 1
	else:
		bad += 1
	print(("PASS " if cond else "FAIL ") + what)

func tick(n := 1) -> void:
	for i in n:
		rigs._process(0.3)

func scan() -> void:
	pc._resync_pouches(player, inv)

func settle() -> void:            # what main.gd's _settle does to the pouches after the chest changed
	inv.pc_layout(pc.pouches_for(player))

func size() -> int:
	return inv.slots.size()

func put(i: int, id: String, n: int) -> void:
	inv.slots[i] = {"id": StringName(id), "count": n}

func count(id: String) -> int:
	var c := 0
	for s: Dictionary in inv.slots:
		if String(s.get("id", "")) == id:
			c += int(s.get("count", 0))
	return c

func _ready() -> void:
	ItemDB.add("pistol_ammo", 50)
	ItemDB.add("apple", 5)
	ItemDB.add("body_vest_medium", 1, ItemData.ArmorSlot.CHEST, 0.3, 100.0)
	ItemDB.add("pc_light", 1, ItemData.ArmorSlot.CHEST, 0.2, 0.0)
	ItemDB.add("pc_heavy", 1, ItemData.ArmorSlot.CHEST, 0.2, 0.0)
	ItemDB.add("pc_heavy_ceramic_ceramic", 1, ItemData.ArmorSlot.CHEST, 0.6, 2000.0)
	var loader := Node.new(); loader.name = "HoodModLoader"; get_tree().root.add_child.call_deferred(loader)
	var host := Node.new(); host.name = "reshape_arms"; host.set_script(load("res://test/host.gd")); loader.add_child(host)
	rigs = (load("res://mods/reshape_arms/rigs.gd") as Script).new()
	rigs.name = "Rigs"; rigs.set("host", host); host.add_child(rigs)
	pc = (load("res://test/pc_stub.gd") as Script).new(); pc.name = "PC"; add_child(pc)
	Engine.set_meta(&"plate_carriers_mod", pc)
	player = (load("res://test/player.gd") as Script).new(); player.name = "Player"
	inv = (load("res://mods/plate_carriers/pouch_inventory.gd") as Script).new(); inv.name = "Inventory"
	player.add_child(inv); player.inventory = inv
	player.add_to_group(&"player")
	add_child(player)
	UIManager.local_player = player
	await get_tree().process_frame
	await get_tree().process_frame
	rigs.set_process(false)
	rigs.get("_first_seen")[player.get_instance_id()] = -1000000
	run()
	print("RESULT %d passed, %d failed" % [ok, bad])
	get_tree().quit(1 if bad > 0 else 0)

func run() -> void:
	check("start: 20 pockets", size() == 20)
	print("-- A: Reshape Arms 3.1 as shipped (the bug)")
	player.wear("pc_heavy"); settle()
	check("heavy carrier: 5 pouches laid out (25 slots)", size() == 25)
	put(21, "pistol_ammo", 30)
	tick()
	check("bug reproduced: Reshape's tidy took the pouches out (back to 20)", size() == 20)
	check("bug: the ammo was moved to the pockets, not lost", count("pistol_ammo") == 30)
	var heavy: ItemData = ItemDB.get_item(&"rs_rig_heavy")
	check("Reshape's rigs registered", heavy != null)
	check("bug: Reshape's Heavy Carrier copied Plate Carriers' 60%% (now %.2f)" % heavy.damage_reduction, absf(heavy.damage_reduction - 0.78) < 0.001)
	print("-- B: Plate Carriers 0.2.5 hooks Reshape's Rigs node")
	pc._hook_rigs()
	check("Rigs node has the add-on", rigs.has_method(&"plate_carrier_rigs"))
	check("Rigs keeps its values (_registered, host)", bool(rigs.get("_registered")) and rigs.get("host") != null)
	check("rig armour from the best game vest: heavy 0.3 x 1.3 = %.2f" % heavy.damage_reduction, absf(heavy.damage_reduction - 0.39) < 0.001)
	check("heavy durability 100 x 1.6 = %.0f" % heavy.max_durability, absf(heavy.max_durability - 160.0) < 0.01)
	check("carrier rig 0.3, chest rig 0", absf(ItemDB.get_item(&"rs_rig_carrier").damage_reduction - 0.3) < 0.001 and ItemDB.get_item(&"rs_rig_chest").damage_reduction == 0.0)
	check("tree's node_added still reaches Rigs", get_tree().node_added.is_connected(Callable(rigs, &"_on_node_added")))
	scan()
	check("scan lays the 5 pouches out again", size() == 25)
	put(22, "pistol_ammo", 20)
	tick(8)
	check("pouches stay through 8 Reshape ticks", size() == 25)
	check("ammo in the pouch stays there", String(inv.slots[22].get("id", "")) == "pistol_ammo")
	scan()
	check("scan with the right count changes nothing", size() == 25 and pc.told.is_empty())
	print("-- C: carrier -> Reshape rig")
	player.wear("rs_rig_carrier"); settle()
	check("carrier off: pouches gone (20)", size() == 20)
	check("their ammo kept (50)", count("pistol_ammo") == 50)
	tick()
	check("Reshape put its 8 rig slots in (28)", size() == 28)
	print("    pc_rig = ", inv.pc_rig(), " ", typeof(inv.pc_rig()[0]))
	check("pc_rig sees them", inv.pc_rig() == [20, 8])
	check("no pouches of ours with a rig on", inv.pc_count() == 0 and not inv.pc_is_pouch(22))
	var free := -1
	for i in range(5, 20):
		if inv.slots[i].is_empty():
			free = i
			break
	put(free, "apple", 3)
	check("ammo untouched by the test's apple (50)", count("pistol_ammo") == 50)
	inv.swap_slots(free, 23)
	check("rig slots take anything (apple moved in)", String(inv.slots[23].get("id", "")) == "apple")
	scan(); tick(4)
	check("rig slots and the apple stay (scan + 4 ticks)", size() == 28 and String(inv.slots[23].get("id", "")) == "apple")
	inv.resize_to(20)
	check("the game's resize to the pockets keeps the rig's 8 slots (28)", size() == 28)
	tick()
	print("-- D: Reshape rig -> light carrier")
	var before := size()
	player.wear("pc_light"); settle()
	check("our layout waits while the rig's slots are in (%d)" % size(), size() == before)
	tick()
	check("Reshape took its slots out (20)", size() == 20)
	check("the apple is in the pockets", count("apple") == 3)
	scan()
	check("scan lays out the 2 pouches (22)", size() == 22)
	check("pouch slots are pouches", inv.pc_is_pouch(20) and inv.pc_is_pouch(21) and inv.pc_count() == 2)
	tick(4)
	check("pouches stay (22)", size() == 22)
	print("-- E: light -> heavy -> nothing")
	player.wear("pc_heavy"); settle(); tick(2)
	check("heavy: 25", size() == 25)
	player.wear(""); settle(); tick(2); scan()
	check("nothing worn: 20", size() == 20)
	check("still 50 rounds", count("pistol_ammo") == 50)
	check("no 'dropped' message", pc.told.is_empty())
	print("-- F: pouches still ammo-only")
	player.wear("pc_light"); settle()
	inv.swap_slots(10, 20)  # apple is somewhere; find it
	var ai := -1
	for i in 20:
		if String(inv.slots[i].get("id", "")) == "apple":
			ai = i
	inv.swap_slots(ai, 21)
	check("apple refused from a pouch", String(inv.slots[21].get("id", "")) != "apple")
	tick(3)
	check("still 22 after ticks", size() == 22)
	check("one 'laid out again' log line", pc.logs.filter(func(l: String) -> bool: return l.contains("laid out again")).size() == 1)
	print("-- G: 0.2.6 Reshape Outfitters backpack: pouches frozen, Outfitters never changed")
	var outfit := Node.new(); outfit.name = "reshape_outfitters"
	get_tree().root.get_node("HoodModLoader").add_child(outfit)
	var bp: Node = (load("res://test/outfitters.gd") as Script).new(); bp.name = "Backpacks"; outfit.add_child(bp)
	check("light carrier, 2 pouches (22)", size() == 22 and inv.pc_count() == 2)
	bp.wear(inv)
	check("backpack on after the pouches (28), starts at 22", size() == 28 and inv.pc_pack() == [22, 6] and inv.pc_frozen())
	inv.slots[24] = {"id": &"apple", "count": 2}
	player.wear("pc_heavy"); settle(); scan(); tick(2)
	check("heavy on with the backpack: nothing moves (28)", size() == 28 and int(bp.worn["local"]["base"]) == 22)
	check("backpack's apple still in its slot", String(inv.slots[24].get("id", "")) == "apple")
	check("told once that the pouches wait", pc.told.filter(func(t: String) -> bool: return t.contains("take the backpack off")).size() == 1)
	scan(); scan()
	check("not told again", pc.told.filter(func(t: String) -> bool: return t.contains("take the backpack off")).size() == 1)
	inv.resize_to(20)
	check("the game sizing to the pockets leaves the backpack (28)", size() == 28)
	check("Outfitters' data never changed or saved", bp.writes == 0 and bp.mirrors == 0 and int(bp.worn["local"]["base"]) == 22)
	inv.slots[24] = {}
	bp.take_off(inv)
	check("backpack off: back to 22", size() == 22 and not inv.pc_frozen())
	scan()
	check("then the heavy's 5 pouches are laid out (25)", size() == 25 and inv.pc_count() == 5)
	check("still 50 rounds", count("pistol_ammo") == 50)
	bp.wear(inv)
	check("backpack on again after 5 pouches (31)", size() == 31 and inv.pc_pack() == [25, 6])
	player.wear(""); settle(); scan()
	check("vest off with the backpack: pouches stay (31)", size() == 31 and bp.writes == 0)
	bp.take_off(inv); scan()
	check("backpack off: pouches go, rounds kept in the pockets (20, 50 rounds)", size() == 20 and count("pistol_ammo") == 50)
	print("-- H: 0.2.6 load-in note (Outfitters installed)")
	UIManager.toasts.clear()
	pc._outfit_notice()
	check("note shown once on load-in", UIManager.toasts.size() == 1 and String(UIManager.toasts[0]).contains("vest pouches can't change while a backpack is on"))
	pc._outfit_notice(); pc._outfit_notice()
	check("not repeated for the same player", UIManager.toasts.size() == 1)
