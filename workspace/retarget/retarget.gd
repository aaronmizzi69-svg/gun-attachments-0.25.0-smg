extends SceneTree
## OLD (0.25.0 only): the SMG is made with kit.gd since 0.27.0. DJMaesen "smg animated" -> the game's first-person arms (Base_Rifle) with Gun Attachments' SMG.
const SRC := "res://smg_src.glb"
const GAME := "res://Base_Rifle.glb"
const IDLE := "res://Rifle_Idle.glb"
const OURS := "res://ga_smg.glb"
const HAND_CFG := Vector3(0.0, -0.0489, 0.1886)   # ga_smg: top of the grip (its main.gd "hand")
const WRIST_FROM_WEB := Vector3(0.0, -0.025, 0.035)
const FINGERS := {"thumb1": "thumb_01", "thumb2": "thumb_02", "thumb3": "thumb_03", "point1": "f_index_01", "point2": "f_index_02", "point3": "f_index_03",
	"middle1": "f_middle_01", "middle2": "f_middle_02", "middle3": "f_middle_03", "ring1": "f_ring_01", "ring2": "f_ring_02", "ring3": "f_ring_03",
	"pink1": "f_pinky_01", "pink2": "f_pinky_02", "pink3": "f_pinky_03"}

# Where the left hand goes on our SMG (0.25). Source points are in its magazine's / gun's own space (cm),
# ours in ga_smg.glb's (m). The hands keep their real size (hs), so they close on our smaller magazine.
const MAG_AT_SRC := Vector3(1.6, -7.2, 3.46)          # the magazine's front left edge, at palm height
const MAG_AT := Vector3(-0.0112, -0.163, 0.170)       # ours: the part showing under the grip
const RACK_AT := Vector3(-0.020, 0.026, 0.125)        # ours: the top left edge of the receiver, in view (its own
                                                      # handle under the rear sight would be behind the camera)
const RACK_PULL := 0.7                                # share of the source's pull along the gun
const RACK_T := [2.07, 5.9]                           # source: the hand has the bolt handle, not pulled yet (reload,
                                                      # draw: held overhand there, so further out from the gun)
const RACK_OUT := [Vector3.ZERO, Vector3(-0.018, 0.004, 0.0)]
const MIX_MAG := [0.35, 0.75, 1.72, 2.05]             # source seconds: hand to magazine, holds it, leaves it
const MIX_RACK := [[1.72, 2.05, 2.45, 2.75], [5.55, 5.95, 6.42, 6.75]]
const ELBOW_OUT := Vector3(0.05, -0.05, 0.0)          # metres, first-person space (+x is the player's left)
const WRIST_MAX := deg_to_rad(180.0)                 # how far the left wrist turns from the idle grip (the game's own
                                                      # reload goes this far); the forearm takes what is over
const UPPER_TWIST := 0.35                             # and the upper arm this share of that

var hs_ := 0.0                                        # hand scale: source cm -> our model's metres
var rack_src: Array[Vector3] = []
var ana := {}                                         # left hand: "hand" / finger -> Basis (source bone -> ours)
var src: Node3D; var sap: AnimationPlayer; var ss: Skeleton3D; var smg: Node3D; var smag: Node3D
var game: Node3D; var ts: Skeleton3D; var gk: Skeleton3D; var main_i := -1
var ours: Node3D; var our_mag: Node3D
var idle_g := {}        # target bone -> idle global (skeleton space)
var idle_l := {}        # target bone -> idle local
var main0: Transform3D; var main_parent_inv: Transform3D
var m_fit: Transform3D
var Q := Basis(Vector3.UP, PI)
var c := 0.0; var o := Vector3.ZERO
var s0 := {}            # source idle values
var corr := {}          # "L"/"R" -> Basis
var l_fix := Vector3.ZERO  # model space: the game's idle left hand minus the source's, mapped

func _load(p: String) -> Node3D:
	var doc := GLTFDocument.new(); var st := GLTFState.new()
	if doc.append_from_file(p, st) != OK: push_error("load " + p)
	return doc.generate_scene(st) as Node3D

