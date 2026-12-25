extends Node3D
## 0.26.0: the LMG's, AR-15's and DKS-501's real scripts, and the game's rifle's clips, on the stand-in view.
## OUT=dir saves frames as <gun>_0000.png.
const Own := preload("res://mods/gun_attachments/guns/own_clips.gd")
class Hand extends Node:
	var _aiming := false; var b := 0.0
	func aim_blend() -> float: return b
var ok_n := 0; var bad := 0; var vp: SubViewport; var hold: Node3D
func ok(c: bool, w: String) -> void:
	if c: ok_n += 1; print("ok    ", w)
	else: bad += 1; print("FAIL  ", w)
func snap(gun: String, k: int) -> void:
	if OS.get_environment("OUT") == "": return
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png("%s/%s_%04d.png" % [OS.get_environment("OUT"), gun, k])
func _ready() -> void:
	vp = SubViewport.new(); vp.size = Vector2i(960, 600); vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp)
	var p := (load("res://player.gd") as Script).new() as Node3D; vp.add_child(p); p.add_to_group(&"player")
	var cam := Camera3D.new(); cam.fov = 75; cam.near = 0.01; p.add_child(cam); cam.current = true
	hold = Node3D.new(); hold.rotation.y = PI; hold.position.y = -0.08; cam.add_child(hold)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, -30, 0); vp.add_child(sun)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.32, 0.34, 0.37); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.7; we.environment = e; vp.add_child(we)
	var rv := RifleViewmodel.new(); hold.add_child(rv); rv.visible = false; p.rifle_view = rv
	var stock: Animation = rv._anim.get_animation("Rifle_Reload2")
	for g: Array in [["lmg", "lmg", &"lmg", 0.8], ["ar15", "ar15", &"ar15", 0.0], ["sniper_rifle", "sniper_rifle", &"sniper_rifle", 0.0], ["rifle", "", &"rifle", 0.0]]:
		if OS.get_environment("GUN") in ["", g[0]]: await _gun(g, p, rv, stock)
	print("RESULT %d ok, %d failed" % [ok_n, bad]); get_tree().quit(1 if bad else 0)

