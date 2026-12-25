extends Node3D
## 0.28.0: every version of every gun's reload and draw, and that a different one comes up each time.
## GUN=one of them; OUT=dir saves frames as <gun>_<version>_0000.png.
const Own := preload("res://mods/gun_attachments/guns/own_clips.gd")
const G := {"smg": ["rifle", 2, 2], "lmg": ["rifle", 3, 2], "ar15": ["rifle", 4, 2], "sniper_rifle": ["rifle", 2, 2], "rifle": ["rifle", 3, 2], "deagle": ["pistol", 3, 1], "machine_pistol": ["pistol", 3, 1], "homemade_pistol": ["pistol", 3, 1], "sawn_off": ["shotgun", 2, 1], "battle_rifle": ["rifle", 2, 1], "duty_pistol": ["pistol", 2, 1], "pump_shotgun": ["shotgun", 1, 1], "navy_revolver": ["pistol", 1, 1], "crossbow": ["rifle", 1, 1], "hunting_rifle": ["rifle", 1, 1], "typewriter": ["rifle", 1, 1], "heavy_mg": ["rifle", 1, 1], "ak47": ["rifle", 3, 2], "magnum": ["pistol", 1, 1]}
const PARTS := {"lmg": ["Cover"], "deagle": ["Slide", "Hammer"], "machine_pistol": ["Bolt"], "homemade_pistol": ["Striker"], "sawn_off": ["Barrels", "Cartridges"], "duty_pistol": ["Slide"], "pump_shotgun": ["Pump"]}
var ok_n := 0; var bad := 0; var vp: SubViewport; var hold: Node3D; var errs: Array[String] = []
func ok(c: bool, w: String) -> void:
	if c: ok_n += 1; print("ok    ", w)
	else: bad += 1; print("FAIL  ", w)
func _ready() -> void:
	vp = SubViewport.new(); vp.size = Vector2i(960, 600); vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp)
	var p := (load("res://player.gd") as Script).new() as Node3D; vp.add_child(p); p.add_to_group(&"player")
	var cam := Camera3D.new(); cam.fov = 75; cam.near = 0.01; p.add_child(cam); cam.current = true
	hold = Node3D.new(); hold.rotation.y = PI; hold.position.y = -0.08; cam.add_child(hold)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, -30, 0); vp.add_child(sun)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.32, 0.34, 0.37); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.7; we.environment = e; vp.add_child(we)
	for k: Array in [["rifle", RifleViewmodel], ["pistol", PistolViewmodel], ["shotgun", ShotgunViewmodel]]:
		var rv: Node3D = k[1].new(); hold.add_child(rv); rv.visible = false; p.set(k[0] + "_view", rv)
	for g: String in G: if OS.get_environment("GUN") in ["", g]: await _gun(g, p)
	print("RESULT %d ok, %d failed" % [ok_n, bad]); get_tree().quit(1 if bad else 0)