func _big_skel(n: Node) -> Skeleton3D:
	for s in n.find_children("*", "Skeleton3D", true, false):
		if (s as Skeleton3D).get_bone_count() > 20: return s
	return null

func sb(name: String) -> int:
	for i in ss.get_bone_count():
		if ss.get_bone_name(i).begins_with(name + "_"): return i
	return -1

func sglob(i: int) -> Transform3D:
	return ss.global_transform * ss.get_bone_global_pose(i)

func _initialize() -> void:
	src = _load(SRC); root.add_child(src)
	game = _load(GAME); root.add_child(game)
	var idle := _load(IDLE)
	ours = _load(OURS)
	await process_frame
	sap = src.find_child("AnimationPlayer", true, false) as AnimationPlayer
	ss = _big_skel(src)
	smg = src.find_child("smg", true, false) as Node3D
	smag = src.find_child("mag", true, false) as Node3D
	ts = _big_skel(game)
	for s in game.find_children("*", "Skeleton3D", true, false):
		if (s as Skeleton3D).get_bone_count() < 20: gk = s
	main_i = gk.find_bone("Main")
	# the game's idle pose
	var iap := idle.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var an := _remap(iap.get_animation(iap.get_animation_list()[0]))
	var gap := AnimationPlayer.new(); game.add_child(gap); gap.root_node = gap.get_path_to(game)
	var lib := AnimationLibrary.new(); lib.add_animation("idle", an); gap.add_animation_library("", lib)
	gap.play("idle"); gap.seek(0.0, true); gap.advance(0)
	for i in ts.get_bone_count():
		idle_g[i] = ts.get_bone_global_pose(i)
		idle_l[i] = ts.get_bone_pose(i)
	main0 = gk.global_transform * gk.get_bone_global_pose(main_i)
	var mp := gk.get_bone_parent(main_i)
	main_parent_inv = (gk.global_transform * (gk.get_bone_global_pose(mp) if mp >= 0 else Transform3D())).affine_inverse()
	var gun_idle_l := {}
	for i in gk.get_bone_count(): gun_idle_l[i] = gk.get_bone_pose(i)
	gap.stop(); gap.queue_free()
	await process_frame
	for i in ts.get_bone_count(): _set_local(ts, i, idle_l[i])
	for i in gk.get_bone_count(): _set_local(gk, i, gun_idle_l[i])
	# Gun Attachments' first-person fit of ga_smg on the rifle's Main bone (mod_gun.gd _fit_fp)
	m_fit = _ga_fit()
	for m in game.find_children("*", "MeshInstance3D", true, false):
		if not String(m.name).to_lower().contains("arm"): (m as MeshInstance3D).visible = false
	var mount := BoneAttachment3D.new(); gk.add_child(mount); mount.bone_name = "Main"
	ours.transform = m_fit; mount.add_child(ours)
	our_mag = ours.find_child("Magazine", true, false) as Node3D
	# the source's idle (t = 0)
	sap.play("allanims"); _seek(0.0)
	var sbox := _box(smg)
	var len_src := sbox.size.z
	var len_ours := _box(ours).size.z / m_fit.basis.get_scale().z if false else 0.5257
	c = len_ours / len_src
	var sg0 := smg.global_transform
	var rw0 := sg0.affine_inverse() * sglob(sb("R_wrist")).origin
	o = (HAND_CFG + WRIST_FROM_WEB) - c * (Q * rw0)
	s0 = _src_state()
	for side in ["L", "R"]:
		var hs: Transform3D = s0[side + "_hand"]
		var mapped := (main0 * m_fit).basis.orthonormalized() * Q * (sg0.affine_inverse() * hs).basis.orthonormalized()
		corr[side] = mapped.inverse() * (idle_g[ts.find_bone("hand_" + side)] as Transform3D).basis.orthonormalized()
	var lrel0 := sg0.affine_inverse() * (s0.L_hand as Transform3D)
	var game_l := (main0 * m_fit).affine_inverse() * (idle_g[ts.find_bone("hand_L")] as Transform3D).origin
	l_fix = game_l - (c * (Q * lrel0.origin) + o)
	_anatomy()
	print("left hand: game idle grip vs mapped source differ by %s m" % l_fix)
	print("SMG trial: src len %.1f cm, ours %.3f m, c %.5f, fit %s" % [len_src, len_ours, c, m_fit])
	if OS.get_environment("DIAG") != "": _diag(); quit(); return
	await _render_all()
	quit()

