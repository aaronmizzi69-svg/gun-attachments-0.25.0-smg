extends "res://variety.gd"
## 0.29.0: each gun as another player holds it: its parts move with a reload and a shot, and are home again after.
## PLACE=1 prints where the first-person model sits on the gun bone ("place" in the clips files).
const H := {"smg": [["Bolt", "Magazine"], []], "lmg": [["Cover", "Magazine"], []], "ar15": [["Mag_low"], []], "sniper_rifle": [["sniper_magazine"], ["sniper_bolt"]], "deagle": [["Slide", "Magazine_body", "Magazine_base"], ["Slide", "Hammer"]], "machine_pistol": [["Bolt", "Magazine"], ["Bolt"]], "homemade_pistol": [["Striker", "Magazine"], ["Striker"]], "sawn_off": [["Barrels", "Cartridges"], []], "battle_rifle": [["Bolt", "Magazine"], []], "duty_pistol": [["Slide", "Magazine"], ["Slide"]], "pump_shotgun": [["Pump"], ["Pump"]], "navy_revolver": [["Magazine_cylinder"], ["Hammer"]], "crossbow": [["Magazine_bolt", "Lever"], []], "hunting_rifle": [["Magazine"], ["Bolt"]], "typewriter": [["Bolt", "Magazine"], []], "heavy_mg": [["Cover", "Magazine"], []], "ak47": [["Magazine"], []], "magnum": [["Cylinder", "Magazine_rounds"], []]}
const Held := preload("res://mods/gun_attachments/guns/held_parts.gd")
class Body extends Node:
	var vis: Node3D
	func held_visual() -> Node3D: return vis
class Other extends Node3D:
	var is_local := false; var character: Node; var hand = null
	func magazine_rounds(_g) -> int: return 5
