extends "res://mags.gd"
## 0.30.0: the shotguns with a shell holder, a drum or a longer tube, through the real main.gd: the reload made for it is
## played, the shells go off the holder as the hand has them, the drum goes with the hand; without one, the usual reloads.
## GUN= and OUT= as in mags.gd; ALL=1 saves every frame (for a video).
const SG := {"shotgun": ["shell_holder", "drum_mag", "extended_mag", ""], "sawn_off": ["shell_holder", ""]}
const WANT := {"shotgun|shell_holder": 1, "shotgun|drum_mag": 1, "shotgun|extended_mag": 1, "shotgun|": 1, "sawn_off|shell_holder": 2, "sawn_off|": 2}
func s_of(was: Variant, c: Vector3) -> Variant: return c - (was[0] as Vector3) if was != null else null
func _gun(g: String, p: Node3D) -> void:
	if g != "rifle": return          # the parent's loop: once
	for k: String in SG: if OS.get_environment("SGUN") in ["", k]: await _shotgun(k, p)
func _shotgun(g: String, p: Node3D) -> void:
	print("--- ", g); var gun: Node = null; var v: Node3D; var id := StringName(g); var item := ItemData.new(); item.id = id; item.gun = true; item.pellet_count = 8; ItemDB.items[g] = item
	if g == "shotgun": v = ShotgunViewmodel.new(); hold.add_child(v); p.shotgun_view = v if "shotgun_view" in p else null; ga._shotgun_clips(v)
	else: gun = (load("res://mods/gun_attachments/guns/sawn_off/main.gd") as Script).new(); add_child(gun); gun.set_process(false); gun._mod_init(null, {"id": g}); gun._ensure_view(); v = gun._view
	var pk := v.get_node_or_null("ClipPicker"); ok(pk != null, g + ": has reloads to pick from"); pk.set_process(false)
	v._tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; v.set_process(false)
	var gs: Skeleton3D = v.gun_skeleton(); var arms: Skeleton3D; for s: Skeleton3D in v._model.find_children("*", "Skeleton3D", true, false): if s.get_bone_count() > 20: arms = s
	var mb := gs.find_bone("Main"); var sb := gs.find_bone("BulletInChamber"); ga._fp_views = {p.get_instance_id(): [v]}; var rs: Dictionary = pk.sets[&"reload"]
	var step := func() -> void:
		if gun: gun._drive_view(1.0 / 60.0)
		v._process(1.0 / 60.0); v._tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; v._tree.advance(1.0 / 60.0)
		if gun: for f in [gun._cover, gun._bolt, gun._shells]: Own.tick(f, v)
	for att: String in SG[g]:
		ga.row = {"magazine": att} if att != "" else {}; p.held_item_id = id; p.rel = false; v.visible = true; if gun == null: v.set_equipped(true)
		for j in 80: step.call()
		await get_tree().process_frame; ga._apply(v, true, id, item, ga.row); v._busy = false; pk._process(0.1)
		var info: Dictionary = v.get_meta(&"ga_mag", {}); ok(info.is_empty() == (att == ""), "%s %s: fitted" % [g, att])
		var free: Array = pk._free(rs); ok(free.size() == WANT[g + "|" + att] and free.has(rs.now) and free.all(func(i: int) -> bool: return rs.only[i] == (att if att in ["shell_holder", "drum_mag"] else "")), "%s '%s': its own reloads %s, one of them ready (%d)" % [g, att, free, rs.now])
		var loose: Array = v._model.find_children("BuckShot*", "MeshInstance3D", true, false)
		if g == "shotgun": ok(loose.size() == 1 and loose[0].visible == (att != "drum_mag"), "%s '%s': the loose shell %s" % [g, att, "hidden" if att == "drum_mag" else "there"])
		for i: int in free:
			var who := "%s %s %d" % [g, att if att != "" else "nothing on", i]; pk._put(rs, i); var len: float = v.clip_length(&"reload"); var n := ceili(len * 60.0); ok(absf(len - 4.0 / 3.0) < 0.01, "%s: as long as the game's (%.2f s)" % [who, len])
			var model: Node3D = info.get("model"); var home := in_gun(model) if model else Transform3D(); var rest := gs.get_bone_global_pose(mb).affine_inverse() * gs.get_bone_global_pose(sb)
			p.rel = true; if gun == null: v.play_reload()
			ga._playing.clear(); ga._play_mag(p, id, "anim", len); var trip := {}; var prev := {}; var seated := {}; var gone := 0; var seen := []; var slip := 0.0; var far := 0.0; var moved := 0.0; var off := 0.0
			for j in n + 6:
				if j == n: p.rel = false
				step.call(); for k: Variant in ga._playing: ga._playing[k].start = Time.get_ticks_msec() / 1000.0 - (j + 1) / 60.0
				ga._tick_anims(); var pic := [4, n * 2 / 10, n * 35 / 100, n / 2, n * 65 / 100, n * 8 / 10].find(j)
				if OS.get_environment("OUT") != "" and (OS.get_environment("ALL") != "" and j % 2 == 0 or OS.get_environment("ALL") == "" and pic >= 0):
					for z in 2: await get_tree().process_frame
					await RenderingServer.frame_post_draw
					vp.get_texture().get_image().save_png("%s/%s_%s_%d_%04d.png" % [OS.get_environment("OUT"), g, att if att != "" else "none", i, j])
				if gun:
					var cart := gun._fp_model.find_child("Cartridges*", true, false) as MeshInstance3D; var old: MeshInstance3D = gun._shells.get("old")
					if j < 10 and not cart.visible and not old.visible: gone += 1
					for q: MeshInstance3D in [cart, old]:
						if q == null: continue
						if not q.visible: prev.erase(q); continue
						var c: Vector3 = vp.get_camera_3d().global_transform.affine_inverse() * (gs.global_transform * gs.get_bone_global_pose(mb) * in_gun(q)) * q.mesh.get_aabb().get_center()
						var seat: Vector3 = in_gun(gun._fp_model.find_child("Barrels*", true, false)).affine_inverse() * in_gun(q) * q.mesh.get_aabb().get_center()
						if seated.has(q) and seat.distance_to(seated[q]) < 0.0005: prev.erase(q)      # sitting in the barrels: it only goes where the gun goes
						seated[q] = seat
						if prev.has(q): var s := c - (prev[q][0] as Vector3); var tr: Array = trip.get_or_add(q, [0.0, 0.0, -INF]); tr[0] = maxf(tr[0], s.length()); tr[2] = maxf(tr[2], c.x - prev[q][2]); if prev[q][1] != null: tr[1] = maxf(tr[1], (s - prev[q][1]).length())
						prev[q] = [c, s_of(prev.get(q), c), prev[q][2] if prev.has(q) else c.x]
				if j >= n: continue
				var sh := gs.get_bone_global_pose(mb).affine_inverse() * gs.get_bone_global_pose(sb)
				if att == "shell_holder":
					var c := 0; for q in 6: var m := model.find_child("shell_%d" % q, true, false) as Node3D; if m and m.visible and m is MeshInstance3D and m.mesh: c += 1
					if seen.is_empty() or seen[-1][0] != c: seen.append([c, snappedf(j / 60.0, 0.01)])
				if att == "drum_mag": var want := sh * rest.affine_inverse() * home; slip = maxf(slip, in_gun(model).origin.distance_to(want.origin)); far = maxf(far, want.origin.distance_to(home.origin))
				elif model: off = maxf(off, in_gun(model).origin.distance_to(home.origin))
			if gun:
				var cart := gun._fp_model.find_child("Cartridges*", true, false) as MeshInstance3D; var old: MeshInstance3D = gun._shells.old
				ok(gone == 0 and trip.has(old) and trip.has(cart) and cart.visible and not old.visible, who + ": spent and new shells are two pieces, and it ends loaded")
				for q: MeshInstance3D in [old, cart]: ok(trip[q][0] < (0.09 if q == old else 0.055) and trip[q][1] < (0.012 if q == old else 0.03), "%s: %s shells move smoothly (%.1f cm a frame at most, changing by %.1f)" % [who, "spent" if q == old else "new", trip[q][0] * 100, trip[q][1] * 100])
				ok(trip[old][2] > 0.1, "%s: spent shells fall to the right (%.2f m)" % [who, trip[old][2]])
			if att == "shell_holder": ok(seen.map(func(x): return x[0]) == ([6, 5, 4, 6] if g == "shotgun" else [2, 0, 2]) or seen.map(func(x): return x[0]) == ([6, 5, 4] if g == "shotgun" else [2, 0]), "%s: shells on the holder %s" % [who, seen])
			if att == "shell_holder" and g == "shotgun": ok(off < 0.001, "%s: the holder stays put (%.3f)" % [who, off])
			if att == "extended_mag": ok(off < 0.01, "%s: the tube stays on (%.3f)" % [who, off])
			if att == "drum_mag": ok(slip < 0.01 and far > 0.25, "%s: goes with the hand (%.2f m), %.1f cm off" % [who, far, slip * 100])
			if model:
				ok(in_gun(model).origin.distance_to(home.origin) < 0.001 and model.visible, who + ": home again"); var all := true; for q: Node in model.find_children("shell_*", "MeshInstance3D", true, false): all = all and q.visible
				ok(all, who + ": holder full again")
		if att != "": ga._clear(v); await get_tree().process_frame; v._busy = false; pk._process(0.1); ok(rs.only[rs.now] == "", "%s %s: taken off, the usual reload is back" % [g, att]); ok(loose.is_empty() or loose[0].visible or g != "shotgun", g + ": loose shell back")
	v.visible = false; p.held_item_id = &"none"; if gun: gun.queue_free()
	await get_tree().process_frame
