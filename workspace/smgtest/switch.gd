extends "res://mags.gd"
## 0.30.2: switching to another gun partway through a reload, and back: every gun, every version of its reload, with every
## magazine attachment it takes and without, at five moments, put away with the holster clip or hidden at once.
## As soon as it is put away every moving part must be home, it must come back whole, and the next reload must be a normal
## one. Also the DKS-501's bolt after a shot, and guns in other players' hands. SW=one of them.
const W := {"rifle": ["rifle", &"rifle"], "smg": ["rifle", &"ga_smg"], "lmg": ["rifle", &"lmg"], "ar15": ["rifle", &"ar15"], "sniper_rifle": ["rifle", &"sniper_rifle"], "pistol": ["pistol", &"pistol"], "deagle": ["pistol", &"deagle"], "machine_pistol": ["pistol", &"machine_pistol"], "homemade_pistol": ["pistol", &"homemade_pistol"], "shotgun": ["shotgun", &"shotgun"], "sawn_off": ["shotgun", &"sawn_off"], "battle_rifle": ["rifle", &"battle_rifle"], "duty_pistol": ["pistol", &"duty_pistol"], "pump_shotgun": ["shotgun", &"pump_shotgun"], "navy_revolver": ["pistol", &"navy_revolver"], "crossbow": ["rifle", &"crossbow"], "hunting_rifle": ["rifle", &"hunting_rifle"], "typewriter": ["rifle", &"typewriter"], "heavy_mg": ["rifle", &"heavy_mg"], "ak47": ["rifle", &"ak47"], "magnum": ["pistol", &"magnum"]}
const AT := [0.18, 0.36, 0.5, 0.64, 0.85]
const DT := 1.0 / 30.0
var clock := 0.0      # the test's own time: main.gd's animations are put on it
var born := {}
func _ready() -> void:
	seed(7); await super()
func _gun(g0: String, p: Node3D) -> void:
	if g0 != "rifle": return      # the parent's loop: once
	for g: String in W: if OS.get_environment("SW") in ["", g]: await _switch(g, p)
func puts(kind: int) -> void: RifleViewmodel.puts_away = kind; PistolViewmodel.puts_away = kind; ShotgunViewmodel.puts_away = kind