func _gun(g: Array, p: Node3D, rv: Node3D, stock: Animation) -> void:
	var name_: String = g[0]; print("--- ", name_); var gun: Node = null; var v: Node3D
	if name_ == "rifle":
		v = RifleViewmodel.new(); hold.add_child(v); p.rifle_view = v
		ok(not Own.install(v, "res://mods/gun_attachments/guns/rifle/rifle_clips.json", "Rifle", null, func(t: String) -> void: print(t), func(t: String) -> void: print("ERROR ", t)).is_empty(), "rifle: clips in")
	else:
		var sc := load("res://mods/gun_attachments/guns/%s/main.gd" % g[1]) as Script
		ok(sc != null and sc.can_instantiate(), name_ + ": main.gd loads")
		if sc == null or not sc.can_instantiate(): return
		gun = sc.new(); add_child(gun); gun.set_process(false)
		if name_ == "lmg": gun._mod_init(null, {"id": "lmg"}); gun._ensure_view()
		else:
			gun._mod_id = name_; gun._template = gun._load_model({"id": name_}, gun.MODEL_GLB); gun._view_script = gun._load_own(gun.VIEW_SCRIPT)
			gun._view = gun._create_view(p); gun._view_player = p
		v = gun._view
	ok(v != null and v.has_meta(&"ga_own_mag_clip"), name_ + ": own reload in place")
	if v == null: return
	_first(v)
	ok(v._anim.get_animation("Rifle_Reload2") != stock and rv._anim.get_animation("Rifle_Reload2") == stock, name_ + ": other views keep the game's reload")
	var long := 5.25 if name_ == "lmg" else rv.clip_length(&"reload") as float; var fr := ceili(long * 30.0) + 3
	ok(is_equal_approx(v.clip_length(&"reload"), long), name_ + ": reload %.2f s" % v.clip_length(&"reload"))
	ok(is_equal_approx(v.clip_length(&"draw"), g[3] if g[3] > 0.0 else rv.clip_length(&"draw")), name_ + ": draw %.2f s" % v.clip_length(&"draw"))
	v._tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; v.set_process(false)
	var arms := v._model.get_node("ArmsRig/Skeleton3D") as Skeleton3D; var gs: Skeleton3D = v.gun_skeleton()
	var hb := arms.find_bone("hand_L"); var hr := arms.find_bone("hand_R"); var mb := gs.find_bone("Main"); var mg := gs.find_bone("Magazine")
	var in_gun := func(b: int) -> Transform3D: return (gs.global_transform * gs.get_bone_global_pose(mb)).affine_inverse() * (arms.global_transform * arms.get_bone_global_pose(b))
	var fl: Dictionary = gun._mag_follow if gun != null and name_ != "lmg" else {}
	if gun != null and name_ != "lmg": ok(not fl.is_empty(), "%s: %d magazine part(s) follow" % [name_, (fl.get("parts", []) as Array).size()])
	# a stand-in optic, where main.gd puts one: a holder on the gun bone, the model in it
	var optic: Node3D = null; var lid: Node3D = null; var lid0 := Transform3D(); var opt0 := Transform3D(); var opened := 0.0; var apart := 0.0
	if name_ == "lmg":
		ok(not gun._cover.is_empty(), "lmg: feed cover found"); lid = gun._fp_model.find_child("Cover", true, false); lid0 = lid.transform
		optic = Node3D.new(); gun._fp_model.get_parent().add_child(optic); optic.position = gun._fp_model.transform * Vector3(0, 0.0403, 0.62)
		var om := MeshInstance3D.new(); om.mesh = BoxMesh.new(); (om.mesh as BoxMesh).size = Vector3(0.05, 0.03, 0.03); om.position.y = 0.015; optic.add_child(om)
		v.set_meta(&"ga_optic", {"model": om, "att": "test"}); opt0 = optic.transform
	p.held_item_id = g[2]; p.rel = false; if gun == null: v.set_equipped(true)
	var step := func() -> void:
		if gun != null: gun._drive_view(1.0 / 30.0)
		v._process(1.0 / 30.0); v._tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; v._tree.advance(1.0 / 30.0)
		if not fl.is_empty(): Own.tick(fl, v)
	var k := 0
	for i in 40: step.call(); await get_tree().process_frame; await snap(name_, k); k += 1
	var l0: Transform3D = in_gun.call(hb); var r0: Transform3D = in_gun.call(hr); var node: Node3D = null; var own0 := Transform3D()
	if name_ == "lmg": node = gun._mag_pivot
	elif not fl.is_empty(): node = fl.parts[0].node
	if node: own0 = node.transform
	ok(l0.origin.distance_to(Vector3(0.265, 0.112, -0.048)) < 0.02, name_ + ": left hand on the game's grip after the draw")
	p.rel = true; if gun == null: v.play_reload()
	var far := 0.0; var err := 0.0; var rmax := 0.0; var rest: Transform3D = gs.get_bone_global_pose(mb).affine_inverse() * gs.get_bone_global_pose(mg)
	var near := INF; var seen := 0; var stray := 0.0; var last := Vector3.INF; var jump := 0.0; var close := 0.0
	for i in fr:
		step.call(); await get_tree().process_frame
		if name_ == "lmg": gun._tick_mag(v)
		await snap(name_, k); k += 1
		var move: Transform3D = gs.get_bone_global_pose(mb).affine_inverse() * gs.get_bone_global_pose(mg) * rest.affine_inverse()
		far = maxf(far, (move * rest.origin).distance_to(rest.origin)); rmax = maxf(rmax, (in_gun.call(hr) as Transform3D).origin.distance_to(r0.origin))
		if node and v._busy:
			var at: Transform3D = node.get_parent().global_transform.affine_inverse() * gs.global_transform * gs.get_bone_global_pose(mb) * move * (gs.global_transform * gs.get_bone_global_pose(mb)).affine_inverse() * node.get_parent().global_transform * own0
			err = maxf(err, at.origin.distance_to(node.transform.origin) * node.get_parent().global_transform.basis.get_scale().x)
		if lid:
			opened = maxf(opened, rad_to_deg(lid.transform.basis.get_rotation_quaternion().get_angle()))
			var on_lid: Vector3 = gun._fp_model.transform * lid.transform * gun._fp_model.transform.affine_inverse() * opt0.origin
			apart = maxf(apart, on_lid.distance_to(optic.position))
		for c: Variant in fl.get("copies", []):
			if (c as Node3D).visible: seen += 1
	p.rel = false
	for i in 8:
		step.call(); await get_tree().process_frame; await snap(name_, k); k += 1
		for c: Variant in fl.get("copies", []): if (c as Node3D).visible: stray += 1
	ok(far > 0.1, "%s: the magazine bone leaves the gun (%.2f m)" % [name_, far])
	if node: ok(err < 0.002, "%s: the magazine's model goes with it (%.1f mm off)" % [name_, err * 1000]); ok(node.transform.is_equal_approx(own0), name_ + ": magazine back in the gun")
	if lid:
		ok(opened > 90.0, "lmg: the cover opens (%.0f deg)" % opened)
		ok(apart < 0.001, "lmg: a fitted optic goes with it (%.2f mm off)" % (apart * 1000))
		ok(lid.transform.is_equal_approx(lid0) and optic.transform.is_equal_approx(opt0), "lmg: cover and optic back in place")
		p.rel = true
		for i in 62: step.call(); await get_tree().process_frame
		var mid := rad_to_deg(lid.transform.basis.get_rotation_quaternion().get_angle()); p.held_item_id = &"rifle"; v._busy = false; p.rel = false; step.call()
		ok(mid > 60.0 and lid.transform.is_equal_approx(lid0) and optic.transform.is_equal_approx(opt0), "lmg: switched away mid-reload (cover at %.0f deg): shut again" % mid)
		p.held_item_id = &"lmg"; for i in 40: step.call(); await get_tree().process_frame
	if fl.has("copies"): ok(seen > 20 and stray == 0, "%s: second magazine shown for %d frames, never outside the reload" % [name_, seen])
	ok(rmax < 0.005, "%s: right hand stays on the grip (%.1f mm)" % [name_, rmax * 1000])
	ok((in_gun.call(hb) as Transform3D).origin.distance_to(l0.origin) < 0.01, name_ + ": left hand back")
	if name_ == "sniper_rifle": await _bolt(gun, p, v, step, snap, k)
	v.visible = false; if gun != null: gun.queue_free()

