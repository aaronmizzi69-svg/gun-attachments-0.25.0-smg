extends Node3D
## 0.36.0: lasers. OUT=dir saves pictures (every laser in first person by day and night, seen from the side and from in front,
## through a scope); without it: 40 s of the home-made one in real time (does it cut out?), switch, scope, rangefinder numbers.
const D := 1.0 / 60.0
var vp: SubViewport; var ga: Node; var cam: Camera3D; var p: Node3D; var v: Node3D; var h: Node; var env: Environment; var sun: DirectionalLight3D; var out := OS.get_environment("OUT"); var ok_n := 0; var bad := 0; var item: ItemData
func ok(c: bool, w: String) -> void:
	if c: ok_n += 1; print("ok    ", w)
	else: bad += 1; print("FAIL  ", w)
func box(q: Vector3, z: Vector3, c: Color) -> void:
	var b := StaticBody3D.new(); b.position = q; var s := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = z; s.shape = bs; b.add_child(s)
	var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = z; m.mesh = bm; var t := StandardMaterial3D.new(); t.albedo_color = c; t.roughness = 1.0; m.material_override = t; b.add_child(m); vp.add_child(b)
func _ready() -> void:
	vp = SubViewport.new(); vp.size = Vector2i(1280, 800); vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if out != "" else SubViewport.UPDATE_DISABLED; add_child(vp)
	p = (load("res://player_laser.gd") as Script).new(); vp.add_child(p); p.add_to_group(&"player")
	cam = Camera3D.new(); cam.fov = 75; cam.near = 0.01; p.add_child(cam); cam.current = true; p.camera = cam
	sun = DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, -30, 0); vp.add_child(sun)
	var we := WorldEnvironment.new(); env = Environment.new(); env.background_mode = Environment.BG_COLOR; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color.WHITE; we.environment = env; vp.add_child(we); day(true)
	box(Vector3(0, -1.7, -20), Vector3(60, 0.2, 60), Color(0.36, 0.37, 0.35)); box(Vector3(0, 1.5, -14), Vector3(9, 6.4, 0.4), Color(0.52, 0.40, 0.32)); box(Vector3(-3.2, -0.6, -8), Vector3(1.6, 2, 1.6), Color(0.45, 0.36, 0.22)); box(Vector3(5.5, 1.5, -7), Vector3(0.4, 6.4, 14), Color(0.42, 0.44, 0.46))
	var rv := RifleViewmodel.new(); cam.add_child(rv); p.rifle_view = rv; v = rv
	var pv := PistolViewmodel.new(); cam.add_child(pv); p.pistol_view = pv; pv.visible = false; var sv := ShotgunViewmodel.new(); cam.add_child(sv); p.shotgun_view = sv; sv.visible = false
	h = (load("res://hand.gd") as Script).new(); p.add_child(h); p.hand = h
	ga = (load("res://mods/gun_attachments/ga_test.gd") as Script).new(); add_child(ga)
	for id: String in ga.BUILTIN_PROFILES: ga._profiles[id] = (ga.BUILTIN_PROFILES[id] as Dictionary).duplicate(true)
	ga._load_mag_models(); ga._load_mag_anims()
	for a: String in ga.ATTACHMENTS: if ga.ATTACHMENTS[a].get("slot", "") in ["laser", "optic"]: ga._load_attachment_model(a)
	item = ItemData.new(); item.id = &"rifle"; item.gun = true; item.long_gun = true; item.pellet_count = 1; ItemDB.items["rifle"] = item
	v._model.rotation.y = PI; v._tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; v.set_process(false); v.visible = true; v.set_equipped(true)
	p.item = item; p.held_item_id = &"rifle"; ga._fp_views = {p.get_instance_id(): [v]}
	for j in 3: await get_tree().physics_frame
	if OS.get_environment("FILM") != "": await _film()
	elif OS.get_environment("LAMP") != "": await _lamp_pictures()
	elif out != "": await _pictures()
	else: await _checks()
	print("RESULT %d ok, %d failed" % [ok_n, bad]); get_tree().quit(1 if bad else 0)
func day(on: bool) -> void:
	env.background_color = Color(0.55, 0.68, 0.82) if on else Color(0.02, 0.025, 0.04); env.ambient_light_energy = 0.8 if on else 0.12; sun.light_energy = 1.0 if on else 0.04
func fit(att: String, extra := {}) -> void:
	ga._clear(v); var r := {"laser": att}; r.merge(extra); ga.row = r; ga._apply(v, true, &"rifle", item, r); pose()