func _gun(g: String, p: Node3D) -> void:
	print("--- ", g); var gun: Node = null; var v: Node3D; var base: Node3D = p.get(G[g][0] + "_view"); var pumps := 0
	var stock: Animation = base._anim.get_animation(base._clips[&"reload"]); var stock_n := stock.get_track_count(); var stock_len := stock.length
	if g == "rifle":
		v = RifleViewmodel.new(); hold.add_child(v)
		Own.install(v, "res://mods/gun_attachments/guns/rifle/rifle_clips.json", "Rifle", null, func(t: String) -> void: print(t), func(t: String) -> void: ok(false, t))
	else:
		gun = ((load("res://mods/gun_attachments/guns/%s/main.gd" % g)) as Script).new(); add_child(gun); gun.set_process(false)
		if g in ["ar15", "sniper_rifle"]:
			gun._mod_id = g; gun._template = gun._load_model({"id": g}, gun.MODEL_GLB); gun._view_script = gun._load_own(gun.VIEW_SCRIPT); gun._view = gun._create_view(p); gun._view_player = p
		else: gun._mod_init(null, {"id": g}); gun._ensure_view()
		v = gun._view
	if v == null: ok(false, g + ": no view"); return
	var pk := v.get_node_or_null("ClipPicker"); if G[g][1] > 1: ok(pk != null and (pk.sets[&"reload"].only as Array).count("") == G[g][1], "%s: %d reloads" % [g, G[g][1]])
	if G[g][1] == 1: ok(pk == null, g + ": nothing to choose from"); await _single(g, v, gun, p); return
	if pk == null: return
	ok((pk.sets[&"draw"].all as Array).size() == G[g][2] if pk.sets.has(&"draw") else G[g][2] == 1, "%s: %d draw(s)" % [g, G[g][2]])
	if gun and g not in ["ar15", "sniper_rifle"]:
		var fit: Array = JSON.parse_string(FileAccess.get_file_as_string("res://mods/gun_attachments/guns/%s/%s_clips.json" % [g, g])).fit
		ok(gun._fp_model.position.distance_to(Vector3(fit[0], fit[1], fit[2])) < 0.003, "%s: sits where the clips were made for (%.1f mm off)" % [g, gun._fp_model.position.distance_to(Vector3(fit[0], fit[1], fit[2])) * 1000])
		for m in v._model.find_children("*", "MeshInstance3D", true, false):
			if m.visible and not gun._fp_model.is_ancestor_of(m) and not (String(m.name).to_lower().replace("forearm", "").contains("arm")): pumps += 1
		ok(pumps == 0, g + ": nothing of the game's gun left on it")
	v._tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; v.set_process(false); pk.set_process(false)
	var arms: Skeleton3D; var gs: Skeleton3D = v.gun_skeleton()
	for s: Skeleton3D in v._model.find_children("*", "Skeleton3D", true, false): if s.get_bone_count() > 20: arms = s
	var hb := arms.find_bone("hand_L"); var hr := arms.find_bone("hand_R"); var mb := gs.find_bone("Main")
	var in_gun := func(b: int) -> Vector3: return ((gs.global_transform * gs.get_bone_global_pose(mb)).affine_inverse() * (arms.global_transform * arms.get_bone_global_pose(b))).origin
	var id: StringName = &"rifle" if gun == null else (gun._gun_id if "_gun_id" in gun else gun.GUN_ID if "GUN_ID" in gun else StringName(g))
	var fl: Dictionary = gun._mag_follow if g in ["ar15", "sniper_rifle"] else {}
	# something fitted on the gun, as main.gd does it: ahead on the barrels, and behind (the shell holder)
	var ahead: Node3D = null; var behind: Node3D = null; var a0 := Transform3D(); var b0 := Transform3D()
	if g == "sawn_off":
		ahead = Node3D.new(); behind = Node3D.new()
		for n: Node3D in [ahead, behind]: gun._fp_model.get_parent().add_child(n); n.set_meta(&"ga_part", true)
		ahead.position = gun._fp_model.transform * Vector3(0, 0.03, 0.1); behind.position = gun._fp_model.transform * Vector3(-0.03, 0, 0.42); a0 = ahead.transform; b0 = behind.transform; v.set_meta(&"ga_nodes", [ahead, behind])
	var step := func() -> void:
		if gun: gun._drive_view(1.0 / 30.0)
		v._process(1.0 / 30.0); v._tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; v._tree.advance(1.0 / 30.0)
		if gun and "_bolt" in gun:
			for f in [gun._cover, gun._bolt, gun._shells]: Own.tick(f, v)
			gun._tick_mag(v)
		if not fl.is_empty(): Own.tick(fl, v)
	var parts := {}
	for n: String in PARTS.get(g, []):
		var nd := gun._fp_model.find_child(n, true, false) as Node3D; ok(nd != null, "%s: %s is its own part" % [g, n])
		if nd: parts[n] = [nd, nd.transform]
	for i in G[g][1]:
		pk._put(pk.sets[&"reload"], i); if pk.sets.has(&"draw"): pk._put(pk.sets[&"draw"], mini(i, (pk.sets[&"draw"].all as Array).size() - 1))
		await get_tree().process_frame      # the tree sees a changed animation on the next frame, as in the game
		p.held_item_id = &"none"; p.rel = false
		if gun: step.call(); v.set_equipped(false); v._busy = false
		p.held_item_id = id
		if gun == null: v.set_equipped(true)
		var k := 0; var who := "%s reload %d" % [g, i + 1]
		for j in 40: step.call(); await _shot(g, i, k); k += 1
		var l0: Vector3 = in_gun.call(hb); var r0: Vector3 = in_gun.call(hr); var far := 0.0; var rmax := 0.0; var jump := 0.0; var last := Vector3.INF; var most := {}; var stray := 0; var ride := 0.0; var stay := 0.0
		p.rel = true; if gun == null: v.play_reload()
		for j in ceili(v.clip_length(&"reload") * 30.0) + 6:
			if j == ceili(v.clip_length(&"reload") * 30.0) + 1: p.rel = false
			step.call(); await _shot(g, i, k); k += 1
			var l: Vector3 = in_gun.call(hb); far = maxf(far, l.distance_to(l0)); rmax = maxf(rmax, (in_gun.call(hr) as Vector3).distance_to(r0))
			if last != Vector3.INF: jump = maxf(jump, l.distance_to(last))
			last = l
			for n: String in parts:
				var t: Transform3D = parts[n][1].affine_inverse() * parts[n][0].transform; most[n] = maxf(most.get(n, 0.0), (t.origin.length() + t.basis.get_rotation_quaternion().get_angle()))
			if ahead: ride = maxf(ride, ahead.transform.origin.distance_to(a0.origin)); stay = maxf(stay, behind.transform.origin.distance_to(b0.origin))
			for c: Variant in fl.get("copies", []): if i > 0 and (c as Node3D).visible: stray += 1
		p.rel = false; for j in 10: step.call()
		ok(far > 0.1, "%s: the left hand leaves the gun (%.2f m)" % [who, far]); ok(jump < 0.22, "%s: no jumps (%.1f cm a frame at most)" % [who, jump * 100])
		ok(rmax < 0.012, "%s: right hand stays on the grip (%.1f mm)" % [who, rmax * 1000]); ok((in_gun.call(hb) as Vector3).distance_to(l0) < 0.012, who + ": left hand back")
		for n: String in parts: if pk.sets[&"reload"].when[i] != "partly": ok(most[n] > 0.015 and parts[n][0].transform.is_equal_approx(parts[n][1]), "%s: %s moves (%.2f) and goes home" % [who, n, most[n]])
		if ahead: ok(ride > 0.02 and stay < 0.0001 and ahead.transform.is_equal_approx(a0), "%s: what is on the barrels goes along (%.2f m) and back, the shell holder stays" % [who, ride])
		if fl.has("copies"): ok(stray == 0, who + ": no second magazine showing" if i > 0 else who + ": -")
	if G[g][0] == "pistol":      # a shot moves the slide too
		var n: String = PARTS[g][0]; var top := 0.0; p.rounds -= 1
		for j in 20: step.call(); top = maxf(top, parts[n][0].position.distance_to(parts[n][1].origin))
		ok(top > 0.01 and parts[n][0].transform.is_equal_approx(parts[n][1]), "%s: a shot moves the %s (%.1f cm) and it goes home" % [g, n, top * 100])
	# played over and over: another one each time, and only once the last is over
	var seen: Array[int] = []; var early := 0; var dead := 0
	for i in 12:
		await get_tree().process_frame; var moved := {}
		var now: int = pk.sets[&"reload"].now; seen.append(now); p.rel = true; if gun == null: v.play_reload()
		step.call(); pk._process(1.0 / 30.0); var n := 0
		while v._busy and n < 400:
			step.call()
			for q: String in parts: if not parts[q][0].transform.is_equal_approx(parts[q][1]): moved[q] = true
			pk._process(1.0 / 30.0); n += 1; if v._busy and pk.sets[&"reload"].now != now: early += 1
		p.rel = false; for q: String in parts: if not moved.has(q) and (pk.sets[&"reload"].when[now] != "partly" or q in ["Magazine"]): dead += 1
		for j in 25: step.call(); pk._process(1.0 / 30.0)
	var same := 0; var kinds := {}
	for i in seen.size(): kinds[seen[i]] = true; if i > 0 and seen[i] == seen[i - 1]: same += 1
	if g not in ["lmg", "sawn_off", "sniper_rifle"]:      # 0.37.0: which one, for an empty gun and for one with rounds left; chosen anew when that changes, and at the last moment too
		var mod := Mod.new(); mod.me = p; add_child(mod); Engine.set_meta(&"gun_attachments_mod", mod); var set_: Dictionary = pk.sets[&"reload"]; var wrong := []; var were: int = p.rounds
		for i in 40:
			p.rounds = 0 if i % 2 == 0 else 12; set_.used = false; if i % 3 == 0: v._busy = true; v._oneshot = &"reload"
			pk._process(0.02); v._busy = false; v._oneshot = &""; var w: String = set_.when[set_.now]
			if w != ("empty" if p.rounds == 0 else "partly"): wrong.append([i, w])
		ok(wrong.is_empty(), "%s: empty and part-full reloads each at their own time %s" % [g, wrong]); p.rounds = were; Engine.remove_meta(&"gun_attachments_mod"); mod.queue_free()
	ok(same == 0 and kinds.size() == G[g][1] and early == 0 and dead == 0, "%s: 12 reloads, never the same twice running, never changed halfway %s" % [g, seen])
	ok(stock.get_track_count() == stock_n and stock.length == stock_len and base._anim.get_animation(base._clips[&"reload"]) == stock, g + ": the game's own reload is left as it was")
	v.visible = false; p.held_item_id = &"none"; if gun: gun.queue_free()
	await get_tree().process_frame

