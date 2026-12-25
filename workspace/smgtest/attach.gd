extends Node3D
## 0.32.0: every attachment on every gun that takes it, in first person, fitted by the mod's real main.gd.
## GUN=one of them; OUT=dir saves two pictures of each.
const G := {"lmg": ["rifle", &"lmg", 3], "ar15": ["rifle", &"ar15", 3], "sniper_rifle": ["rifle", &"sniper_rifle", 2], "smg": ["rifle", &"ga_smg", 2], "rifle": ["rifle", &"rifle", 2], "deagle": ["pistol", &"deagle", 2], "machine_pistol": ["pistol", &"machine_pistol", 2], "homemade_pistol": ["pistol", &"homemade_pistol", 2], "pistol": ["pistol", &"pistol", 1], "sawn_off": ["shotgun", &"sawn_off", 2], "shotgun": ["shotgun", &"shotgun", 1], "battle_rifle": ["rifle", &"battle_rifle", 2], "duty_pistol": ["pistol", &"duty_pistol", 2], "pump_shotgun": ["shotgun", &"pump_shotgun", 2], "navy_revolver": ["pistol", &"navy_revolver", 1], "crossbow": ["rifle", &"crossbow", 1], "hunting_rifle": ["rifle", &"hunting_rifle", 1], "typewriter": ["rifle", &"typewriter", 1], "heavy_mg": ["rifle", &"heavy_mg", 1], "ak47": ["rifle", &"ak47", 3], "magnum": ["pistol", &"magnum", 1]}
const Own := preload("res://mods/gun_attachments/guns/own_clips.gd")
var ok_n := 0; var bad := 0; var vp: SubViewport; var hold: Node3D; var ga: Node; var cur := {}; var sv: SubViewport; var side: Camera3D; var size0 := 0.0
func ok(c: bool, w: String) -> void:
	if c: ok_n += 1; print("ok    ", w)
	else: bad += 1; print("FAIL  ", w)
func _ready() -> void:
	vp = SubViewport.new(); vp.size = Vector2i(960, 600); vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp)
	var p := (load("res://player.gd") as Script).new() as Node3D; vp.add_child(p); p.add_to_group(&"player")
	var cam := Camera3D.new(); cam.fov = 75; cam.near = 0.01; p.add_child(cam); cam.current = true
	if OS.get_environment("SIDE") != "": cam.position = Vector3(-0.55, -0.12, -0.2); cam.rotation.y = -PI / 2; cam.fov = 80
	hold = Node3D.new(); hold.rotation.y = PI; hold.position.y = -0.08; p.add_child(hold)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, -30, 0); vp.add_child(sun)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.42, 0.45, 0.5); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.8; we.environment = e; vp.add_child(we)
	for k: Array in [["rifle", RifleViewmodel], ["pistol", PistolViewmodel], ["shotgun", ShotgunViewmodel]]:
		var rv: Node3D = k[1].new(); hold.add_child(rv); rv.visible = false; p.set(k[0] + "_view", rv)
	ga = (load("res://mods/gun_attachments/ga_test.gd") as Script).new(); add_child(ga)
	for id: String in ga.BUILTIN_PROFILES: ga._profiles[id] = (ga.BUILTIN_PROFILES[id] as Dictionary).duplicate(true)
	print("models ", ga._load_mag_models()); ga._load_mag_anims()
	for a: String in ga.ATTACHMENTS: if ga.ATTACHMENTS[a].get("model", "") != "": ok(ga._load_attachment_model(a), "model " + a)
	for g: String in G: if OS.get_environment("GUN") in ["", g]: await _gun(g, p)
	print("RESULT %d ok, %d failed" % [ok_n, bad]); get_tree().quit(1 if bad else 0)