func pose() -> void:
	v._process(D); v._tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; v._tree.advance(D); v.position = v._rest_position; v.rotation = v._rest_rotation
	for sk: Skeleton3D in v._model.find_children("*", "Skeleton3D", true, false): sk.force_update_all_bone_transforms()
	for b: BoneAttachment3D in v._model.find_children("*", "BoneAttachment3D", true, false): b.on_skeleton_update()
var clock := 1000.0
func tick(real := false) -> void:
	ga._tick_lasers(D); clock += D
	if real: ga._laser_late._process(D)      # as the mod does it
	else: ga._draw_beams(clock)
## Degrees between the dot (or where the beam goes) and the middle of the screen.
func off() -> float: return rad_to_deg((beam().Dot.global_position - p.aim_origin()).angle_to(p.aim_direction())) if beam().Dot.visible else 90.0
func beam() -> Dictionary: return ga._beams.get(p.get_instance_id(), {})
func snap(n: String, now: float) -> void:
	for j in 8: pose(); ga._draw_beams(now + j * 0.2); await get_tree().process_frame
	var at := now + 1.6; ga._draw_beams(at)
	while "homemade" in n and not beam().has("beam") and at < now + 12.0 and ga.LaserLook.sputter(at, 1.0, 9.0) < 0.9: at += 0.05; ga._draw_beams(at)
	ga._draw_beams(at + 0.001); await get_tree().process_frame; await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png("%s/%s.png" % [out, n])
func _pictures() -> void:
	for j in 45: pose()
	cam.rotation = Vector3(-0.02, 0.06, 0)
	for a: String in ["laser_pointer", "green_laser", "rangefinder", "ir_laser", "homemade_laser"]:
		fit(a)
		for d: bool in [true, false]: day(d); await snap("%s_%s" % [a, "day" if d else "night"], 0.05)
	fit("laser_pointer"); day(true)
	cam.rotation = Vector3(-0.35, 0.0, 0); await snap("floor_day", 0.05); cam.rotation = Vector3(-0.04, -0.62, 0); await snap("wall_day", 0.05); cam.rotation = Vector3(-0.02, 0.06, 0)
	var eye := Camera3D.new(); eye.fov = 60; vp.add_child(eye); var fixed := cam       # what other people see
	for d: bool in [true, false]:
		day(d); eye.current = true; eye.position = Vector3(3.6, 0.4, -4.5); eye.look_at(Vector3(-0.3, -0.2, -6.0)); await snap("side_%s" % ["day" if d else "night"], 0.05)
		var q: Dictionary = ga._beam_of(p, 0.05); eye.position = q.from.lerp(q.to, 0.45) + Vector3(0.10, 0.05, 0); eye.look_at(q.from); await snap("front_%s" % ["day" if d else "night"], 0.05)
	fixed.current = true; day(true); eye.queue_free()
	if ga.has_method("_laser_screen"):
		fit("laser_pointer", {"optic": "acog"}); v._model.visible = false; var ov: Node3D = v.get_meta(&"ga_optic").model; ov.visible = false; cam.fov = 22; ga._show_overlay(cam, ga.ATTACHMENTS.acog, 1.0, 1.0); ga._fov_cam = cam; ga._fov_target = 22.0; ga._late_fov(); await snap("scope_day", 0.05); v._model.visible = true
# 0.37.0: flashlights and the bipod
func _lamp_pictures() -> void:
	for a: String in ["bipod"]: ga._load_attachment_model(a)
	for j in 45: pose()
	cam.rotation = Vector3(-0.02, 0.06, 0)
	for a: String in ["flashlight", "light_laser"]:
		fit(a)
		for d: bool in [true, false]: day(d); await snap("%s_%s" % [a, "day" if d else "night"], 0.05)
	var eye := Camera3D.new(); eye.fov = 60; vp.add_child(eye); eye.current = true; day(false)
	eye.position = Vector3(3.6, 0.4, -4.5); eye.look_at(Vector3(-0.3, -0.2, -6.0)); await snap("lamp_side", 0.05); eye.position = Vector3(0.2, 0.05, -5.0); eye.look_at(Vector3.ZERO); await snap("lamp_front", 0.05)
	day(true); ga._clear(v); ga.row = {"grip": "bipod"}; ga._apply(v, true, &"rifle", item, ga.row); eye.position = Vector3(-1.0, -0.12, -0.55); eye.look_at(Vector3(0.1, -0.14, -0.55))
	for st: int in [0, 4]:
		p.net_state = st
		for j in 30: pose(); tick(true)
		await snap("bipod_%d" % st, 0.05)
	cam.current = true; await snap("bipod_fp", 0.05)