## 0.27.0: the DKS-501's bolt after a shot. The pose is a skeleton modifier, so it is read from what hangs on the bones.
func _bolt(gun: Node, p: Node3D, v: Node3D, step: Callable, snap_: Callable, k: int) -> void:
	ok(not gun._hand.is_empty(), "sniper: bolt worked by hand is set up")
	if gun._hand.is_empty(): return
	p.hand = Hand.new(); p.add_child(p.hand)
	var arms := v._model.get_node("ArmsRig/Skeleton3D") as Skeleton3D; var pin := {}
	for b in ["hand_R", "hand_L", "f_index_02_R", "thumb_03_R"]: var a := BoneAttachment3D.new(); arms.add_child(a); a.bone_name = b; pin[b] = a
	var part: Node3D = gun._hand.part.node; var own: Transform3D = part.transform; var model: Node3D = gun._fp_model
	var inm := func(n: Node3D) -> Vector3: return model.global_transform.affine_inverse() * n.global_position
	var knob0: Vector3 = model.global_transform.affine_inverse() * part.global_transform * (part as MeshInstance3D).mesh.get_aabb().get_center(); var sc: float = model.global_transform.basis.get_scale().x
	for i in 5: step.call(); await get_tree().process_frame
	var r0: Vector3 = inm.call(pin.hand_R); var l0: Vector3 = inm.call(pin.hand_L)
	for turn in ["hip", "aimed", "put away", "shot again"]:
		p.hand._aiming = turn == "aimed"; p.hand.b = 1.0 if turn == "aimed" else 0.0; p.held_item_id = &"sniper_rifle"
		for i in 30: step.call(); await get_tree().process_frame
		p.rounds -= 1; var back := 0.0; var away := 0.0; var gap := 0.0; var lgap := 0.0; var jump := 0.0; var last := Vector3.INF; var done := 0
		for i in 45:
			if turn == "put away" and i == 22: p.held_item_id = &"rifle"
			if turn == "shot again" and i == 22: p.rounds -= 1
			step.call(); await get_tree().process_frame
			if turn == "hip": await snap_.call("bolt", i)
			var knob: Vector3 = model.global_transform.affine_inverse() * part.global_transform * (part as MeshInstance3D).mesh.get_aabb().get_center()
			var r: Vector3 = inm.call(pin.hand_R); back = maxf(back, (knob - knob0).length() * sc); away = maxf(away, r.distance_to(r0) * sc); lgap = maxf(lgap, (inm.call(pin.hand_L) as Vector3).distance_to(l0) * sc)
			if (knob - knob0).length() * sc > 0.002: gap = maxf(gap, minf((inm.call(pin.f_index_02_R) as Vector3).distance_to(knob), (inm.call(pin.thumb_03_R) as Vector3).distance_to(knob)) * sc)
			if last != Vector3.INF: jump = maxf(jump, r.distance_to(last) * sc)
			last = r
			if away > 0.03 and done == 0 and r.distance_to(r0) * sc < 0.01 and i > 25: done = i
		if turn == "hip":
			ok(back > 0.06, "sniper: the bolt goes back %.1f cm after a shot" % (back * 100)); ok(gap < 0.055, "sniper: fingers with it all the way (joint within %.1f cm)" % (gap * 100))
			ok(done > 0 and done / 30.0 < 1.35, "sniper: hand back on the grip %.2f s after the shot (next shot: 1.35)" % (done / 30.0)); ok(lgap < 0.01, "sniper: left hand stays on the gun (%.1f mm)" % (lgap * 1000))
			ok(jump < 0.12, "sniper: no jumps (%.1f cm a frame at most)" % (jump * 100))
		elif turn == "aimed": ok(back < 0.001, "sniper: aimed in: the game's pose is left alone")
		elif turn == "put away": p.held_item_id = &"rifle"; ok(part.transform.is_equal_approx(own) and back > 0.01 and gun._hand.mods[0].amount == 0.0, "sniper: put away with the bolt back (%.1f cm): all in place again" % (back * 100))
		else:
			for i in 30: step.call(); await get_tree().process_frame
			ok(jump < 0.17 and part.transform.is_equal_approx(own), "sniper: shot again halfway: no jump (%.1f cm a frame), bolt home after" % (jump * 100))

## 0.28.0: this test is about each gun's first version; variety.gd plays them all
func _first(v: Node3D) -> void:
	var pk := v.get_node_or_null("ClipPicker")
	if pk == null: return
	pk.set_process(false)
	for c in pk.sets: pk._put(pk.sets[c], 0)
