extends Node3D
## The real mod_gun.gd, guns/smg/main.gd and its view script on a stand-in game view. OUT=dir saves frames.
const OwnTick := preload("res://mods/gun_attachments/guns/own_clips.gd")
var seen: Array = []
var ok_n := 0; var bad := 0; var frame := 0; var vp: SubViewport
func ok(c: bool, w: String) -> void:
	if c: ok_n += 1; print("ok    ", w)
	else: bad += 1; print("FAIL  ", w)
func snap() -> void:
	if OS.get_environment("OUT") == "": return
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png("%s/%04d.png" % [OS.get_environment("OUT"), frame]); frame += 1
func _ready() -> void:
	vp = SubViewport.new(); vp.size = Vector2i(960, 600); vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp)
	var p := (load("res://player.gd") as Script).new() as Node3D; vp.add_child(p); p.add_to_group(&"player")
	var cam := Camera3D.new(); cam.fov = 75; cam.near = 0.01; p.add_child(cam); cam.current = true
	var hold := Node3D.new(); hold.rotation.y = PI; hold.position.y = -0.08; cam.add_child(hold)
	var rv := RifleViewmodel.new(); hold.add_child(rv); rv.visible = false; p.rifle_view = rv
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, -30, 0); vp.add_child(sun)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.32, 0.34, 0.37); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.7; we.environment = e; vp.add_child(we)
	var other_lib: Animation = rv._anim.get_animation("Rifle_Reload2")
	var gun := (load("res://mods/gun_attachments/guns/smg/main.gd") as Script).new() as Node; add_child(gun); gun._mod_init(null, {"id": "smg"})
	gun.set_process(false)
	gun._ensure_view()
	var v: Node3D = gun._view
	var pk := v.get_node("ClipPicker"); pk.set_process(false)      # the first version; variety.gd plays them all
	for c in pk.sets: pk._put(pk.sets[c], 0)
	ok(v != null and gun._fp_model != null, "SMG view made and fitted")
	ok(gun._fp_model.position.distance_to(Vector3(0.2962, 0.1614, 0.0)) < 0.002, "the gun sits where the clips were made for")
	ok(v.has_meta(&"ga_own_mag_clip"), "own reload in place")
	ok(v._anim.get_animation("Rifle_Reload2") != other_lib and rv._anim.get_animation("Rifle_Reload2") == other_lib, "the rifle's own view keeps the game's reload")
	ok(is_equal_approx(v.clip_length(&"reload"), rv.clip_length(&"reload")), "reload as long as the game's (%.2f s)" % v.clip_length(&"reload"))
	ok(is_equal_approx(v.clip_length(&"draw"), 0.8), "draw 0.8 s")
	ok(v._anim.get_animation("Rifle_Fire2") == rv._anim.get_animation("Rifle_Fire2") and v._anim.get_animation("holster") == rv._anim.get_animation("holster"), "fire and holster untouched")
	v._tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var arms := v._model.get_node("ArmsRig/Skeleton3D") as Skeleton3D; var gs: Skeleton3D = v.gun_skeleton()
	var hb := arms.find_bone("hand_L"); var hr := arms.find_bone("hand_R"); var mb := gs.find_bone("Main")
	p.held_item_id = &"ga_smg"
	var in_gun := func(b: int) -> Transform3D: return (gs.global_transform * gs.get_bone_global_pose(mb)).affine_inverse() * (arms.global_transform * arms.get_bone_global_pose(b))
	v.set_process(false)     # everything runs on the test's own 30 steps a second, not on real time
	var step := func() -> void:
		gun._drive_view(1.0 / 30.0); v._process(1.0 / 30.0)
		v._tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; v._tree.advance(1.0 / 30.0)
	# 0.27.0: the bolt and its pull handle
	var bolt := gun._fp_model.find_child("Bolt", true, false) as Node3D; ok(bolt != null and not gun._bolt.is_empty(), "bolt found"); var b0 := bolt.transform
	var pull := [0.0, 0.0]      # how far back, how far the fingers are from the handle meanwhile
	var ib := arms.find_bone("f_index_02_L"); var tb := arms.find_bone("thumb_03_L"); var fp: Node3D = gun._fp_model; var sc: float = fp.transform.basis.get_scale().x
	var look := func() -> void:
		OwnTick.tick(gun._bolt, v); var d := (bolt.position - b0.origin).length() * sc; pull[0] = maxf(pull[0], d)
		if d > 0.01 * sc and v._busy:
			var knob: Vector3 = gs.global_transform * gs.get_bone_global_pose(mb) * fp.transform * (Vector3(-0.0175, 0.026, 0.266) + bolt.position - b0.origin)
			var mid: Vector3 = arms.global_transform * ((arms.get_bone_global_pose(ib).origin + arms.get_bone_global_pose(tb).origin) * 0.5); seen.append([d, mid.distance_to(knob)])
	for i in 45: step.call(); look.call(); await get_tree().process_frame; await snap()
	var worst := func() -> float:       # while it is going back or held there (after that it springs home without the hand)
		var top := 0.0; var w := 0.0
		for x: Array in seen: top = maxf(top, x[0])
		for x: Array in seen:
			if x[0] >= top * 0.98: w = maxf(w, x[1])
		return w
	ok(pull[0] > 0.025 and worst.call() < 0.02, "draw: the bolt goes back %.1f cm, fingers on its handle (%.1f cm off)" % [pull[0] * 100, worst.call() * 100]); ok(bolt.transform.is_equal_approx(b0), "draw: bolt home")
	pull[0] = 0.0; seen.clear()
	var idle_l: Transform3D = in_gun.call(hb); var idle_r: Transform3D = in_gun.call(hr)
	ok(idle_l.origin.distance_to(Vector3(0.265, 0.112, -0.048)) < 0.02, "after the draw the left hand is on the game's idle grip %s" % idle_l.origin)
	ok(v.ads.on, "smooth aiming in place over the new clips")
	ok(gun._mag_pivot.transform.is_equal_approx(gun._mag_base), "magazine in the gun")
	p.rel = true
	var far := 0.0; var slip := 0.0; var held := Transform3D(); var have := false; var rmax := 0.0
	for i in 66:
		step.call(); await get_tree().process_frame; await snap()
		look.call(); gun._tick_mag(v)    # the magazine for this very frame (it is placed before the arms move: one frame behind)
		var moved: Transform3D = gun._fp_model.transform * gun._mag_pivot.transform * gun._mag_base.affine_inverse() * gun._fp_model.transform.affine_inverse()
		var d := (gun._mag_pivot.position as Vector3).distance_to(gun._mag_base.origin); far = maxf(far, d)
		rmax = maxf(rmax, (in_gun.call(hr) as Transform3D).origin.distance_to(idle_r.origin))
		if d > 0.02:
			var rel: Transform3D = moved.affine_inverse() * (in_gun.call(hb) as Transform3D)
			if not have: held = rel; have = true
			slip = maxf(slip, rel.origin.distance_to(held.origin))

	p.rel = false
	ok(pull[0] > 0.025 and worst.call() < 0.02, "reload: the bolt goes back %.1f cm, fingers on its handle (%.1f cm off)" % [pull[0] * 100, worst.call() * 100])
	for i in 8: step.call(); await get_tree().process_frame; await snap()
	ok(far > 0.15, "the magazine leaves the gun (%.2f m)" % far)
	ok(slip < 0.012, "and stays in the left hand (slips %.1f mm)" % (slip * 1000))
	ok(rmax < 0.005, "right hand stays on the grip (%.1f mm)" % (rmax * 1000))
	ok(gun._mag_pivot.transform.is_equal_approx(gun._mag_base) and (in_gun.call(hb) as Transform3D).origin.distance_to(idle_l.origin) < 0.01, "magazine back, hand back")
	ok(bolt.transform.is_equal_approx(b0), "reload: bolt home")
	# anything odd: the game's clip stays
	var why: String = load("res://mods/gun_attachments/guns/own_clips.gd").install_clip(rv._anim, {&"draw": "Rifle_Draw2", &"holster": "Rifle_Draw2"}, &"draw", {"keys": 2, "bones": {}}, {"arms": "a", "gun": "b"})
	ok(why.contains("holster") and rv._anim.get_animation("Rifle_Draw2") == RifleViewmodel.shared.get_animation("Rifle_Draw2"), "a clip shared with holster is left alone: " + why)
	gun._cfg["clips"] = "nope.json"; var v2 := RifleViewmodel.new(); hold.add_child(v2); gun._install_clips(v2)
	ok(not v2.has_meta(&"ga_own_mag_clip") and v2._anim.get_animation("Rifle_Reload2") == other_lib, "clips file missing: the game's animations")
	print("RESULT %d ok, %d failed" % [ok_n, bad]); get_tree().quit(1 if bad else 0)