func _gun(g: String, p: Node3D) -> void:
	if not H.has(g): return
	print("--- ", g); var gun: Node = ((load("res://mods/gun_attachments/guns/%s/main.gd" % g)) as Script).new(); add_child(gun); gun.set_process(false)
	if g in ["ar15", "sniper_rifle"]:
		gun._mod_id = g; gun._template = gun._load_model({"id": g}, gun.MODEL_GLB); gun._view_script = gun._load_own(gun.VIEW_SCRIPT)
		if g == "sniper_rifle": gun._held_script = gun._load_own(gun.HELD_SCRIPT)
		gun._view = gun._create_view(p); gun._scene = gun._build_held_scene()
	else: gun._mod_init(null, {"id": g}); gun._ensure_view()
	var at: Transform3D = gun._fp_model.transform; var sc := at.basis.get_scale().x; var file: String = {"sniper_rifle": "sniper"}.get(g, g)
	if OS.get_environment("PLACE") != "": print("PLACE %s %.6f %.5f %.5f %.5f" % [file, sc, at.origin.x, at.origin.y, at.origin.z]); return
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://mods/gun_attachments/guns/%s/%s_clips.json" % [g, file])); var pl: Array = data.place
	ok(at.is_equal_approx(Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT).scaled(Vector3.ONE * pl[0]), Vector3(pl[1], pl[2], pl[3]))) or at.origin.distance_to(Vector3(pl[1], pl[2], pl[3])) < 0.001 and absf(sc / pl[0] - 1) < 0.01 and (at.basis.x.normalized().dot(Vector3.BACK) > 0.999), g + ": place in the clips file")
	gun._view.visible = false; p.held_item_id = &"none"
	var ga: Node = (load("res://mods/gun_attachments/ga_test.gd") as Script).new(); add_child(ga); print("models ", ga._load_mag_models()); ga._load_mag_anims()
	for id: String in ga.BUILTIN_PROFILES: ga._profiles[id] = (ga.BUILTIN_PROFILES[id] as Dictionary).duplicate(true)
	var id_: StringName = {"smg": &"ga_smg"}.get(g, StringName(g))
	var item := ItemData.new(); item.id = id_; item.gun = true; item.long_gun = G[g][0] != "pistol"; item.pellet_count = 8 if G[g][0] == "shotgun" else 1; ItemDB.items[String(id_)] = item
	var o := Other.new(); vp.add_child(o); var b := Body.new(); o.add_child(b); o.character = b
	ok(gun._scene != null, g + ": held scene"); var vis: Node3D = gun._scene.instantiate(); vis.position = Vector3(0.25, -0.02, -0.75); vis.rotation.y = PI * 0.5 + 0.35; o.add_child(vis); b.vis = vis
	ok(vis.has_meta(&"ga_held"), g + ": knows its clips")
	var bones: Array = Held._versions((vis.get_meta(&"ga_held") as Dictionary).clips); ok(bones.size() == G[g][1], "%s: %d versions read" % [g, bones.size()])
	var home := {}
	for n: MeshInstance3D in vis.find_children("*", "MeshInstance3D", true, false): home[n] = [n.transform, n.visible]
	var me: Node; var tries := 0; var parts := {}
	for q in (H[g][0] as Array) + (H[g][1] as Array):
		for n: Node3D in home: if String(n.name).to_lower().begins_with(String(q).to_lower()) and not parts.has(q): parts[q] = n
	# a plain reload, a few times over so more than one version comes up
	var most := {}; var hid := 0
	for turn in 6:
		ga.remote_reload(o, item); me = vis.get_node_or_null("GAHeldParts"); if me == null: break
		me.set_process(false)
		var secs: float = me._run.get("secs", 0.0); if turn == 0: print("secs %.2f" % secs)
		if turn == 0: ok(absf(secs - {"pistol": 1.867, "rifle": 2.1, "shotgun": 1.333}[G[g][0]] * {"lmg": 2.5, "heavy_mg": 2.5, "crossbow": 1.238, "magnum": 1.25}.get(g, 1.0)) < 0.01, "%s: takes as long as the reload (%.2f s)" % [g, secs])
		for k in ceili(secs * 30.0) + 2:
			me._process(1.0 / 30.0)
			if turn < 2: await _shot(g + "_h", turn, k)
			for q: String in H[g][0]:
				var n: Node3D = parts.get(q); if n == null: continue
				var t: Transform3D = (home[n][0] as Transform3D).affine_inverse() * n.transform; most[q] = maxf(most.get(q, 0.0), t.origin.length() * n.global_transform.basis.get_scale().x + t.basis.get_rotation_quaternion().get_angle() * 0.1)
				if not n.visible: hid += 1
	ok(me != null, g + ": moves for another player")
	for q: String in H[g][0]: ok(most.get(q, 0.0) > 0.012, "%s: %s moves in the reload (%.2f)" % [g, q, most.get(q, 0.0)])
	ok(_same(home), g + ": every part is home after it")
	# a shot
	if not (H[g][1] as Array).is_empty():
		most = {}
		vis.puff_muzzle(); me = vis.get_node_or_null("GAHeldParts"); me.set_process(false)
		for k in 50:
			me._process(1.0 / 60.0)
			for q: String in H[g][1]: var n: Node3D = parts[q]; most[q] = maxf(most.get(q, 0.0), (n.transform.origin - (home[n][0] as Transform3D).origin).length() * (n.get_parent() as Node3D).global_transform.basis.get_scale().x + ((home[n][0] as Transform3D).basis.get_rotation_quaternion().inverse() * n.transform.basis.get_rotation_quaternion()).get_angle())
		for k in 60: me._process(1.0 / 60.0)
		for q: String in H[g][1]: ok(most[q] > 0.012, "%s: a shot moves the %s (%.3f)" % [g, q, most[q]])
		ok(_same(home), g + ": home after the shot")
		# shot again before it is home, then a reload in the middle of it
		vis.puff_muzzle(); me.set_process(false); me._process(0.03); vis.puff_muzzle(); me._process(0.03); ga.remote_reload(o, item); me.set_process(false); me._process(0.3); ga.remote_reload(o, item); me.set_process(false)
		for k in 100: me._process(0.05)
		ok(_same(home), g + ": shots and reloads on top of each other end in place")
	# a fitted magazine goes with it, and the gun's own stays out of sight
	var kind: String = G[g][0]
	if g in ["smg", "ar15", "deagle", "machine_pistol", "homemade_pistol"]:
		for att: String in (["extended_mag", "jungle_mag", "fast_mag", "homemade_mag"] + (["drum_mag", "twin_drum"] if kind == "rifle" else [])):
			ga.row = {"magazine": att}; ga._apply(vis, false, id_, item, ga.row); var info: Dictionary = vis.get_meta(&"ga_mag", {}); ok(not info.is_empty(), "%s %s: fitted in the hand" % [g, att])
			if info.is_empty(): continue
			var m: Node3D = info.model; ga._playing.clear(); ga.remote_reload(o, item); me.set_process(false); var far := 0.0; var own := 0
			ok(ga._playing.is_empty(), "%s %s: one animation, not two" % [g, att])
			for k in ceili(me._run.secs * 30.0) + 2:
				me._process(1.0 / 30.0); far = maxf(far, m.position.distance_to((info.base as Transform3D).origin) * (m.get_parent() as Node3D).global_transform.basis.get_scale().x)
				if att == "extended_mag": await _shot(g + "_hm", 0, k)
				for n: Node3D in home:
					var nm := String(n.name).to_lower(); if nm.contains("mag") and not nm.contains("eject") and not nm.contains("button") and n.visible: own += 1
			ok(far > 0.1 and own == 0 and m.visible and m.transform.is_equal_approx(info.base), "%s %s: goes with the reload (%.2f m) and back, the gun's own hidden (%d)" % [g, att, far, own])
			ga._clear(vis); await get_tree().process_frame
		await get_tree().process_frame; ok(_same(home), g + ": the gun's own magazine is back when it comes off")
	# with what is fitted on the cover / the barrels
	if g in ["lmg", "sawn_off"]:
		var hd := Node3D.new(); hd.set_meta(&"ga_part", true); vis.add_child(hd); hd.position = (vis.get_node("Model") as Node3D).transform * (Vector3(0, 0.04, 0.6) if g == "lmg" else Vector3(0, 0.03, 0.05)); var on := MeshInstance3D.new(); hd.add_child(on); var h0 := hd.transform
		if g == "lmg": vis.set_meta(&"ga_optic", {"model": on})
		else: vis.set_meta(&"ga_nodes", [hd])
		ga.remote_reload(o, item); me.set_process(false); var far := 0.0
		for k in 200: me._process(1.0 / 30.0); far = maxf(far, hd.position.distance_to(h0.origin))
		ok(far > 0.03 and hd.transform.is_equal_approx(h0), "%s: what is fitted on it goes along (%.2f m) and back" % [g, far])
	if g == "sawn_off":
		vis.remove_meta(&"ga_nodes"); ga.row = {"magazine": "shell_holder"}; ga._apply(vis, false, id_, item, ga.row); var info: Dictionary = vis.get_meta(&"ga_mag", {}); ok(not info.is_empty(), "sawn_off shell_holder: fitted in the hand")
		for turn in 4:
			ga._playing.clear(); ga.remote_reload(o, item); me.set_process(false); var secs: float = me._run.secs; ok(absf(secs - 1.333 * 0.6) < 0.01, "sawn_off shell_holder: quicker, as in first person (%.2f s)" % secs)
			for q: Variant in ga._playing: ok(absf(ga._playing[q].dur - secs) < 0.001, "sawn_off shell_holder: its shells keep time with the reload (%.2f s)" % ga._playing[q].dur)
			var seen := []
			for k in 60:
				me._process(secs / 60.0); for q: Variant in ga._playing: ga._playing[q].start = Time.get_ticks_msec() / 1000.0 - (k + 1) / 60.0 * float(ga._playing[q].dur)
				ga._tick_anims(); await _shot("sawn_off_hc", turn, k); var c := 0; for q in 2: if (info.model.find_child("shell_%d" % q, true, false) as Node3D).visible: c += 1
				if seen.is_empty() or seen[-1] != c: seen.append(c)
			ok(seen == [2, 0, 2] or seen == [2, 0], "sawn_off shell_holder: the shells go off it %s" % [seen])
		ga._clear(vis); await get_tree().process_frame; ok(_same(home), "sawn_off: home after that")
	# the real clock runs it too
	ga.remote_reload(o, item); await get_tree().process_frame; await get_tree().process_frame; ok(me.is_processing() and me._run.get("t", 0.0) > 0.0, g + ": runs by itself")
	o.queue_free(); gun.queue_free(); ga.queue_free(); await get_tree().process_frame

func _same(home: Dictionary) -> bool:
	for n: Node3D in home: if not n.transform.is_equal_approx(home[n][0]) or n.visible != home[n][1]: print("  off: ", n.name, n.visible); return false
	return true
