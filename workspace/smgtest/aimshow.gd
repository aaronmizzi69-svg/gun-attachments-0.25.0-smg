extends Node3D
## 0.33.0: every gun, with its own sights and with every optic it takes, aimed in twice, let go half way, and fired: where its
## sight is on the screen, frame by frame. GUN=one; OUT=dir saves pictures; OLD=1: the mod before 0.33.0 (numbers only).
const G := {"lmg": ["rifle", &"lmg"], "ar15": ["rifle", &"ar15"], "sniper_rifle": ["rifle", &"sniper_rifle"], "smg": ["rifle", &"ga_smg"], "rifle": ["rifle", &"rifle"], "deagle": ["pistol", &"deagle"], "machine_pistol": ["pistol", &"machine_pistol"], "homemade_pistol": ["pistol", &"homemade_pistol"], "pistol": ["pistol", &"pistol"], "sawn_off": ["shotgun", &"sawn_off"], "shotgun": ["shotgun", &"shotgun"], "battle_rifle": ["rifle", &"battle_rifle"], "duty_pistol": ["pistol", &"duty_pistol"], "pump_shotgun": ["shotgun", &"pump_shotgun"], "navy_revolver": ["pistol", &"navy_revolver"], "crossbow": ["rifle", &"crossbow"], "hunting_rifle": ["rifle", &"hunting_rifle"], "typewriter": ["rifle", &"typewriter"], "heavy_mg": ["rifle", &"heavy_mg"], "ak47": ["rifle", &"ak47"], "magnum": ["pistol", &"magnum"]}
const D := 1.0 / 60.0
var drop := 0.0; var ok_n := 0; var bad := 0; var vp: SubViewport; var ga: Node; var cam: Camera3D; var old := OS.get_environment("OLD") != ""; var out := OS.get_environment("OUT")
func ok(c: bool, w: String) -> void:
	if c: ok_n += 1; print("ok    ", w)
	else: bad += 1; print("FAIL  ", w)
func _start_clip(lib: AnimationLibrary, file: String) -> void:
	var sc := RifleViewmodel.glb(file); var ap := sc.find_child("AnimationPlayer", true, false) as AnimationPlayer; var an := ap.get_animation(ap.get_animation_list()[0]).duplicate(true) as Animation
	for k in an.get_track_count(): var parts := str(an.track_get_path(k)).split("/"); an.track_set_path(k, NodePath("%s/Skeleton3D:%s" % [parts[0], parts[-1]]))
	lib.add_animation("aim_start", an); sc.free()
func _ready() -> void:
	vp = SubViewport.new(); vp.size = Vector2i(1280, 800); vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if out != "" else SubViewport.UPDATE_DISABLED; add_child(vp)
	var p := (load("res://player_aim.gd") as Script).new() as Node3D; vp.add_child(p); p.add_to_group(&"player")
	cam = Camera3D.new(); cam.fov = 75; cam.near = 0.01; p.add_child(cam); cam.current = true; p.camera = cam
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, -30, 0); vp.add_child(sun)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.42, 0.45, 0.5); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.5; we.environment = e; vp.add_child(we)
	_range()
	_start_clip(PistolViewmodel.lib(), "game/pistol_aimStart.glb"); PistolViewmodel.clip_names[&"aim_start"] = "aim_start"
	_start_clip(ShotgunViewmodel.lib(), "game/Shotgun_AimStart.glb"); ShotgunViewmodel.clip_names[&"aim_start"] = "aim_start"
	for k: Array in [["rifle", RifleViewmodel], ["pistol", PistolViewmodel], ["shotgun", ShotgunViewmodel]]:
		var rv: Node3D = k[1].new(); cam.add_child(rv); rv.visible = false; p.set(k[0] + "_view", rv)
	var h := (load("res://hand.gd") as Script).new() as Node; p.add_child(h); p.hand = h
	var gs := load("res://mods/gun_attachments/ga_test.gd") as GDScript; if gs == null or not gs.can_instantiate(): print("FAIL  main.gd does not load"); get_tree().quit(1); return
	ga = gs.new(); add_child(ga)
	for id: String in ga.BUILTIN_PROFILES: ga._profiles[id] = (ga.BUILTIN_PROFILES[id] as Dictionary).duplicate(true)
	ga._load_mag_models(); ga._load_mag_anims()
	for a: String in ga.ATTACHMENTS: if ga.ATTACHMENTS[a].get("slot", "") == "optic" or a == "heavy_stock": ga._load_attachment_model(a)
	for g: String in G: if OS.get_environment("GUN") in ["", g]: await _gun(g, p, h)
	print("RESULT %d ok, %d failed" % [ok_n, bad]); get_tree().quit(1 if bad else 0)

