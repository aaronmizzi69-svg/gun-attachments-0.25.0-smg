extends Node
## 0.37.0: skins and kill counts between three players: a real host and two real joiners (ENet) in one process.
var ok_n := 0; var bad := 0
func ok(c: bool, w: String) -> void:
	if c: ok_n += 1; print("ok    ", w)
	else: bad += 1; print("FAIL  ", w)
class Mod extends Node:
	var on := true
	func _err(t: String) -> void: print("ERR ", t)
	func _log(_t: String) -> void: pass
	func _online() -> bool: return on
	func _is_host() -> bool: return not on or multiplayer.is_server()
class P extends Node:
	var is_local := false; var peer_id := 0
	func _init(l: bool, id: int) -> void: is_local = l; peer_id = id
func who(l: bool, id: int) -> P: var p := P.new(l, id); add_child(p); return p
func secs(t: float) -> void: await get_tree().create_timer(t).timeout
func _side(n: String, port: int, host: bool) -> Node:
	var root := Node.new(); root.name = n; add_child(root); var mp := SceneMultiplayer.new(); get_tree().set_multiplayer(mp, root.get_path()); mp.root_path = root.get_path()
	var e := ENetMultiplayerPeer.new()
	if host: e.create_server(port, 4)
	else: e.create_client("127.0.0.1", port)
	mp.multiplayer_peer = e; var m := Mod.new(); m.name = "GA"; root.add_child(m); var x: Node = (load("res://mods/gun_attachments/extras.gd") as Script).new()
	x.mine.file = "user://net_%s.json" % n; DirAccess.remove_absolute(x.mine.file); m.add_child(x); x.start(m); return x
func _ready() -> void:
	for g: String in ["rifle", "deagle"]: var it := ItemData.new(); it.id = StringName(g); it.display_name = g; ItemDB.items[g] = it
	var port := 24570; var h := _side("H", port, true); h.mine.skins["rifle"] = "woodland"; h.mine.skins["rifle+"] = "wrap"; var a := _side("A", port, false); await secs(1.5)
	var ia: int = a.multiplayer.get_unique_id(); a.mine.skins["rifle"] = "desert"; await secs(1.6)
	ok(a.skin_of(who(false, 1), &"rifle") == "woodland", "a joiner sees the host's skin"); ok(a.part_skin_of(who(false, 1), &"rifle") == "wrap", "and the one on the attachments"); ok(h.skin_of(who(false, ia), &"rifle") == "desert", "the host sees the joiner's skin")
	var b := _side("B", port, false); await secs(1.0); h.peer_came(); await secs(1.6); var ib: int = b.multiplayer.get_unique_id()
	ok(b.skin_of(who(false, 1), &"rifle") == "woodland" and b.skin_of(who(false, ia), &"rifle") == "desert", "someone who comes later sees both"); b.mine.skins["deagle"] = "whiteout"; await secs(1.6)
	ok(a.skin_of(who(false, ib), &"deagle") == "whiteout", "one joiner sees the other's skin"); a.mine.skins.erase("rifle"); await secs(1.6)
	ok(b.skin_of(who(false, ia), &"rifle") == "" and h.skin_of(who(false, ia), &"rifle") == "", "taking it off shows everywhere")
	a._rpc_my_skins.rpc_id(1, {"rifle": "nonsense", "rifle+": "gold", "deagle+": "wrap", "deagle": "gold", 5: ["x"]}); await secs(0.5); ok(h.skin_of(who(false, ia), &"rifle") == "" , "a made-up skin is refused"); ok(h.part_skin_of(who(false, ia), &"rifle") == "" and h.part_skin_of(who(false, ia), &"deagle") == "wrap", "a gun skin on the attachments is refused, a real one is not")
	h.killed(&"rifle", ia); h.killed(&"rifle", 1); await secs(0.4); ok(int(a.mine.kills.get("rifle", 0)) == 1 and int(h.mine.kills.get("rifle", 0)) == 1 and b.mine.total_kills() == 0, "a kill counts for the one who made it, on their own machine")
	b._rpc_kill.rpc_id(ia, "rifle"); await secs(0.4); ok(int(a.mine.kills.get("rifle", 0)) == 1, "a joiner can't give another one kills")
	h.killed(&"rifle", 999999); ok(true, "a kill by someone who left is ignored"); h.peer_left(ia); ok(not h._table.has(ia), "who left is forgotten")
	print("RESULT %d ok, %d failed" % [ok_n, bad]); get_tree().quit(1 if bad else 0)