## How far the left hand is short of where the source has it (arm fully stretched), and frame steps.
func _diag() -> void:
	var hb := ts.find_bone("hand_L"); var prev := Vector3.ZERO
	var t := 0.0
	while t <= 6.95:
		var p := _pose(t); var h: Transform3D = p.bones[hb]
		print("D %.3f short %.3f mag %.3f step %.3f rot %.0f" % [t, p.short, (p.mag as Transform3D).origin.length(), h.origin.distance_to(prev), rad_to_deg(((p.mag as Transform3D).basis.get_rotation_quaternion()).get_angle())])
		prev = h.origin; t += 1.0 / 30.0

## The game's clip files have no mesh, so their bones load as plain nodes: point the tracks at the skeleton.
func _remap(src_an: Animation) -> Animation:
	var an := src_an.duplicate(true) as Animation
	for k in an.get_track_count():
		var p := str(an.track_get_path(k))
		if p.contains(":"): continue
		var parts := p.split("/")
		an.track_set_path(k, NodePath("%s/Skeleton3D:%s" % [parts[0], parts[parts.size() - 1]]))
	return an


func _box(n: Node3D) -> AABB:
	var box := AABB(); var first := true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var xf := n.global_transform.affine_inverse() * mi.global_transform
		var b := xf * mi.get_aabb()
		box = b if first else box.merge(b); first = false
	return box

func _ga_fit() -> Transform3D:
	var bone_inv := main0.affine_inverse()
	var box := AABB(); var have := false
	for node in game.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if String(mi.name).to_lower().contains("arm") or mi.skin == null: continue
		for i in mi.skin.get_bind_count():
			if String(mi.skin.get_bind_name(i)) == "Main" or mi.skin.get_bind_bone(i) == main_i:
				var to_bone := mi.skin.get_bind_pose(i)
				var a := mi.mesh.get_aabb()
				for k in 8:
					var pt := to_bone * a.get_endpoint(k)
					if have: box = box.expand(pt)
					else: box = AABB(pt, Vector3.ZERO); have = true
				break
	var base_len := box.size.x
	var fs := gk.find_bone("FrontSight")
	var front := bone_inv * (gk.global_transform * gk.get_bone_global_pose(fs)).origin
	var muzzle := Vector3(box.end.x, front.y - 0.045, front.z)
	var s := base_len / 0.85
	var fwd := Vector3.RIGHT; var up := Vector3.UP
	var basis := Basis(up.cross(-fwd), up, -fwd).scaled(Vector3.ONE * s)
	var grip_back := 0.5 / 0.85 * base_len
	var target := muzzle - fwd * grip_back + up * HAND_CFG.y * s
	print("rifle measured %.3f long (GA logged 0.830), scale %.3f" % [base_len, s])
	return Transform3D(basis, target - basis * HAND_CFG)

func _seek(t: float) -> void:
	sap.seek(t, true); sap.advance(0)

func _src_state() -> Dictionary:
	var bolt := src.find_child("bolt", true, false) as Node3D
	var d := {"gun": smg.global_transform, "mag": smag.global_transform,
		"bolt_z": 6.687 - (smg.global_transform.affine_inverse() * bolt.global_transform).origin.z}
	for side in ["L", "R"]:
		d[side + "_hand"] = sglob(sb(side + "_wrist"))
		d[side + "_elbow"] = sglob(sb(side + "_elbow")).origin
		for f in FINGERS: d[side + "_" + f] = sglob(sb(side + "_" + f))
	return d