func _switch(g: String, p: Node3D) -> void:
	print("--- ", g); var gun: Node = null; var v: Node3D; var base: String = W[g][0]; var id: StringName = W[g][1]
	var item := ItemData.new(); item.id = id; item.gun = true; item.long_gun = base != "pistol"; item.pellet_count = 8 if base == "shotgun" else 1; ItemDB.items[String(id)] = item
	if g in ["rifle", "pistol", "shotgun"]:
		v = {"rifle": RifleViewmodel, "pistol": PistolViewmodel, "shotgun": ShotgunViewmodel}[g].new(); hold.add_child(v)
		if g == "rifle": Own.install(v, "res://mods/gun_attachments/guns/rifle/rifle_clips.json", "Rifle", null, func(_t: String) -> void: pass, func(t: String) -> void: ok(false, t))
		if g == "shotgun": ga._shotgun_clips(v)
	else:
		gun = ((load("res://mods/gun_attachments/guns/%s/main.gd" % g)) as Script).new(); add_child(gun); gun.set_process(false)
		if g in ["ar15", "sniper_rifle"]:
			gun._mod_id = g; gun._template = gun._load_model({"id": g}, gun.MODEL_GLB); gun._view_script = gun._load_own(gun.VIEW_SCRIPT); gun._view = gun._create_view(p); gun._view_player = p
		else: gun._mod_init(null, {"id": g}); gun._ensure_view()
		v = gun._view
	id = v._weapon_id() if gun else id
	var pk := v.get_node_or_null("ClipPicker"); if pk: pk.set_process(false)
	v._tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; v.set_process(false); ga._fp_views = {p.get_instance_id(): [v]}
	var step := func() -> void:
		clock += DT
		if gun: gun._drive_view(DT)
		v._process(DT); v._tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		if v._tree.active: v._tree.advance(DT)
		if gun:      # its parts go where the bones are now
			if "_bolt" in gun:
				for f in [gun._cover, gun._bolt, gun._shells]: Own.tick(f, v)
				gun._tick_mag(v)
			else: Own.tick(gun._mag_follow, v)
		for k: Variant in ga._playing:
			if not born.has(ga._playing[k]): pass
			ga._playing[k].start = Time.get_ticks_msec() / 1000.0 - (clock - float(born.get(k, clock)))
		ga._tick_anims()
	var out := func() -> void:      # another gun in the hand
		p.held_item_id = &"none"; p.rel = false
		if gun == null: v.set_equipped(false)
	var back := func() -> void:
		p.held_item_id = id
		if gun == null: v.set_equipped(true)
	var load_ := func(key: String) -> float:
		p.rel = true; var len: float = v.clip_length(&"reload")
		if gun == null: v.play_reload()
		ga._playing.clear(); ga._play_mag(p, id, key, len); born.clear()
		for k: Variant in ga._playing: born[k] = clock
		return len
	var atts: Array = [""]
	for a: String in ga.ATTACHMENTS:
		var def: Dictionary = ga.ATTACHMENTS[a]
		if def.slot == "magazine" and (def.fits as Array).has(base) and ga._mag_models.has("%s|%s" % [a, base]) and g not in ["lmg", "sniper_rifle"] and (g != "sawn_off" or a == "shell_holder"): atts.append(a)
	for att: String in atts:
		puts(0); p.held_item_id = &"none"; p.rel = false; if gun: step.call()
		v.set_equipped(false); v._busy = false; ga.row = {"magazine": att} if att != "" else {}; v.visible = true; back.call()
		for j in 60: step.call()
		await get_tree().process_frame; ga._apply(v, true, id, item, ga.row)
		if att != "" and (v.get_meta(&"ga_mag", {}) as Dictionary).is_empty(): ok(false, "%s %s: fitted" % [g, att]); continue
		await get_tree().process_frame; await get_tree().process_frame; step.call()
		# what a normal draw moves (the bolt it works), so that isn't taken for something left over
		var home := snap(v); var drawn := {}
		if pk and pk.sets.has(&"draw"):
			for d in (pk.sets[&"draw"].all as Array).size():
				pk._put(pk.sets[&"draw"], d); puts(2); out.call(); step.call(); back.call()
				for j in 45: step.call(); for n: Node in off(home): drawn[n] = true
		if gun and "_bolt" in gun and (gun._bolt.has("bone_rest") or not pk and &"draw" in (gun._bolt.get("during", []) as Array)):      # a pump or slide goes with the game's own hand in its put-away and draw too
			puts(1); out.call(); for j in 32: step.call(); for n: Node in off(home): drawn[n] = true
			back.call(); for j in 45: step.call(); for n: Node in off(home): drawn[n] = true
			puts(0)
		if g == "crossbow": for n: Node in v.find_children("*", "MeshInstance3D", true, false): if String(n.name).begins_with("Bow_") or n.name == &"Magazine_bolt": drawn[n] = true      # put away with the string let go: it stays so until it is loaded
		for j in 20: step.call()
		var w0 := off(home); ok(w0.is_empty(), "%s %s: in one piece after a normal draw %s" % [g, att, names(w0)])
		for i: int in (pk._free(pk.sets[&"reload"]) if pk and pk.sets.has(&"reload") else [0]):
			for key: String in (["anim", "flip_anim"] if att == "jungle_mag" else ["anim"]):
				var who := "%s %s %d%s" % [g, att if att != "" else "nothing on", i + 1, " flip" if key == "flip_anim" else ""]; if pk and pk.sets.has(&"reload"): pk._put(pk.sets[&"reload"], i)
				# a whole one first: which parts it moves, and how far
				var usual := {}; var len: float = load_.call(key); for j in ceili(len / DT): step.call(); for n: Node in off(home): usual[n] = true
				p.rel = false; for j in 20: step.call()
				var left := off(home); ok(left.is_empty() and (usual.size() > 0 or att == "extended_mag" and g == "shotgun" or g in ["shotgun", "pistol", "rifle"]), "%s: a whole reload ends in one piece %s" % [who, names(left)])
				var bad_away := {}; var bad_back := {}; var bad_end := {}; var bad_next := {}; var bad_hand := 0.0; var few := 0; var runs := 0
				for kind in [1, 2]:
					for at: float in AT:
						for soon: bool in [false, true]:      # back again after a second, or at once and reloading before the draw is over
							runs += 1; puts(0); load_.call(key); for j in int(len * at / DT): step.call()
							var g0 := grip(v)
							puts(kind); out.call(); step.call(); step.call()
							for j in (30 if not soon else 1): add(bad_away, off(home, drawn), at); step.call()
							back.call(); step.call()
							if not soon:
								for j in 45: add(bad_back, off(home, drawn), at); step.call()
								add(bad_end, off(home), at); bad_hand = maxf(bad_hand, grip_off(v, home))
							else: for j in 3: add(bad_back, off(home, drawn), at); step.call()
							puts(0); var moved := {}; load_.call(key); for j in ceili(len / DT): step.call(); for n: Node in off(home): moved[n] = true
							p.rel = false; for j in 20: step.call()
							add(bad_next, off(home), at); if moved.size() < usual.size(): few += 1
							bad_hand = maxf(bad_hand, grip_off(v, home))
				ok(bad_away.is_empty(), "%s: put away in one piece %s" % [who, bad_away]); ok(bad_back.is_empty(), "%s: drawn again in one piece %s" % [who, bad_back])
				ok(bad_end.is_empty() and bad_next.is_empty() and few == 0, "%s: right again after, and so is the next reload (%d switches) %s %s %d" % [who, runs, bad_end, bad_next, few]); ok(bad_hand < 0.015, "%s: hands back on the gun (%.1f mm)" % [who, bad_hand * 1000])
		if g == "sniper_rifle":      # the bolt worked after a shot
			var away := {}; var end := {}; var hand := 0.0; var most := 0
			for kind in [1, 2]: for k in [8, 14, 20, 26, 32]:
				puts(0); p.rounds -= 1; for j in k: step.call(); most = maxi(most, off(home).size())
				puts(kind); out.call(); step.call(); step.call(); add(away, off(home, drawn), k); for j in 20: step.call()
				back.call(); for j in 45: step.call(); add(end, off(home, drawn), k)
				hand = maxf(hand, grip_off(v, home))
			ok(most > 0 and away.is_empty() and end.is_empty() and hand < 0.015, "sniper_rifle bolt after a shot: put away and drawn in one piece %s %s (%.1f mm)" % [away, end, hand * 1000])
		puts(0); ga._playing.clear(); ga._clear(v); await get_tree().process_frame; await get_tree().process_frame
	if gun and gun.has_method(&"_build_held_scene"): await _others(g, base, id, item, gun, p)
	v.visible = false; p.held_item_id = &"none"; if gun: gun.queue_free()
	await get_tree().process_frame