## The game's own state machine for its own guns: the aim-in clip, then the aim loop, 80 ms cross-fades.
func _game_aim(v: Node3D) -> void:
	var sm := (v._tree.tree_root as AnimationNodeBlendTree).get_node(&"stance") as AnimationNodeStateMachine
	sm.add_node(&"aim_in", v._anim_node(&"aim_start")); sm.add_node(&"aim", v._anim_node(&"aim_idle"))
	for t: Array in [[&"hip", &"aim_in", 0], [&"aim_in", &"aim", 2], [&"aim", &"hip", 0], [&"aim_in", &"hip", 0]]:
		var tr := AnimationNodeStateMachineTransition.new(); tr.xfade_time = 0.08; tr.switch_mode = t[2]; tr.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_AUTO if t[2] == 2 else AnimationNodeStateMachineTransition.ADVANCE_MODE_ENABLED; sm.add_transition(t[0], t[1], tr)

func _gun(g: String, p: Node3D, h: Node) -> void:
	print("--- ", g); var gun: Node = null; var v: Node3D
	var id: StringName = G[g][1]; var item := ItemData.new(); item.id = id; item.gun = true; item.long_gun = G[g][0] != "pistol"; item.pellet_count = 8 if G[g][0] == "shotgun" else 1; ItemDB.items[String(id)] = item
	if g in ["rifle", "pistol", "shotgun"]:
		v = {"rifle": RifleViewmodel, "pistol": PistolViewmodel, "shotgun": ShotgunViewmodel}[g].new(); cam.add_child(v); _game_aim(v)
	else:
		gun = ((load("res://mods/gun_attachments/guns/%s/main.gd" % g)) as Script).new(); add_child(gun); gun.set_process(false)
		if g in ["ar15", "sniper_rifle"]:
			gun._mod_id = g; gun._template = gun._load_model({"id": g}, gun.MODEL_GLB); gun._view_script = gun._load_own(gun.VIEW_SCRIPT); gun._view = gun._create_view(p); gun._view_player = p
		else: gun._mod_init(null, {"id": g}); gun._ensure_view()
		v = gun._view
		if g in ["ar15", "sniper_rifle"]: gun._show_model(true) if gun.has_method("_show_model") else null
	v._model.rotation.y = PI         # as the game's scenes have it
	v._tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; v.set_process(false)
	ItemDB.items[String(id)] = item; ga._fp_views = {p.get_instance_id(): [v]}
	p.item = item; p.held_item_id = id; p.rel = false; v.visible = true
	if gun == null: v.set_equipped(true)
	h._aiming = false; h._aim_t = 0.0
	var sights: Array = [""]
	for a: String in ga.ATTACHMENTS: if ga.can_fit(id, "optic", a): sights.append(a)
	if OS.get_environment("OWN") != "": sights = [""]
	if OS.get_environment("ONLY") != "": sights = sights.filter(func(q: String) -> bool: return (q if q != "" else "own") in OS.get_environment("ONLY").split(","))
	for att: String in sights:
		if att == "" and gun == null: continue        # the game's guns with their own sights: the game lines those up
		if att != "": ga._apply(v, true, id, item, {"optic": att})
		var s := _points(g, gun, v, att)
		if s.is_empty(): ok(false, "%s %s: no sight" % [g, att]); continue
		var fr := func() -> float: return _frame(g, gun, v, h, att, id, s)
		for j in 90: fr.call()
		drop = float(gun._cfg.model.sight.get("ads_drop", 0.0)) if gun and att == "" and "_cfg" in gun and gun._cfg.has("model") else 0.0      # held lower on purpose
		n_pic = 0; var file := "%s~%s" % [g, att if att != "" else "own"]
		for fnm: StringName in [&"_apply_zoom", &"_late_frame"]:
			if gun and gun.has_method(fnm) and not RenderingServer.frame_pre_draw.is_connected(Callable(gun, fnm)): RenderingServer.frame_pre_draw.connect(Callable(gun, fnm))
		await _roll(fr, 10, file); h._aiming = true; await _roll(fr, 44, file)
		var zs: Array = ga.ATTACHMENTS[att].get("zooms", []) if att != "" else (gun.AIM_ZOOMS if "AIM_ZOOMS" in gun else [])
		if zs.size() > 1:
			print("zoom2 ", file, " ", n_pic)
			if att != "": ga._zoom_pick[att] = 1
			else: gun._zoom_index = 1
			await _roll(fr, 36, file); ga._zoom_pick.erase(att)
		ok(_at(s).length() < 0.3, "%s: %.2f degrees off, fov %.1f" % [file, _at(s).length(), cam.fov])
		h._aiming = false; await _roll(fr, 20, file)
		if gun and "_zoom_index" in gun: gun._zoom_index = 0
		h._aiming = false; for j in 60: fr.call()
		if att != "": ga._clear(v); await get_tree().process_frame
	v.visible = false; p.held_item_id = &"none"; if gun: gun.queue_free()
	await get_tree().process_frame