func _set_local(sk: Skeleton3D, i: int, t: Transform3D) -> void:
	sk.set_bone_pose_position(i, t.origin)
	sk.set_bone_pose_rotation(i, t.basis.get_rotation_quaternion())
	sk.set_bone_pose_scale(i, t.basis.get_scale())

## Bone frames from the hands' shape, so a source bone's turn lands on ours whatever the rigs' axes are.
func _frame(dir: Vector3, side_v: Vector3) -> Basis:
	var x := dir.normalized()
	var z := (side_v - x * side_v.dot(x)).normalized()
	return Basis(x, z.cross(x), z)

func _anatomy() -> void:
	var sp := func(n: String) -> Transform3D: return sglob(sb("L_" + n))
	var tp := func(n: String) -> Transform3D: return idle_g[ts.find_bone(n + "_L")]
	var s_side: Vector3 = sp.call("pink1").origin - sp.call("point1").origin
	var t_side: Vector3 = tp.call("f_pinky_01").origin - tp.call("f_index_01").origin
	var s_hand := _frame(sp.call("middle1").origin - sp.call("wrist").origin, s_side)
	var t_hand := _frame(tp.call("f_middle_01").origin - tp.call("hand").origin, t_side)
	ana["hand"] = sp.call("wrist").basis.orthonormalized().inverse() * s_hand * t_hand.inverse() * tp.call("hand").basis.orthonormalized()
	for f: String in FINGERS:
		var k := int(f.right(1)); var stem := f.left(-1)
		var tn := String(FINGERS[f]); var tstem := tn.left(-1)
		var sd: Vector3 = sp.call(stem + str(k + 1) if k < 3 else stem).origin - sp.call(f).origin
		var tb: Basis = tp.call(tn).basis.orthonormalized()
		var td: Vector3
		if k < 3: td = tp.call(tstem + str(k + 1)).origin - tp.call(tn).origin
		else: td = tb * (tp.call(tstem + "2").basis.orthonormalized().inverse() * (tp.call(tn).origin - tp.call(tstem + "2").origin))
		var su := s_hand.y if stem == "thumb" else s_side
		var tu := t_hand.y if stem == "thumb" else t_side
		ana[f] = sp.call(f).basis.orthonormalized().inverse() * _frame(sd, su) * _frame(td, tu).inverse() * tb
	hs_ = tp.call("hand").origin.distance_to(tp.call("f_middle_01").origin) / sp.call("wrist").origin.distance_to(sp.call("middle1").origin) / m_fit.basis.get_scale().x
	for rt: float in RACK_T:
		_seek(rt)
		rack_src.append(smg.global_transform.affine_inverse() * ((sglob(sb("L_point2")).origin + sglob(sb("L_thumb3")).origin) * 0.5))
	print("hand scale %.5f, source hand on the bolt at %s" % [hs_, rack_src])
	_seek(0.0)

func _ramp(t: float, m: Array) -> float:
	return smoothstep(m[0], m[1], t) * (1.0 - smoothstep(m[2], m[3], t))