func _lamps() -> void:
	ga._load_attachment_model("bipod")
	for a: String in ["flashlight", "light_laser"]:
		fit(a); ga._laser_on = true
		for j in 20: tick(); await get_tree().process_frame
		var b := beam(); ok(b.has("lamp") and b.lamp.visible and b.lamp.spot_range > 13.0 and b.lamp.spot_range < 24.0, a + ": lit, and reaches the wall, not far past it (%.1f m)" % b.lamp.spot_range)
		ok(rad_to_deg((-b.lamp.global_basis.z).angle_to(p.aim_direction())) < 2.0, a + ": shines where you aim"); ok(b.Dot.visible == (a == "light_laser"), a + (": with a dot" if a == "light_laser" else ": no dot"))
		ga._laser_on = false
		for j in 5: tick(); await get_tree().process_frame
		ok(not b.root.visible, a + ": the switch puts it out"); ga._laser_on = true
	fit("laser_pointer")
	for j in 5: tick(); await get_tree().process_frame
	ok(not beam().lamp.visible and beam().Dot.visible, "a laser after a flashlight: no light left on")
	ga._clear(v); ga.row = {"grip": "bipod"}; ga._apply(v, true, &"rifle", item, ga.row); p.net_state = 0; var up: Dictionary = ga._stats_for(p, &"rifle"); var leg := v.find_child("leg_L_foot", true, false) as Node3D
	for j in 40: tick(true)
	var y0 := leg.transform; p.net_state = 4; var down: Dictionary = ga._stats_for(p, &"rifle")
	for j in 40: tick(true)
	ok(absf(down.recoil / up.recoil - 0.55) < 0.001 and absf(down.spread / up.spread - 0.6) < 0.001, "bipod: crouched and still, recoil x%.2f, spread x%.2f" % [down.recoil / up.recoil, down.spread / up.spread])
	ok(not leg.transform.is_equal_approx(y0), "bipod: its legs swing down"); p.net_state = 5; ok(is_equal_approx(ga._stats_for(p, &"rifle").recoil, up.recoil), "bipod: nothing while crouch-walking"); p.net_state = 0
	for j in 40: tick(true)
	ok(leg.transform.is_equal_approx(y0), "bipod: and fold away"); ga._clear(v)