class Body extends Node:
	var vis: Node3D
	func held_visual() -> Node3D: return vis
class Other extends Node3D:
	var is_local := false; var character: Node; var hand = null
	func magazine_rounds(_g) -> int: return 5
## another player switches guns partway: theirs is hidden, or taken out of the world, and comes back
func _others(g: String, base: String, id: StringName, item: ItemData, gun: Node, p: Node3D) -> void:
	if g == "sniper_rifle": gun._held_script = gun._load_own(gun.HELD_SCRIPT)
	var scene: PackedScene = gun._scene if gun._scene != null else gun._build_held_scene(); var o := Other.new(); vp.add_child(o); var b := Body.new(); o.add_child(b); o.character = b; var vis: Node3D = scene.instantiate(); o.add_child(vis); b.vis = vis
	var held := load("res://mods/gun_attachments/guns/held_parts.gd")
	for att: String in (["", "shell_holder"] if g == "sawn_off" else ["", "extended_mag"] if g not in ["lmg", "sniper_rifle"] else [""]):
		ga.row = {"magazine": att} if att != "" else {}; ga._apply(vis, false, id, item, ga.row); await get_tree().process_frame; await get_tree().process_frame
		var home := snap_all(vis); var wrong := {}; var moved := 0
		for how in ["hidden", "taken out", "dropped"]:
			for at: float in AT:
				ga._playing.clear(); ga.remote_reload(o, item); var me: Node = vis.get_node("GAHeldParts"); me.set_process(false); var secs: float = me._run.secs; born.clear(); clock = 0.0
				var tick := func(d: float) -> void:
					clock += d; if vis.is_inside_tree(): me._process(d)
					for k: Variant in ga._playing: ga._playing[k].start = Time.get_ticks_msec() / 1000.0 - clock
					ga._tick_anims()
				for j in int(secs * at / DT): tick.call(DT)
				moved = maxi(moved, off(home).size())
				if how == "hidden": vis.visible = false
				elif how == "taken out": o.remove_child(vis)
				else: vis.reparent(vp)
				if how != "dropped":
					tick.call(DT); tick.call(DT); vis.visible = true
					if how == "taken out": o.add_child(vis); await get_tree().process_frame
					add(wrong, off(home), "%s %.2f" % [how, at])
				else:
					for j in ceili(secs / DT) + 2: tick.call(DT)
					add(wrong, off(home), "%s %.2f" % [how, at]); vis.reparent(o)
				for j in ceili(secs / DT) + 2: tick.call(DT)
				add(wrong, off(home), "after %s %.2f" % [how, at])
		ok(moved > 0 and wrong.is_empty(), "%s %s in another player's hands: whole again when they switch back %s" % [g, att, wrong])
		ga._clear(vis); await get_tree().process_frame; await get_tree().process_frame
	# gone altogether halfway
	ga.remote_reload(o, item); vis.free(); ga._tick_anims(); ok(true, g + ": taken away halfway: no error"); o.queue_free()