## The target pose for source time t: bone -> global (skeleton space), plus the gun and magazine.
func _pose(t: float) -> Dictionary:
	_seek(t)
	var s := _src_state()
	var sg: Transform3D = s.gun; var sg0: Transform3D = s0.gun
	var R := sg.basis.orthonormalized() * sg0.basis.orthonormalized().inverse()
	var ps0: Vector3 = (s0.R_hand as Transform3D).origin
	var ps := sg * (sg0.affine_inverse() * ps0)
	var p0 := main0 * m_fit * HAND_CFG
	var main := Transform3D(Basis(), p0 + 0.01 * (ps - ps0)) * Transform3D(R, Vector3.ZERO) * Transform3D(Basis(), -p0) * main0
	var gun_cam := main * m_fit
	# magazine: the source's magazine path, in our model's space
	var af := Transform3D(Q.scaled(Vector3.ONE * c), o)
	var mx: Transform3D = sg.affine_inverse() * (s.mag as Transform3D)
	var mx0: Transform3D = sg0.affine_inverse() * (s0.mag as Transform3D)
	var mag := af * mx * mx0.affine_inverse() * af.affine_inverse()
	var w_mag := _ramp(t, MIX_MAG)
	var w_rack := _ramp(t, MIX_RACK[0]) + _ramp(t, MIX_RACK[1])
	var w_ana := clampf(w_mag + w_rack, 0.0, 1.0)     # 0 on the game's own grip
	var out := {}
	var hands := {}
	var short := 0.0
	for side in ["L", "R"]:
		var hb := ts.find_bone("hand_" + side)
		var h0: Transform3D = idle_g[hb]
		var ht: Transform3D
		if side == "R":
			ht = main * main0.affine_inverse() * h0
		else:
			var rel := sg.affine_inverse() * (s.L_hand as Transform3D)
			var rel0: Transform3D = (s0.gun as Transform3D).affine_inverse() * (s0.L_hand as Transform3D)
			# anchored on the game's own idle grip, fading to the source's path as the hand moves off (2 -> 12 cm)
			var fade := clampf(1.0 - (rel.origin.distance_to(rel0.origin) - 2.0) / 10.0, 0.0, 1.0)
			var pos_m := c * (Q * rel.origin) + o + l_fix * fade
			var pos := gun_cam * pos_m
			var rot := gun_cam.basis.orthonormalized() * Q * rel.basis.orthonormalized() * (corr["L"] as Basis)
			var rot_a := gun_cam.basis.orthonormalized() * Q * rel.basis.orthonormalized() * (ana["hand"] as Basis)
			rot = Basis(rot.get_rotation_quaternion().slerp(rot_a.get_rotation_quaternion(), w_ana))
			var on_mag := mag * (MAG_AT + hs_ * (Q * ((s.mag as Transform3D).affine_inverse() * (s.L_hand as Transform3D).origin - MAG_AT_SRC)))
			var bolt_z := (s.bolt_z as float) * (1.0 - RACK_PULL)
			var rk := 1 if t > 4.0 else 0
			var on_rack: Vector3 = RACK_AT + RACK_OUT[rk] + hs_ * (Q * (rel.origin + Vector3(0, 0, bolt_z) - rack_src[rk]))
			pos_m = pos_m * (1.0 - w_ana) + on_mag * w_mag + on_rack * w_rack
			pos = gun_cam * pos_m
			ht = Transform3D(rot, pos)
		# two-bone IK from the game's shoulder
		var ub := ts.find_bone("upper_arm_" + side); var fb := ts.find_bone("forearm_" + side)
		var A: Vector3 = (idle_g[ub] as Transform3D).origin
		var F0: Vector3 = (idle_g[fb] as Transform3D).origin
		var a := A.distance_to(F0); var b := F0.distance_to(h0.origin)
		var to := ht.origin - A
		var d := clampf(to.length(), absf(a - b) + 0.001, (a + b) * 0.999)
		var dir := to.normalized()
		var hpos := A + dir * d
		var pole: Vector3 = F0 + 0.01 * ((s[side + "_elbow"] as Vector3) - (s0[side + "_elbow"] as Vector3))
		if side == "L" and w_ana > 0.0:
			# on the magazine / bolt the elbow falls in line behind the hand, a little low and out
			var palm: Vector3 = h0.basis.orthonormalized().inverse() * ((idle_g[ts.find_bone("palm_02_L")] as Transform3D).origin - h0.origin).normalized()
			var behind: Vector3 = hpos - (ht.basis.orthonormalized() * palm) * b + ELBOW_OUT
			pole = pole.lerp(behind, w_ana)
		var cos_a := (a * a + d * d - b * b) / (2.0 * a * d)
		var n := dir.cross(pole - A)
		var perp := n.cross(dir).normalized()
		var E := A + dir * a * cos_a + perp * a * sqrt(maxf(0.0, 1.0 - cos_a * cos_a))
		var u0: Transform3D = idle_g[ub]; var f0: Transform3D = idle_g[fb]
		out[ub] = Transform3D(Basis(Quaternion((F0 - A).normalized(), (E - A).normalized())) * u0.basis, A)
		# 0.25: the forearm's swing starts from where the upper arm's swing has already taken it
		var up_q := Basis(Quaternion((F0 - A).normalized(), (E - A).normalized()))
		out[fb] = Transform3D(Basis(Quaternion((up_q * (h0.origin - F0)).normalized(), (hpos - E).normalized())) * up_q * f0.basis, E)
		out[hb] = Transform3D(ht.basis, hpos)
		if side == "L":
			var fore: Basis = (out[fb] as Transform3D).basis
			var hand_swung := fore * f0.basis.inverse() * h0.basis
			var q := (ht.basis.orthonormalized() * hand_swung.orthonormalized().inverse()).get_rotation_quaternion()
			var ax := (hpos - E).normalized()
			var over := maxf(0.0, wrapf(2.0 * atan2(Vector3(q.x, q.y, q.z).dot(ax), q.w), -PI / 3.0, PI * 5.0 / 3.0) - WRIST_MAX)
			out[fb] = Transform3D(Basis(ax, over) * fore, E)
			out[ub] = Transform3D(Basis((E - A).normalized(), over * UPPER_TWIST) * (out[ub] as Transform3D).basis, A)
		hands[side] = out[hb]
		if side == "L": short = hpos.distance_to(ht.origin)
		# fingers: the source's change from its idle grip, on the game's idle grip
		var hs: Basis = (s[side + "_hand"] as Transform3D).basis.orthonormalized()
		var hs0: Basis = (s0[side + "_hand"] as Transform3D).basis.orthonormalized()
		var cb: Basis = corr[side]
		for f in FINGERS:
			var tb := ts.find_bone(String(FINGERS[f]) + "_" + side)
			if tb < 0: continue
			var fs: Basis = hs.inverse() * (s[side + "_" + f] as Transform3D).basis.orthonormalized()
			var fs0: Basis = hs0.inverse() * (s0[side + "_" + f] as Transform3D).basis.orthonormalized()
			var delta := fs * fs0.inverse()
			var ft0: Basis = h0.basis.orthonormalized().inverse() * (idle_g[tb] as Transform3D).basis.orthonormalized()
			var ft := cb.inverse() * delta * cb * ft0
			if side == "L" and w_ana > 0.0:
				var fa: Basis = (ana["hand"] as Basis).inverse() * fs * (ana[f] as Basis)
				ft = Basis(ft.get_rotation_quaternion().slerp(fa.get_rotation_quaternion(), w_ana))
			out[tb] = Transform3D(ht.basis.orthonormalized() * ft, Vector3.INF)   # position: from its parent
	return {"bones": out, "main": main, "mag": mag, "short": short}