func _shot(g: String, i: int, k: int) -> void:
	if OS.get_environment("OUT") == "": return
	await get_tree().process_frame; await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png("%s/%s_%d_%04d.png" % [OS.get_environment("OUT"), g, i + 1, k])
class Mod extends Node:
	var me: Node
	func local_player() -> Node: return me

# a gun with one reload: its parts move in it, and come home
func _single(g: String, v: Node3D, gun: Node, p: Node3D) -> void:
	v._tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; v.set_process(false); v.visible = true; p.held_item_id = StringName(g); p.rel = false
	var step := func() -> void:
		gun._drive_view(1.0 / 30.0); v._process(1.0 / 30.0); v._tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; v._tree.advance(1.0 / 30.0)
		for f in [gun._cover, gun._bolt, gun._shells]: Own.tick(f, v)
	for j in 40: step.call()
	if g in ["navy_revolver", "crossbow", "hunting_rifle", "typewriter", "heavy_mg", "ak47", "magnum"]: await _new_gun(g, v, gun, p, step); return
	for what: String in ["reload", "fire"]:
		var nd := gun._fp_model.find_child(PARTS[g][0], true, false) as Node3D; var home := nd.transform; var most := 0.0
		if what == "reload": p.rel = true
		else: v.play_fire()
		for j in 70: step.call(); most = maxf(most, nd.transform.origin.distance_to(home.origin)); if j == 45: p.rel = false
		ok(most > 0.015 and nd.transform.origin.distance_to(home.origin) < 0.002, "%s: %s moves in the %s (%.3f) and goes home" % [g, PARTS[g][0], what, most])