var n_pic := 0
func _roll(fr: Callable, n: int, file: String) -> void:
	for j in n:
		fr.call()
		if j % 2 == 0: continue                # 30 pictures a second
		await get_tree().process_frame; await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_jpg("%s/%s~%03d.jpg" % [out, file, n_pic], 0.93); n_pic += 1

func _box(p: Vector3, z: Vector3, c: Color, tex: Texture2D = null) -> void:
	var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = z; m.mesh = b; var t := StandardMaterial3D.new(); t.albedo_color = c; t.roughness = 1.0
	if tex: t.albedo_texture = tex; t.uv1_scale = Vector3(3, 2, 1)
	m.material_override = t; m.position = p; vp.add_child(m)

## A shooting range, so the zoom shows: targets 25 (middle), 15 and 50 m away.
func _range() -> void:
	var im := Image.create(256, 256, false, Image.FORMAT_RGB8)
	for y in 256: for x in 256:
		var d := Vector2(x - 127.5, y - 127.5).length() / 128.0; im.set_pixel(x, y, Color(0.92, 0.9, 0.84) if d > 0.9 or int(d * 5.55) % 2 == 1 else Color(0.12, 0.13, 0.16) if d > 0.19 else Color(0.95, 0.93, 0.88))
	im.generate_mipmaps(); var tx := ImageTexture.create_from_image(im)
	_box(Vector3(0, -1.7, -60), Vector3(80, 0.2, 140), Color(0.33, 0.36, 0.27)); _box(Vector3(0, -1.59, -30), Vector3(5, 0.02, 60), Color(0.45, 0.42, 0.36))
	_box(Vector3(0, 1.4, -62), Vector3(80, 6, 1), Color(0.47, 0.41, 0.33))
	for k: Array in [[0.0, -25.0], [-4.5, -15.0], [4.2, -15.0], [-5.0, -50.0], [5.0, -50.0]]:
		_box(Vector3(k[0], -1.1, k[1] - 0.06), Vector3(0.1, 1.2, 0.08), Color(0.35, 0.25, 0.16)); _box(Vector3(k[0], 0, k[1] - 0.03), Vector3(1.2, 1.2, 0.05), Color(0.5, 0.4, 0.28))
		var q := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(1.1, 1.1); q.mesh = qm; var t := StandardMaterial3D.new(); t.albedo_texture = tx; t.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; q.material_override = t; q.position = Vector3(k[0], 0, k[1]); vp.add_child(q)
	for k: Array in [[-3.2, -32.0], [3.0, -36.0], [-7.0, -28.0], [7.0, -24.0]]: _box(Vector3(k[0], -1.1, k[1]), Vector3(1, 1, 1), Color(0.42, 0.33, 0.2))