func _gun(g: String, p: Node3D) -> void:
	print("--- ", g); var gun: Node = null; var v: Node3D
	var id: StringName = G[g][1]; var item := ItemData.new(); item.id = id; item.gun = true; item.long_gun = G[g][0] != "pistol"; item.pellet_count = 8 if G[g][0] == "shotgun" else 1; ItemDB.items[String(id)] = item
	if g in ["rifle", "pistol", "shotgun"]:
		v = {"rifle": RifleViewmodel, "pistol": PistolViewmodel, "shotgun": ShotgunViewmodel}[g].new(); hold.add_child(v)
		if g == "rifle": Own.install(v, "res://mods/gun_attachments/guns/rifle/rifle_clips.json", "Rifle", null, func(_t: String) -> void: pass, func(t: String) -> void: ok(false, t))
	else:
		gun = ((load("res://mods/gun_attachments/guns/%s/main.gd" % g)) as Script).new(); add_child(gun); gun.set_process(false)
		if g in ["ar15", "sniper_rifle"]:
			gun._mod_id = g; gun._template = gun._load_model({"id": g}, gun.MODEL_GLB); gun._view_script = gun._load_own(gun.VIEW_SCRIPT); gun._view = gun._create_view(p); gun._view_player = p
		else: gun._mod_init(null, {"id": g}); gun._ensure_view()
		v = gun._view
	var pk := v.get_node_or_null("ClipPicker"); if pk: pk.set_process(false)
	v._tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; v.set_process(false)
	var arms: Skeleton3D; var gs: Skeleton3D = v.gun_skeleton()
	for s: Skeleton3D in v._model.find_children("*", "Skeleton3D", true, false): if s.get_bone_count() > 20: arms = s
	var hb := arms.find_bone("hand_L"); var mb := gs.find_bone("Main"); var gb := maxi(0, gs.find_bone("Magazine"))
	ItemDB.items[String(id)] = item      # the SMG puts its own in
	var fl: Dictionary = gun._mag_follow if g in ["ar15", "sniper_rifle"] else {}
	ga._fp_views = {p.get_instance_id(): [v]}
	var step := func() -> void:
		if gun: gun._drive_view(1.0 / 30.0)
		v._process(1.0 / 30.0); v._tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; v._tree.advance(1.0 / 30.0)
		if gun and "_bolt" in gun:
			for f in [gun._cover, gun._bolt, gun._shells]: Own.tick(f, v)
			gun._tick_mag(v)
		if not fl.is_empty(): Own.tick(fl, v)
	p.held_item_id = id; p.rel = false; v.visible = true
	if gun == null: v.set_equipped(true)
	for j in 45: step.call()
	if not (ga._profile_of(id).get("builtin_shown", []) as Array).is_empty(): ga._apply(v, true, id, item, {})      # (what the gun always has on)
	await _show(g, "none", "none", step); ga._clear(v)
	for slot: String in ["muzzle", "optic", "laser", "grip", "magazine", "stock"]:
		for att: String in ga.ATTACHMENTS:
			if (OS.get_environment("ONLY") != "" and not att in OS.get_environment("ONLY").split(",")) or not ga.can_fit(id, slot, att) or not OS.get_environment("SLOT") in ["", slot]: continue
			var who := "%s %s" % [g, att]; ga._apply(v, true, id, item, {slot: att})
			var nodes: Array = v.get_meta(&"ga_nodes", []); var seen := 0; var off := 0.0
			for n in nodes:
				for m in ([n] + n.find_children("*", "MeshInstance3D", true, false)):
					if m is MeshInstance3D and m.is_visible_in_tree(): seen += 1; off = maxf(off, (m.global_transform * m.get_aabb().get_center()).distance_to(v._muzzle().global_position))
			ok(v.has_meta(&"ga_fit") and seen > 0 and off < 1.4, "%s: fitted and showing (%d parts, %.2f m from the muzzle)" % [who, seen, off])
			await _show(g, slot, att, step); ga._clear(v); await get_tree().process_frame
	v.visible = false; p.held_item_id = &"none"; if gun: gun.queue_free()
	await get_tree().process_frame

## <name>_fp.png: what the player sees; <name>_side.png: the same moment from the gun's left, arms left out.
func _show(g: String, slot: String, att: String, step: Callable) -> void:
	step.call(); await get_tree().process_frame
	if OS.get_environment("OUT") == "": return
	var v: Node3D = ga._fp_views.values()[0][0]; var lo := Vector3.INF; var hi := -Vector3.INF
	var mz: Node3D = v._muzzle(); var f := -mz.global_basis.z.normalized(); var u := (Vector3.UP - f * f.dot(Vector3.UP)).normalized(); var r := f.cross(u); var fr := Basis(r, u, -f)
	for m: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
		var arm := false; var sk := m.get_node_or_null(m.skeleton) as Skeleton3D
		if sk and sk.get_bone_count() > 20: arm = true
		m.layers = 2 if arm else 1
		if arm or not m.is_visible_in_tree(): continue
		if sk == null:
			var b := m.get_aabb()
			for k in 8: var q: Vector3 = fr.inverse() * (m.global_transform * b.get_endpoint(k)); lo = lo.min(q); hi = hi.max(q)
	if g in ["pistol", "rifle", "shotgun"]:      # the game's own guns move with bones: about their size
		var q: Vector3 = fr.inverse() * mz.global_position; lo = lo.min(q + Vector3(-0.05, -0.27 if g == "rifle" else -0.2, -0.03)); hi = hi.max(q + Vector3(0.05, 0.09, {"rifle": 0.95, "shotgun": 1.2, "pistol": 0.4}[g]))
	if side == null:
		sv = SubViewport.new(); sv.size = Vector2i(960, 600); sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(sv); sv.world_3d = vp.world_3d if vp.world_3d else vp.find_world_3d()
		side = Camera3D.new(); side.projection = Camera3D.PROJECTION_ORTHOGONAL; side.cull_mask = 1; side.near = 0.01; sv.add_child(side); side.current = true
	if slot == "none": size0 = 0.0
	size0 = maxf(size0, maxf((hi.z - lo.z) / 1.6, hi.y - lo.y) * 1.12); side.size = size0
	var c := fr * ((lo + hi) / 2.0); side.global_transform = Transform3D(Basis(-f, u, -r).orthonormalized(), c - r * 1.5)
	for z in 2: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var name_ := "%s/%s~%s~%s" % [OS.get_environment("OUT"), g, slot, att]
	vp.get_texture().get_image().save_png(name_ + "_fp.png"); sv.get_texture().get_image().save_png(name_ + "_side.png")
	# 0.34.0: from the right and from above as well
	for w: Array in [["_right", Basis(f, u, r), r], ["_top", Basis(), u]]:
		if w[0] == "_top": side.global_transform = Transform3D(Basis(-f, (u).cross(-f), u).orthonormalized(), c + u * 1.5)
		else: side.global_transform = Transform3D((w[1] as Basis).orthonormalized(), c + (w[2] as Vector3) * 1.5)
		for z in 2: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		sv.get_texture().get_image().save_png(name_ + w[0] + ".png")