## 0.38.0: what works.gd moves, through a shot and a reload, and a gun put away half way
func _new_gun(g: String, v: Node3D, gun: Node, p: Node3D, step: Callable) -> void:
	var find := func(n: String) -> Node3D: return gun._fp_model.find_child(n, true, false) as Node3D
	var watch: Dictionary = {"navy_revolver": {"shot": ["Magazine_cylinder", "Hammer"], "reload": ["Magazine_cylinder", "Hammer"]}, "crossbow": {"shot": [], "reload": ["Lever", "Magazine_bolt"]}, "hunting_rifle": {"shot": ["Bolt"], "reload": ["Magazine"]}, "typewriter": {"shot": [], "reload": ["Bolt", "Magazine"]}, "heavy_mg": {"shot": [], "reload": ["Cover", "Magazine"]}, "ak47": {"shot": [], "reload": ["Magazine"]}, "magnum": {"shot": ["Cylinder", "Magazine_rounds"], "reload": ["Cylinder", "Magazine_rounds"]}}[g]
	var home := {}; for w: String in ["Magazine_cylinder", "Hammer", "Lever", "Magazine_bolt", "Bolt", "Magazine", "Cover", "Cylinder", "Magazine_rounds"]: if find.call(w) != null: home[w] = _in(gun, find.call(w))
	var full: int = gun._cfg.magazine; p.rounds = full; step.call()
	var bows := func() -> Array: return range(5).filter(func(i: int) -> bool: return find.call("Bow_%d" % i) != null and (find.call("Bow_%d" % i) as Node3D).visible)
	if g == "crossbow": ok(bows.call() == [4] and find.call("Magazine_bolt").visible, "%s: loaded: drawn, a bolt on it %s" % [g, bows.call()])
	for what: String in ["shot", "reload"]:
		var most := {}; var seen: Array = []; var shown := 0; var gone := 0; var secs := 1.6 if what == "shot" else v.clip_length(&"reload") as float
		await get_tree().process_frame
		if what == "shot": p.rounds = full - 1
		else: p.rel = true
		for j in ceili(secs * 30.0) + 16:
			if j < 3: await get_tree().process_frame
			step.call()
			for w: String in home: most[w] = maxf(most.get(w, 0.0), _off(_in(gun, find.call(w)), home[w]))
			if g == "crossbow":
				var b: Array = bows.call()
				if b.size() != 1: seen.append("bad")
				elif seen.is_empty() or seen[-1] != b[0]: seen.append(b[0])
				if find.call("Magazine_bolt").visible: shown += 1
				else: gone += 1
			if what == "reload" and j == floori(secs * 30.0) - 2: p.rel = false; p.rounds = full
		for w: String in watch[what]: ok(most[w] > 0.015, "%s: %s moves in the %s (%.3f)" % [g, w, what, most[w]])
		var off := home.keys().filter(func(w: String) -> bool: return _off(_in(gun, find.call(w)), home[w]) > 0.002)
		ok(off.is_empty(), "%s: everything home after the %s %s" % [g, what, off])
		if g == "crossbow": ok(not seen.has("bad") and (seen[-1] == 0 if what == "shot" else (seen[-1] == 4 and seen.size() >= 4)), "%s: the string in the %s %s, the bolt there %d frames, gone %d" % [g, what, seen, shown, gone])
	# put away in the middle of it
	p.rounds = full - 1; for j in 5: step.call()
	p.rel = true; for j in 12: step.call()
	if "puts_away" in v: v.puts_away = 2
	p.held_item_id = &""; p.rel = false; for j in 30: step.call(); if j < 3: await get_tree().process_frame
	var left := home.keys().filter(func(w: String) -> bool: return _off(_in(gun, find.call(w)), home[w]) > 0.002); ok(left.is_empty(), "%s: put away in a reload: everything home %s" % [g, left])
func _off(a: Transform3D, b: Transform3D) -> float: return a.origin.distance_to(b.origin) + a.basis.get_rotation_quaternion().angle_to(b.basis.get_rotation_quaternion()) * 0.1
func _in(gun: Node, n: Node3D) -> Transform3D: return (gun._fp_model as Node3D).global_transform.affine_inverse() * n.global_transform