## The sight line: [node, rear point, front point].
func _points(g: String, gun: Node, v: Node3D, att: String) -> Array:
	if att != "":
		var info: Dictionary = v.get_meta(&"ga_optic", {}); if info.is_empty(): return []
		var eye := float(ga.ATTACHMENTS[att].get("eye", 0.03)); return [info.model, Vector3(0, eye, -0.03), Vector3(0, eye, 0.03)]
	if g in ["ar15", "sniper_rifle"]: return [gun._fp_model, gun.SIGHT_REAR, gun.SIGHT_FRONT]
	var sg: Dictionary = gun._cfg.model.sight; return [gun._fp_model, sg.rear, sg.front]

## Where the front sight is on the screen, degrees right and up of the middle.
func _at(s: Array) -> Vector2:
	var q: Vector3 = cam.global_transform.affine_inverse() * (s[0].global_transform * s[1]); q.y += drop; return Vector2(rad_to_deg(atan2(q.x, maxf(-q.z, 0.05))), rad_to_deg(atan2(q.y, maxf(-q.z, 0.05))))

## One frame, in the game's order: the hand, the view (pose from last frame's rest), then the mod.
func _frame(g: String, gun: Node, v: Node3D, h: Node, att: String, id: StringName, _s: Array) -> float:
	h.tick(D); cam.fov = 75.0
	if gun == null:
		var pb: AnimationNodeStateMachinePlayback = v._tree.get("parameters/stance/playback"); var cur := String(pb.get_current_node())
		if h._aiming and cur == "hip": pb.travel(&"aim_in")
		elif not h._aiming and cur != "hip": pb.travel(&"hip")
	var place := func() -> void:
		v._process(D); v._tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; v._tree.advance(D)
		for sk: Skeleton3D in v._model.find_children("*", "Skeleton3D", true, false): sk.force_update_all_bone_transforms()
		v.position = v._rest_position; v.rotation = v._rest_rotation
	var mod := func() -> void:
		if gun: gun._drive_view(D)
		if att != "":
			var w: float = h._aim_t
			if v.has_method(&"ads_weight") and v.ads_weight() >= 0.0: w = v.ads_weight()
			if old: ga._line_up(v, id, att, ga.ATTACHMENTS[att], w, h._aiming, D)
			elif true: ga.row = {"optic": att}; ga._tick_optic(cam.get_parent(), D); ga._late._process(D)      # the mod's own frame
			else: ga._line_up(v, id, att, ga.ATTACHMENTS[att], w, D)
	if OS.get_environment("ORDER") == "first": mod.call(); place.call()      # the mod before the game's view
	else: place.call(); mod.call()
	for b: BoneAttachment3D in v._model.find_children("*", "BoneAttachment3D", true, false): b.on_skeleton_update()      # the engine does this at the end of the frame
	return 0.0

func _aim_in(who: String, v: Node3D, h: Node, fr: Callable, s: Array, file: String) -> void:
	var a := _at(s); var start := a; var over := 0.0; var jump := 0.0; var line := ""; var late := 0.0; var up := -INF; var best := INF; var away := 0.0
	for j in 75:
		fr.call(); var b := _at(s); jump = maxf(jump, (b - a).length()); a = b
		over = maxf(over, b.y - maxf(start.y, 0.0)); best = minf(best, b.length()); away = maxf(away, b.length() - best)
		if j >= 34: late = maxf(late, b.length())
		if j % 5 == 0: line += " %.1f/%.1f" % [b.x, b.y]
		if out != "" and j < 46:
			for z in 2: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_png("%s/%s~%02d.png" % [out, file, j])
	ok(late < 0.35 and over < 0.35 and away < 0.6, "%s: %.2f degrees above the middle at most, %.2f off once up, moves back out by %.2f; most in one frame %.1f |%s" % [who, maxf(over, 0.0), late, away, jump, line])