func _apply(p: Dictionary) -> void:
	var bones: Dictionary = p.bones
	var glob := {}
	for i in ts.get_bone_count(): _place(i, bones, glob)
	for i in ts.get_bone_count():
		var par := ts.get_bone_parent(i)
		var pg: Transform3D = glob[par] if par >= 0 else Transform3D()
		_set_local(ts, i, pg.affine_inverse() * (glob[i] as Transform3D))
	_set_local(gk, main_i, main_parent_inv * (p.main as Transform3D))
	if our_mag: our_mag.transform = p.mag

func _place(i: int, bones: Dictionary, glob: Dictionary) -> Transform3D:
	if glob.has(i): return glob[i]
	var par := ts.get_bone_parent(i)
	var pg: Transform3D = _place(par, bones, glob) if par >= 0 else Transform3D()
	var g: Transform3D
	if bones.has(i):
		g = bones[i]
		if g.origin == Vector3.INF: g.origin = (pg * (idle_l[i] as Transform3D)).origin
	else:
		g = pg * (idle_l[i] as Transform3D)
	glob[i] = g
	return g

# ---- previews ------------------------------------------------------------------------------------
func _vp(scene: Node3D, cam_xf: Transform3D, fov: float, near: float) -> SubViewport:
	var vp := SubViewport.new(); vp.size = Vector2i(640, 400); vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	scene.get_parent().remove_child(scene); vp.add_child(scene)
	var cam := Camera3D.new(); cam.transform = cam_xf; cam.fov = fov; cam.near = near; vp.add_child(cam); cam.current = true
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, 150, 0); sun.light_energy = 1.1; vp.add_child(sun)
	var env := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.32, 0.34, 0.37)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.75, 0.75, 0.78); e.ambient_light_energy = 0.7
	env.environment = e; vp.add_child(env)
	return vp

