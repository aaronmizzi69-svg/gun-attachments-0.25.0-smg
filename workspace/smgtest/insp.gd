extends "res://mags.gd"
## 0.37.0: the look at each gun (guns/inspect.gd) in the mod: every gun, bare and with one of each thing on; ended by a shot, a reload, aiming,
## a menu and putting it away. GUN=one, OUT=dir for frames <gun>_<bare|full>_<n>.png (30 a second).
const DT := 1.0 / 30.0
class Hand extends Node:
	var _aiming := false
class FakeGA extends Node:
	var me: Node; var ga: Node; var item: ItemData
	func local_player() -> Node: return me
	func _drawn_gun(_p: Node) -> ItemData: return item if me.held_item_id == item.id else null
	func views_of(p: Node) -> Array: return ga._fp_views.get(p.get_instance_id(), [])
func snap(v: Node3D) -> Dictionary:
	var d := {}; for n: Node in v.find_children("*", "Node3D", true, false):
		if not (n is Skeleton3D or n is BoneAttachment3D): d[n] = (n as Node3D).transform
	return d
func off(v: Node3D, home: Dictionary) -> Array:
	var o := []; for n: Variant in home: if is_instance_valid(n) and (n as Node3D).visible and not (n as Node3D).transform.is_equal_approx(home[n]): o.append(String(n.name))
	return o
func _gun(g0: String, p: Node3D) -> void:
	if g0 != (OS.get_environment("GUN") if OS.get_environment("GUN") in G else "rifle"): return
	for a: String in ga.ATTACHMENTS: ga._load_attachment_model(a)
	var W: Dictionary = (load("res://switch.gd") as Script).get_script_constant_map().W; W = W.duplicate(); W.merge(EXTRA)
	for g: String in W: if OS.get_environment("SW") in ["", g]: await _look(g, p, W)
const EXTRA := {}
func _look(g: String, p: Node3D, W: Dictionary) -> void:
	var gun: Node = null; var v: Node3D; var base: String = W[g][0]; var id: StringName = W[g][1]; print("--- ", g)
	var item := ItemData.new(); item.id = id; item.gun = true; item.long_gun = base != "pistol"; item.pellet_count = 8 if base == "shotgun" else 1; ItemDB.items[String(id)] = item
	if g in ["rifle", "pistol", "shotgun"]: v = {"rifle": RifleViewmodel, "pistol": PistolViewmodel, "shotgun": ShotgunViewmodel}[g].new(); hold.add_child(v)
	else:
		gun = ((load("res://mods/gun_attachments/guns/%s/main.gd" % g)) as Script).new(); add_child(gun); gun.set_process(false)
		if g in ["ar15", "sniper_rifle"]: gun._mod_id = g; gun._template = gun._load_model({"id": g}, gun.MODEL_GLB); gun._view_script = gun._load_own(gun.VIEW_SCRIPT); gun._view = gun._create_view(p); gun._view_player = p
		else: gun._mod_init(null, {"id": g}); gun._ensure_view()
		v = gun._view
	id = v._weapon_id() if gun else id; var pk := v.get_node_or_null("ClipPicker"); if pk: pk.set_process(false)
	v._tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; v.set_process(false); ga._fp_views = {p.get_instance_id(): [v]}; p.hand = Hand.new(); p.held_item_id = id; p.rel = false; v.visible = true; v.set_equipped(true)
	var fake := FakeGA.new(); fake.me = p; fake.ga = ga; fake.item = item; add_child(fake); var ins: Node = (load("res://mods/gun_attachments/guns/inspect.gd") as Script).new(); ins.mod = fake; add_child(ins); ins.set_process(false)
	var step := func() -> void:
		if gun: gun._drive_view(DT)
		v._process(DT); v._tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; if v._tree.active: v._tree.advance(DT)
		if gun: if "_bolt" in gun: for f in [gun._cover, gun._bolt, gun._shells]: Own.tick(f, v)
		ins._process(DT)
	for full in [false, true]:
		var row := {}
		if full: for a: String in ga.ATTACHMENTS: var d: Dictionary = ga.ATTACHMENTS[a]; if not row.has(d.slot) and d.slot != "magazine" and ((d.fits as Array).has(base) or (d.fits as Array).has(g)): row[d.slot] = a
		ga.row = row; for i in 50: step.call()
		ga._apply(v, true, id, item, row); await get_tree().process_frame; await get_tree().process_frame; step.call(); var who := "%s %s" % [g, "with everything on" if full else "bare"]; var home := snap(v)
		ok(ins.has(id) and ins.start(p, id), who + ": it starts"); var len: float = ins._layer.length; var n := 0; var moved := {}; var most := 0.0; var gs: Skeleton3D = v.gun_skeleton(); var mbone: int = gs.find_bone("Main"); var rest := Vector3.INF; var parts: int = ins._parts.size()
		while ins.playing() and n < 200:
			step.call(); n += 1; await get_tree().process_frame
			for q: String in off(v, home): moved[q] = true
			var ba: BoneAttachment3D = v._mz.get_parent(); if rest == Vector3.INF: rest = ba.global_position
			most = maxf(most, ba.global_position.distance_to(rest))
			if OS.get_environment("OUT") != "" and full == (OS.get_environment("FIT") != ""): await RenderingServer.frame_post_draw; vp.get_texture().get_image().save_png("%s/%s_%03d.png" % [OS.get_environment("OUT"), g, n])
		ok(absf(n * DT - len) < 0.1, "%s: %.1f s long (%d moving parts)" % [who, n * DT, parts]); ok(most > 0.01 or most > 0.0 and base == "pistol", "%s: the gun moves %.1f cm" % [who, most * 100]); ok(off(v, home).is_empty(), "%s: all back in place %s" % [who, off(v, home)])
		if (ins._file(id).get("moves", {}) as Dictionary).size() > 0: ok(parts > 0, who + ": its moving part moves")
		for why: String in ["shot", "reload", "aim", "away"]:
			for j in 60: step.call()
			ins.start(p, id); for j in int(len * 0.55 / DT): step.call()
			match why:
				"shot": p.rounds -= 1
				"reload": p.rel = true
				"aim": p.hand._aiming = true
				"away": p.held_item_id = &"none"
			var k := 0; while ins.playing() and k < 60: step.call(); k += 1
			p.rel = false; p.hand._aiming = false; p.held_item_id = id; for j in 190: step.call()
			ok(k <= 5 and off(v, home).is_empty(), "%s: ended by %s in %.2f s, all in place %s" % [who, why, k * DT, off(v, home)])
	ga._clear(v); v.visible = false; p.held_item_id = &"none"; if gun: gun.queue_free()
	fake.queue_free(); ins.queue_free(); await get_tree().process_frame
