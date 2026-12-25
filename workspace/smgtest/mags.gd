extends Node3D
## 0.29.0: every custom magazine on every gun that takes one, in every version of its reload, with the mod's real
## main.gd fitting it. GUN=one of them; OUT=dir saves six frames of each as <gun>_<version>_<magazine>_<n>.png.
const G := {"rifle": ["rifle", &"rifle", 3], "smg": ["rifle", &"ga_smg", 2], "ar15": ["rifle", &"ar15", 4], "deagle": ["pistol", &"deagle", 3], "machine_pistol": ["pistol", &"machine_pistol", 3], "homemade_pistol": ["pistol", &"homemade_pistol", 3], "pistol": ["pistol", &"pistol", 1], "battle_rifle": ["rifle", &"battle_rifle", 2], "duty_pistol": ["pistol", &"duty_pistol", 2]}
const Own := preload("res://mods/gun_attachments/guns/own_clips.gd")
var ok_n := 0; var bad := 0; var vp: SubViewport; var hold: Node3D; var ga: Node; var cur := {}
func ok(c: bool, w: String) -> void:
	if c: ok_n += 1; print("ok    ", w)
	else: bad += 1; print("FAIL  ", w)
func _ready() -> void:
	vp = SubViewport.new(); vp.size = Vector2i(480, 300) * (1 if OS.get_environment("FULL") == "" else 2); vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp)
	var p := (load("res://player.gd") as Script).new() as Node3D; vp.add_child(p); p.add_to_group(&"player")
	var cam := Camera3D.new(); cam.fov = 75; cam.near = 0.01; p.add_child(cam); cam.current = true
	if OS.get_environment("SIDE") != "": cam.position = Vector3(-0.62, -0.1, -0.35); cam.rotation.y = -PI / 2; cam.fov = 80
	hold = Node3D.new(); hold.rotation.y = PI; hold.position.y = -0.08; p.add_child(hold)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, -30, 0); vp.add_child(sun)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.45, 0.48, 0.52); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.8; we.environment = e; vp.add_child(we)
	for k: Array in [["rifle", RifleViewmodel], ["pistol", PistolViewmodel], ["shotgun", ShotgunViewmodel]]:
		var rv: Node3D = k[1].new(); hold.add_child(rv); rv.visible = false; p.set(k[0] + "_view", rv)
	ga = (load("res://mods/gun_attachments/ga_test.gd") as Script).new(); add_child(ga)
	for id: String in ga.BUILTIN_PROFILES: ga._profiles[id] = (ga.BUILTIN_PROFILES[id] as Dictionary).duplicate(true)
	print("models ", ga._load_mag_models()); ga._load_mag_anims()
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
		if g == "ar15":
			gun._mod_id = g; gun._template = gun._load_model({"id": g}, gun.MODEL_GLB); gun._view_script = gun._load_own(gun.VIEW_SCRIPT); gun._view = gun._create_view(p); gun._view_player = p
		else: gun._mod_init(null, {"id": g}); gun._ensure_view()
		v = gun._view
	var pk := v.get_node_or_null("ClipPicker"); if pk: pk.set_process(false)
	v._tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; v.set_process(false)
	var arms: Skeleton3D; var gs: Skeleton3D = v.gun_skeleton()
	for s: Skeleton3D in v._model.find_children("*", "Skeleton3D", true, false): if s.get_bone_count() > 20: arms = s
	var hb := arms.find_bone("hand_L"); var mb := gs.find_bone("Main"); var gb := maxi(0, gs.find_bone("Magazine"))
	var fl: Dictionary = gun._mag_follow if g == "ar15" else {}
	ga._fp_views = {p.get_instance_id(): [v]}
	var step := func() -> void:
		if gun: gun._drive_view(1.0 / 30.0)
		v._process(1.0 / 30.0); v._tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; v._tree.advance(1.0 / 30.0)
		if gun and "_bolt" in gun:
			for f in [gun._cover, gun._bolt, gun._shells]: Own.tick(f, v)
			gun._tick_mag(v)
		if not fl.is_empty(): Own.tick(fl, v)
	for att: String in ga.ATTACHMENTS:
		var def: Dictionary = ga.ATTACHMENTS[att]
		if def.slot != "magazine" or not (def.fits as Array).has(G[g][0]) or not ga._mag_models.has("%s|%s" % [att, G[g][0]]): continue
		if OS.get_environment("MAG") not in ["", att]: continue
		for turn in (2 if att == "jungle_mag" else 1):
			for i in G[g][2]:
				var who := "%s %d %s%s" % [g, i + 1, att, " flip" if turn else ""]
				ga.row = {"magazine": att}
				if pk: pk._put(pk.sets[&"reload"], i)
				p.held_item_id = id; p.rel = false; v.visible = true
				if gun == null: v.set_equipped(true)
				for j in 40: step.call()
				await get_tree().process_frame
				ga._apply(v, true, id, item, ga.row)
				var info: Dictionary = v.get_meta(&"ga_mag", {}); ok(not info.is_empty(), who + ": fitted")
				if info.is_empty(): continue
				if OS.get_environment("WHERE") != "": print("WHERE %s %s %s holder %s scale %s" % [g, att, i, in_gun((info.model as Node3D).get_parent()), (info.base as Transform3D).basis.get_scale().x])
				var model: Node3D = info.model; var home: Transform3D = in_gun(model); var rest: Transform3D = gs.get_bone_global_pose(mb).affine_inverse() * gs.get_bone_global_pose(gb)
				var len: float = v.clip_length(&"reload"); var n := ceili(len * 30.0)
				p.rel = true; if gun == null: v.play_reload()
				ga._playing.clear(); ga._play_mag(p, id, "flip_anim" if turn else "anim", len)
				var piv := Vector3.ZERO      # a magazine turned over on the way turns about this point
				for k: Variant in ga._playing: piv = (ga._playing[k].get('follow', {}) as Dictionary).get('flip', piv)
				var far := 0.0; var slip := 0.0; var tilt := 0.0; var ghosts := 0; var seen := 0
				for j in n + 4:
					if j == n: p.rel = false
					step.call()
					for k: Variant in ga._playing: ga._playing[k].start = Time.get_ticks_msec() / 1000.0 - (j + 1) / 30.0
					ga._tick_anims()
					if OS.get_environment("FULL") == "%s_%d_%s" % [g, i + 1, att] and not turn:      # every frame of one of them, for a video
						for z in 2: await get_tree().process_frame
						await RenderingServer.frame_post_draw
						vp.get_texture().get_image().save_png("%s/m_%s_%04d.png" % [OS.get_environment("OUT"), g, j])
					elif OS.get_environment("FULL") == "" and OS.get_environment("OUT") != "" and j in [4, n * 2 / 10, n * 35 / 100, n / 2, n * 65 / 100, n * 8 / 10]:
						for z in 2: await get_tree().process_frame
						await RenderingServer.frame_post_draw
						vp.get_texture().get_image().save_png("%s/%s_%d_%s%s_%d.png" % [OS.get_environment("OUT"), g, i + 1, att, "F" if turn else "", [4, n * 2 / 10, n * 35 / 100, n / 2, n * 65 / 100, n * 8 / 10].find(j)])
					if j >= n: continue
					var at: Transform3D = in_gun(model); var d := at.origin.distance_to(home.origin); far = maxf(far, d)
					# where the gun's own magazine would be now: the magazine bone carries it in every one of these reloads
					var want: Transform3D = gs.get_bone_global_pose(mb).affine_inverse() * gs.get_bone_global_pose(gb) * rest.affine_inverse() * home
					slip = maxf(slip, (at * piv).distance_to(want * piv)); if not turn: tilt = maxf(tilt, at.basis.get_rotation_quaternion().angle_to(want.basis.get_rotation_quaternion()))
					for m in v._model.find_children("*", "MeshInstance3D", true, false):
						var nm := String(m.name).to_lower()
						if m.is_visible_in_tree() and m != model and not model.is_ancestor_of(m) and nm.contains("mag") and not nm.contains("eject") and not nm.contains("button") and not _spare(m):
							ghosts += 1
				ok(far > 0.1, "%s: it leaves the gun (%.2f)" % [who, far]); ok(slip < 0.01 and tilt < 0.05, "%s: goes where the reload takes the magazine (%.1f cm, %.0f deg off)" % [who, slip * 100, rad_to_deg(tilt)])
				ok(ghosts == 0, "%s: the gun's own magazine is out of sight (%d frames)" % [who, ghosts])
				ok(in_gun(model).origin.distance_to(home.origin) < 0.001, who + ": back in the gun")
				if pk and g == "ar15" and i == 0 and not turn:
					var got := {}; pk._put(pk.sets[&"reload"], 0); v._busy = false; pk._process(0.1); got[pk.sets[&"reload"].now] = 1
					for z in 40: pk._next(pk.sets[&"reload"]); got[pk.sets[&"reload"].now] = 1
					ok(got.has(0) != (att in ["drum_mag", "twin_drum"]) and got.has(1) and got.has(2), "%s: two in one hand only if they aren't drums %s" % [who, got.keys()])
				ga._clear(v); await get_tree().process_frame
	v.visible = false; p.held_item_id = &"none"; if gun: gun.queue_free()
	await get_tree().process_frame

## where a part is on the gun bone, from the parts' own places (what hangs on a bone only follows it on the next frame)
func in_gun(n: Node3D) -> Transform3D:
	var t := n.transform; var up := n.get_parent()
	while not (up is BoneAttachment3D): t = (up as Node3D).transform * t; up = up.get_parent()
	return t

## part of the copy of the fitted magazine that a two-magazine reload has in the hand
func _spare(n: Node) -> bool:
	while n != null:
		if String(n.name).begins_with("InHand"): return true
		n = n.get_parent()
	return false