func _render_all() -> void:
	var cam_b := ts.find_bone("camera")
	var cam_pos: Vector3 = (idle_g[cam_b] as Transform3D).origin
	var vt := _vp(game, Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.08, 0)), 75.0, 0.01)
	var vs := _vp(src, Transform3D(Basis(Vector3.UP, PI), Vector3(0, 12, -48)), 62.0, 1.0)
	var shots := [["fire", 0.0], ["fire", 0.07], ["fire", 0.13], ["reload", 0.5], ["reload", 0.8], ["reload", 1.0], ["reload", 1.2], ["reload", 1.5], ["reload", 1.8], ["reload", 2.25], ["draw", 5.5], ["draw", 5.8], ["draw", 6.2], ["idle", 6.9]]
	if OS.get_environment("SEQ") != "":
		shots = []
		for r in 3:
			for i in 9: shots.append(["fire", i / 30.0])
		var t := 0.3
		while t < 2.9: shots.append(["reload", t]); t += 1.0 / 15.0
		t = 5.0
		while t < 6.95: shots.append(["draw", t]); t += 1.0 / 15.0
	if OS.get_environment("TIMES") != "":
		shots = []
		for v in OS.get_environment("TIMES").split(","): shots.append(["t", float(v)])
	if OS.get_environment("DEBUG") != "":
		shots = [["idle", 0.0], ["reload", 1.2]]
		var look_t := Vector3(0, -0.15, 0.3)
		var e1 := Vector3(1.3, 0.35, -0.2)
		var cam_t := vt.get_child(1) as Camera3D
		cam_t.transform = Transform3D(Basis.looking_at(look_t - e1, Vector3.UP), e1)
		var cam_s := vs.get_child(1) as Camera3D
		var lk := Vector3(0, -5, 0); var e2 := Vector3(130, 35, -40)
		cam_s.transform = Transform3D(Basis.looking_at(lk - e2, Vector3.UP), e2)
		cam_s.far = 5000
	if OS.get_environment("SIDE") != "":   # both guns from their left, close up
		for q in [[vt, Vector3(-0.15, -0.08, 0.42), 1.0], [vs, Vector3(0, -8, 0), 100.0]]:
			var cam_q: Camera3D
			for ch in (q[0] as Node).get_children(): if ch is Camera3D: cam_q = ch
			var at: Vector3 = q[1]
			var from: Vector3 = at + Vector3(0.75, 0.1, 0.1) * float(q[2])
			cam_q.transform = Transform3D(Basis.looking_at(at - from, Vector3.UP), from); cam_q.fov = 50; cam_q.far = 5000
	var k := 0
	for sh in shots:
		var p := _pose(float(sh[1]))
		if OS.get_environment("NOAPPLY") == "": _apply(p)
		for f in (1 if OS.get_environment("SEQ") != "" else 3): await process_frame
		await RenderingServer.frame_post_draw
		var a := vt.get_texture().get_image(); var b := vs.get_texture().get_image()
		var img := Image.create(1280, 400, false, a.get_format())
		img.blit_rect(b, Rect2i(0, 0, 640, 400), Vector2i(0, 0)); img.blit_rect(a, Rect2i(0, 0, 640, 400), Vector2i(640, 0))
		img.save_png("res://%s/%s%03d_%s_%.2f.png" % ["seq" if OS.get_environment("SEQ") != "" else "out", "dbg_" if OS.get_environment("DEBUG") != "" else "", k, sh[0], sh[1]])
		k += 1
	print("rendered ", k)
	print("cam bone ", idle_g[cam_b], " main0 ", main0)