## every part's own place and whether it shows; not the bones, nor what only hangs on them
func snap(v: Node3D) -> Dictionary: var s := snap_all(v._model); s["grip"] = grip(v); return s
func snap_all(root: Node3D) -> Dictionary:
	var s := {}
	for n: Node3D in root.find_children("*", "Node3D", true, false):
		if n is BoneAttachment3D or n is Skeleton3D or n is Light3D or n is GPUParticles3D: continue
		s[n] = [n.transform, n.visible]
	return s
func off(home: Dictionary, but: Dictionary = {}) -> Array:
	var out := []
	for n: Variant in home:
		if n is String or but.has(n): continue
		if not is_instance_valid(n): continue
		var a: Transform3D = n.transform; var b: Transform3D = home[n][0]; var show: bool = home[n][1]
		if n.visible != show or show and (a.origin.distance_to(b.origin) > 0.0015 or a.basis.x.distance_to(b.basis.x) + a.basis.y.distance_to(b.basis.y) > 0.02 * b.basis.x.length()): out.append(n)
	return out
func names(a: Array) -> Array: return a.map(func(n: Node) -> String: return String(n.name) + ("" if n.visible else " (hidden)")).slice(0, 4)
func add(to: Dictionary, a: Array, at: Variant) -> void:
	for n: String in names(a):
		var l: Array = to.get_or_add(n, []); if not l.has(at): l.append(at)
func grip(v: Node3D) -> Array:
	var gs: Skeleton3D = v.gun_skeleton(); var arms: Skeleton3D
	for s: Skeleton3D in v._model.find_children("*", "Skeleton3D", true, false): if s.get_bone_count() > 20: arms = s
	var m := (gs.global_transform * gs.get_bone_global_pose(gs.find_bone("Main"))).affine_inverse() * arms.global_transform
	return [m * arms.get_bone_global_pose(arms.find_bone("hand_L")).origin, m * arms.get_bone_global_pose(arms.find_bone("hand_R")).origin]
func grip_off(v: Node3D, home: Dictionary) -> float: var a := grip(v); return maxf(a[0].distance_to(home.grip[0]), a[1].distance_to(home.grip[1]))