func _checks() -> void:
	await _lamps()
	fit("homemade_laser"); var t0 := Time.get_ticks_msec(); var cuts := 0; var blinks := 0; var was := true; var since := t0; var longest := 0.0; var lit := 0; var n := 0; var next := 0.0; var dark := 0
	while Time.get_ticks_msec() - t0 < 32000:
		tick(true); await get_tree().process_frame; var b := beam(); var on: bool = not b.is_empty() and b.root.visible and b.Beam.visible; n += 1; lit += int(on)
		var lens: Material = null
		for m: MeshInstance3D in (v.get_meta(&"ga_laser").model as Node).find_children("*", "MeshInstance3D", true, false):
			for i in m.mesh.get_surface_count(): if m.get_surface_override_material(i) != null and m.mesh.surface_get_material(i) and m.mesh.surface_get_material(i).resource_name == "lens": lens = m.get_surface_override_material(i)
		if not on and lens is StandardMaterial3D and lens.albedo_color.v < 0.3: dark += 1
		if on != was:
			var now := Time.get_ticks_msec()
			if on: longest = maxf(longest, (now - since) / 1000.0); blinks += int(now - since < 700); cuts += int(now - since >= 900)
			since = now; was = on
	ok(blinks >= 25, "home-made: goes off and on %d times in 32 s" % blinks); ok(cuts >= 2 and longest < 1.4, "home-made: out for a second %d times (longest %.2f s)" % [cuts, longest]); ok(lit > n * 0.55, "home-made: lit %d%% of the time" % (100 * lit / n)); ok(dark >= (n - lit) * 0.95, "its lens is dark while it's out (%d of %d frames)" % [dark, n - lit])
	for a: String in ["laser_pointer", "green_laser", "rangefinder", "ir_laser"]:
		fit(a); var steady := true
		for j in 60: tick(); await get_tree().process_frame; steady = steady and (j < 12 or beam().root.visible and beam().Beam.visible)
		var b := beam(); ok(steady and b.Dot.visible, a + ": steady, with its dot"); var to: Vector3 = p.aim_origin() + p.aim_direction() * 13.8
		ok(b.Dot.global_position.distance_to(to) < 0.1, a + ": the dot is on the wall you aim at (%.3f m off)" % b.Dot.global_position.distance_to(to)); ok(b.label.visible == (a == "rangefinder") and (a != "rangefinder" or b.label.text == "14 m"), a + ": number %s" % (b.label.text if b.label.visible else "none"))
	fit("laser_pointer"); var worst := 0.0
	for j in 240:
		pose(); tick(); await get_tree().process_frame
		if j > 100: worst = maxf(worst, off())
		if j % 30 == 0: print("idle ", j, " ", snappedf(off(), 0.01))
	ok(worst < 1.0, "held still: the dot is on the crosshair (%.2f degrees off at most)" % worst)
	for turn: Vector3 in [Vector3(0, 0.08, 0), Vector3(-0.08, 0, 0)]:
		pose(); v.rotation += turn; tick(); await get_tree().process_frame; pose(); v.rotation += turn; tick(); ok(absf(off() - rad_to_deg(0.08)) < 1.2, "gun turned %.1f degrees: the dot goes with it (%.1f)" % [rad_to_deg(0.08), off()])
	for j in 5: pose(); tick(); await get_tree().process_frame
	ok(off() < 1.0, "gun back: so is the dot (%.2f)" % off())
	for clip: String in ["fire", "reload", "draw"]:
		if clip == "draw": v.set_equipped(true)
		else: v.call("play_" + clip)
		p.rel = clip == "reload"; var far := 0.0; var frames := int(v._t / D) + 2
		for j in frames: pose(); tick(); await get_tree().process_frame; far = maxf(far, off())
		p.rel = false
		for j in 40: pose(); tick(); await get_tree().process_frame
		ok(far > 0.4 and off() < 1.2, "%s: the dot moves with the gun (%.1f degrees at most) and comes back (%.2f)" % [clip, far, off()])
	fit("laser_pointer"); ga._laser_on = false; tick(); ok(not beam().root.visible, "switched off: gone"); ga._laser_on = true; for j in 20: tick(); await get_tree().process_frame
	ok(beam().Beam.visible, "switched on: back"); v._model.visible = false; tick(); print("host ", v.is_visible_in_tree(), " ", ga._beam_said, " ", beam().root.visible); ok(beam().root.visible and beam().Dot.visible and not beam().Beam.visible, "gun hidden by a scope: the dot stays, no beam"); v.rotation += Vector3(0, 0.05, 0); tick(); ok(off() < 0.1, "and stays in the middle of it"); v._model.visible = true
	v.visible = false; tick(); ok(not beam().root.visible, "gun put away: nothing"); v.visible = true
	cam.rotation = Vector3(0.9, 1.9, 0); for j in 12: pose(); tick(); await get_tree().process_frame
	ok(beam().Beam.visible and not beam().Dot.visible, "aimed at the sky: beam, no dot"); cam.rotation = Vector3.ZERO
	p.is_local = false; fit("ir_laser"); ga._draw_beams(1.0); ok(not beam().root.visible, "someone else's infrared: not seen"); fit("green_laser"); ga._draw_beams(1.0); ok(beam().root.visible, "someone else's green: seen")

## FILM=1: held still, shooting, reloading and running with the pointer, then the home-made one at night.
func _film() -> void:
	vp.size = Vector2i(960, 600); var n := 0; var now := 500.0; cam.rotation = Vector3(-0.02, 0.06, 0); fit("laser_pointer")
	for j in 200: pose(); ga._draw_beams(now); now += D
	for part: Array in [["still", 40], ["fire", 60], ["reload", 72], ["home", 110]]:
		if part[0] == "home": fit("homemade_laser"); day(false)
		if part[0] == "reload": v.play_reload(); p.rel = true
		for j: int in part[1]:
			if part[0] == "fire" and j % 14 == 0 and j < 50: v.play_fire()
			for z in 2:
				pose()
				if part[0] == "still": v.rotation += Vector3(sin(n * 0.16) * 0.012, sin(n * 0.11) * 0.02, 0)
				now += D; ga._draw_beams(now)
			await get_tree().process_frame; await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_jpg("%s/%03d_%s.jpg" % [out, n, part[0]], 0.92); n += 1
		p.rel = false
