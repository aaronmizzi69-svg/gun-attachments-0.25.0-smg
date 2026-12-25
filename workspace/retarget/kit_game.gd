extends SceneTree
## 0.28.0: reloads for the guns held with the game's PISTOL and SHOTGUN arms. No outside animation: the pistols keep the
## game's own magazine change (retimed) with the hand moved to our gun's magazine, then the hand works the slide, bolt
## or striker; the Sawn-Off is keyed here (breaks open, spent shells out, two new ones in, shut).
## Same hand rules as kit.gd: the spot between thumb and index is what is placed, on the part itself, measured on our own
## fingers; the arm is solved from the shoulder; half the wrist's turn goes to the forearm; starts and ends on the game's
## grip. check() measures them and bake() refuses if one is broken.
## godot --headless --path . -s kit_game.gd -- <gun> check | bake <out.json>
## xvfb-run -a godot --path . --rendering-driver opengl3 --audio-driver Dummy -s kit_game.gd -- <gun> sheet <n> <out.png> [side|fp|left]

var ARMS := {
	"pistol": {"base": "game/Base_Pistol.glb", "idle": "game/pistol_idle_loop.glb", "reload": "game/pistol_reload.glb", "muzzle": Vector3(-0.12483715, 0.027988687, 0.74006546), "held": 0.19, "hand_z": 0.035, "real": 0.19},
	"shotgun": {"base": "game/BaseShotgun.glb", "idle": "game/Shotgun_Idle.glb", "reload": "game/Shotgun_Reload.glb", "muzzle": Vector3(-0.133, -0.032, 0.91), "held": 0.647, "hand_z": 0.0, "real": 0.95}}
# all places in the gun model's own space, metres: x right, y up, z back. grab: where the fingers hold the magazine.
# rack: where they hold the slide / bolt / striker, pull: how far it goes back. turn: degrees the pulling hand is turned (about x, y, z of the gun)
const CARD := Vector3(-0.0506, -0.0111, 0.3340); const CARD_T := 0.46
const CARD_MARKS := [[0.0, 1.0], [0.345, 1.0], [0.3451, 0.0], [0.995, 0.0], [1.0, 1.0]]      # 0.46 s of 1.333
var GUNS := {
	"deagle": {"arms": "pistol", "hand": Vector3(0.0, -0.0415, 0.2361), "mag": ["Magazine", "Magazine_body"], "grab": Vector3(-0.012, -0.112, 0.205), "part": "Slide", "rack": Vector3(-0.006, 0.004, 0.212), "pull": 0.032, "turn": Vector3(0, 0, 0), "show": Vector3(0.09, 0.02, -0.03)},
	"machine_pistol": {"arms": "pistol", "hand": Vector3(0.0, -0.0416, 0.2280), "mag": ["Magazine"], "grab": Vector3(-0.012, -0.128, 0.148), "part": "Bolt", "rack": Vector3(-0.021, 0.005, 0.092), "pull": 0.040, "turn": Vector3(0, 0, 0), "show": Vector3(0.09, 0.0, -0.13)},
	"homemade_pistol": {"arms": "pistol", "hand": Vector3(0.0, -0.0240, 0.1820), "mag": ["Magazine"], "grab": Vector3(-0.012, -0.118, 0.152), "part": "Striker", "rack": Vector3(-0.004, 0.011, 0.212), "pull": 0.020, "turn": Vector3(0, 0, 0), "show": Vector3(0.09, 0.02, -0.03)},
	# 0.37.0
	"duty_pistol": {"arms": "pistol", "hand": Vector3(0.0055, -0.0290, 0.1960), "mag": ["Magazine"], "grab": Vector3(-0.010, -0.120, 0.172), "part": "Slide", "rack": Vector3(-0.004, 0.000, 0.165), "pull": 0.030, "turn": Vector3(0, 0, 0), "show": Vector3(0.09, 0.02, -0.03)},
	# 0.38.0: the spent cylinder comes out to the left, a loaded one goes in, then the left hand pulls the hammer back. aside: how far the cylinder clears the frame
	"navy_revolver": {"arms": "pistol", "hand": Vector3(0.0, -0.0360, 0.2560), "mag": ["Magazine_cylinder"], "aside": 0.045, "axis": Vector3(0.0, -0.0120, 0.1975), "grab": Vector3(-0.0185, -0.016, 0.200), "part": "None", "rack": Vector3(0.0, 0.0120, 0.2400), "pull": 0.018, "pivot": Vector3(0.0, -0.0318, 0.2341), "cock": 38.0, "by": 0.018, "turn": Vector3(0, 0, 0), "show": Vector3(0.07, 0.0, -0.05)},
	# 0.39.0: the cylinder swings out to the left on its crane, the empties drop out of the back, six new ones go in together, and it is pushed shut
	"magnum": {"arms": "pistol", "swing": true, "hand": Vector3(0.0, -0.0400, 0.2360), "mag": ["Magazine_rounds"], "part": "None", "pull": 0.0},
	# the game's own reload, shell by shell, and pump, with our pump under the hand. shift: how far along the barrel the hand has to go for ours
	"pump_shotgun": {"arms": "shotgun", "pump": true, "shift": Vector3(0.0, 0.0, 0.0), "hand": Vector3(0.0, -0.0220, 0.7800), "sit": Vector3(0.003, 0.012, 0.008)},
	"sawn_off": {"arms": "shotgun", "hand": Vector3(0.0, -0.0502, 0.4239)},
	# another way: tipped up so the spent shells slide out, and flicked shut with one hand
	"sawn_off_b": {"arms": "shotgun", "file": "sawn_off", "flick": true, "hand": Vector3(0.0, -0.0502, 0.4239)},
	# 0.30.0: with the two-shell card on (main.gd's shell holder): the two shells come off it. card: their middle, on the barrels
	"sawn_off_card": {"arms": "shotgun", "file": "sawn_off", "card": CARD, "marks": CARD_MARKS, "hand": Vector3(0.0, -0.0502, 0.4239)},
	"sawn_off_card_b": {"arms": "shotgun", "file": "sawn_off", "flick": true, "card": CARD, "marks": CARD_MARKS, "hand": Vector3(0.0, -0.0502, 0.4239)},
}
const FINGERS := ["thumb_01", "thumb_02", "thumb_03", "f_index_01", "f_index_02", "f_index_03", "f_middle_01", "f_middle_02", "f_middle_03", "f_ring_01", "f_ring_02", "f_ring_03", "f_pinky_01", "f_pinky_02", "f_pinky_03", "palm_01", "palm_02", "palm_03", "palm_04"]
const KEYS := 80
var name_ := ""; var G: Dictionary; var A: Dictionary
var game: Node3D; var ts: Skeleton3D; var gk: Skeleton3D; var ap: AnimationPlayer; var mb := -1; var fit: Transform3D; var sc := 1.0; var ours: Node3D; var length := 0.0
var idle_g := {}; var main_up: Transform3D
var pull_hand: Transform3D; var pull_f := {}      # the SMG's hand on its pull handle: on the gun bone, and its fingers
var load_f := {}; var load_hand: Transform3D      # the game's hand with a shell in it

func ld(p: String) -> Node3D:
	var d := GLTFDocument.new(); var s := GLTFState.new(); if d.append_from_file(p if p.begins_with("/") else "res://" + p, s) != OK: push_error("load " + p)
	return d.generate_scene(s)
func clip_of(p: String) -> Animation:
	var c := ld(p); var x := c.find_child("AnimationPlayer", true, false) as AnimationPlayer; var an := x.get_animation(x.get_animation_list()[0]).duplicate(true) as Animation
	for k in an.get_track_count():
		var q := str(an.track_get_path(k)); if q.contains(":"): continue
		var w := q.split("/"); an.track_set_path(k, NodePath("%s/Skeleton3D:%s" % [w[0], w[-1]]))
	c.free(); return an
func set_l(sk: Skeleton3D, i: int, t: Transform3D) -> void:
	sk.set_bone_pose_position(i, t.origin); sk.set_bone_pose_rotation(i, t.basis.get_rotation_quaternion()); sk.set_bone_pose_scale(i, t.basis.get_scale())
func seek(c: String, t: float) -> void: ap.play(c); ap.seek(t, true); ap.advance(0)
func main_now() -> Transform3D: return gk.global_transform * gk.get_bone_global_pose(mb)
func fingers() -> Dictionary:
	var d := {}; for f: String in FINGERS: d[f] = ts.get_bone_pose_rotation(ts.find_bone(f + "_L"))
	return d
func pinch() -> Vector3: return (ts.get_bone_global_pose(ts.find_bone("f_index_02_L")).origin + ts.get_bone_global_pose(ts.find_bone("thumb_03_L")).origin) * 0.5

func setup(g: String) -> void:
	name_ = g; G = GUNS[g]; A = ARMS[G.arms]
	# the SMG's baked pull, on the rifle's arms (the same arms)
	var rg := ld("Base_Rifle.glb"); root.add_child(rg); var rs: Skeleton3D; var rgk: Skeleton3D
	for s: Skeleton3D in rg.find_children("*", "Skeleton3D", true, false):
		if s.get_bone_count() < 20: rgk = s
		else: rs = s
	var js: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("/home/user/ga/gun_attachments/guns/smg/smg_clips.json")).clips.reload
	var bk: Array = js.bones["gun/ChargeHandle"].p; var best := 0; var far := 0.0
	for k in bk.size() / 3: var d := Vector3(bk[k * 3], bk[k * 3 + 1], bk[k * 3 + 2]).distance_to(Vector3(bk[0], bk[1], bk[2])); if d > far: far = d; best = k
	for key: String in js.bones:
		var q := key.split("/"); var sk := rs if q[0] == "arms" else rgk; var i := sk.find_bone(q[1]); var r: Array = js.bones[key].r; var p: Array = js.bones[key].p
		var a := 0 if r.size() == 4 else best * 4; var b := 0 if p.size() == 3 else best * 3
		sk.set_bone_pose_rotation(i, Quaternion(r[a], r[a + 1], r[a + 2], r[a + 3]).normalized()); sk.set_bone_pose_position(i, Vector3(p[b], p[b + 1], p[b + 2]))
	ts = rs; pull_hand = (rgk.global_transform * rgk.get_bone_global_pose(rgk.find_bone("Main"))).affine_inverse() * rs.get_bone_global_pose(rs.find_bone("hand_L")); pull_f = fingers(); rg.free()
	game = ld(A.base); root.add_child(game); await process_frame
	for s: Skeleton3D in game.find_children("*", "Skeleton3D", true, false):
		if s.get_bone_count() < 20: gk = s
		else: ts = s
	mb = gk.find_bone("Main"); ap = AnimationPlayer.new(); ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; game.add_child(ap); ap.root_node = ap.get_path_to(game); var lib := AnimationLibrary.new()
	lib.add_animation("idle", clip_of(A.idle)); lib.add_animation("reload", clip_of(A.reload)); ap.add_animation_library("", lib); length = ap.get_animation("reload").length
	if G.arms == "shotgun": seek("reload", 0.55); load_f = fingers(); load_hand = main_now().affine_inverse() * ts.get_bone_global_pose(ts.find_bone("hand_L"))
	seek("reload" if G.arms == "pistol" else "idle", 0.0)
	for i in ts.get_bone_count(): idle_g[i] = ts.get_bone_global_pose(i)
	var mp := gk.get_bone_parent(mb); main_up = gk.global_transform * (gk.get_bone_global_pose(mp) if mp >= 0 else Transform3D())
	# mod_gun.gd _fit_fp
	var box := AABB(); var have := false; seek("idle", 0.0); var mz := main_now().affine_inverse() * (A.muzzle as Vector3)
	for m: MeshInstance3D in game.find_children("*", "MeshInstance3D", true, false):
		if String(m.name).to_lower().contains("arm") or m.skin == null: continue
		for i in m.skin.get_bind_count():
			if m.skin.get_bind_bone(i) == mb or String(m.skin.get_bind_name(i)) == "Main":
				for k in 8: var pt := m.skin.get_bind_pose(i) * m.mesh.get_aabb().get_endpoint(k); box = box.expand(pt) if have else AABB(pt, Vector3.ZERO); have = true
				break
	sc = box.size.x / float(A.real); var b := Basis(Vector3.UP.cross(Vector3.LEFT), Vector3.UP, Vector3.LEFT).scaled(Vector3.ONE * sc); var hand: Vector3 = G.hand
	fit = Transform3D(b, mz - Vector3.RIGHT * (float(A.held) - float(A.hand_z)) * sc + Vector3.UP * hand.y * sc - b * (hand - (G.get("sit", Vector3.ZERO) as Vector3)))
	for m: MeshInstance3D in game.find_children("*", "MeshInstance3D", true, false): if m.name != &"ArmsMesh" and not (G.get("pump", false) and String(m.name).begins_with("BuckShot")): m.visible = false
	ours = ld(OS.get_environment("GLB") if OS.get_environment("GLB") != "" else "/home/user/ga/gun_attachments/guns/%s/%s.glb" % [G.get("file", g), G.get("file", g)])
	var mount := BoneAttachment3D.new(); gk.add_child(mount); mount.bone_name = "Main"; mount.add_child(ours); ours.transform = fit
	for m: MeshInstance3D in ours.find_children("Cartridges*", "MeshInstance3D", true, false): var copy := m.duplicate() as MeshInstance3D; m.get_parent().add_child(copy); copy.name = "Spent"

func ramp(t: float, a: float, b: float) -> float: return smoothstep(a, b, t)
func pulse(t: float, a: float, b: float, c: float, d: float) -> float: return smoothstep(a, b, t) * (1.0 - smoothstep(c, d, t))
func mix(a: Transform3D, b: Transform3D, w: float) -> Transform3D: return Transform3D(Basis(a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), w)), a.origin.lerp(b.origin, w))
func about(p: Vector3, r: Basis) -> Transform3D: return Transform3D(r, p - r * p)

## The arm from the shoulder to a hand put at H (skeleton space). base: this pose's own bones.
func arm(side: String, base: Dictionary, H: Transform3D, diag: Dictionary) -> void:
	var ub := ts.find_bone("upper_arm_" + side); var fb := ts.find_bone("forearm_" + side); var hb := ts.find_bone("hand_" + side)
	var u0: Transform3D = base[ub]; var f0: Transform3D = base[fb]; var h0: Transform3D = base[hb]; var S := u0.origin; var F0 := f0.origin
	var a := S.distance_to(F0); var b := F0.distance_to(h0.origin); var to := H.origin - S; var d := clampf(to.length(), absf(a - b) + 0.001, (a + b) * 0.999); var dir := to.normalized(); var hp := S + dir * d
	var pole := F0 + (hp - h0.origin) * 0.5 + Vector3(0, -0.04, 0) * minf(1.0, hp.distance_to(h0.origin) / 0.1)
	var ca := (a * a + d * d - b * b) / (2.0 * a * d); var E := S + dir * a * ca + dir.cross(pole - S).cross(dir).normalized() * a * sqrt(maxf(0.0, 1.0 - ca * ca))
	var uq := Basis(Quaternion((F0 - S).normalized(), (E - S).normalized())); var fore := Basis(Quaternion((uq * (h0.origin - F0)).normalized(), (hp - E).normalized())) * uq * f0.basis
	var swung := (fore * f0.basis.inverse() * h0.basis).orthonormalized(); var q := (H.basis.orthonormalized() * swung.inverse()).get_rotation_quaternion(); var ax := (hp - E).normalized()
	var tw := wrapf(2.0 * atan2(Vector3(q.x, q.y, q.z).dot(ax), q.w), -PI, PI)
	fore = Basis(ax, tw * 0.5) * fore; var upper := Basis((E - S).normalized(), tw * 0.15) * uq * u0.basis
	var bend := rad_to_deg((H.basis.orthonormalized() * (h0.basis.orthonormalized().inverse() * (idle_mid(side)))).angle_to(ax))
	base[ub] = Transform3D(upper, S); base[fb] = Transform3D(fore, E); base[hb] = Transform3D(H.basis.orthonormalized(), hp)
	diag["short_" + side] = hp.distance_to(H.origin); diag["twist_" + side] = absf(rad_to_deg(tw)) * 0.5; diag["bend_" + side] = bend
var _mid := {}
func idle_mid(side: String) -> Vector3:       # the hand's own forward (wrist to knuckles) in the pose it is asked for
	return cur_mid[side]
var cur_mid := {}

func read_pose() -> Dictionary:
	var d := {}; for i in ts.get_bone_count(): d[i] = ts.get_bone_global_pose(i)
	for s in ["L", "R"]: cur_mid[s] = ((d[ts.find_bone("palm_02_" + s)] as Transform3D).origin - (d[ts.find_bone("hand_" + s)] as Transform3D).origin).normalized()
	return d

## Puts the pose on the skeletons: moved arm bones from p.arms, everything else hangs on its parent as it did.
func write_pose(p: Dictionary) -> void:
	var loc := {}; for i in ts.get_bone_count(): loc[i] = ts.get_bone_pose(i)
	var gl := {}
	for i in ts.get_bone_count():
		var par := ts.get_bone_parent(i); var pg: Transform3D = gl[par] if par >= 0 else Transform3D(); var nm := ts.get_bone_name(i)
		var g: Transform3D = pg * (loc[i] as Transform3D)
		if nm.begins_with("upper_arm") or nm.begins_with("forearm") or nm.begins_with("hand_"): g = p.arms[i]
		elif p.f_w > 0.0 and nm.ends_with("_L") and FINGERS.has(nm.trim_suffix("_L")):
			var l: Transform3D = loc[i]; g = pg * Transform3D(Basis(l.basis.get_rotation_quaternion().slerp(p.f[nm.trim_suffix("_L")], p.f_w)), l.origin)
		gl[i] = g; set_l(ts, i, pg.affine_inverse() * g)
	for part: String in p.get("show", {}): for m in ours.find_children(part + "*", "MeshInstance3D", true, false): (m as Node3D).visible = p.show[part]
	set_l(gk, mb, main_up.affine_inverse() * (p.main as Transform3D))
	for bn: String in p.gun: var i := gk.find_bone(bn); set_l(gk, i, fit * (p.gun[bn] as Transform3D) * fit.affine_inverse() * gk.get_bone_rest(i))      # p.gun: moves in the gun model's space
	for part: String in p.parts:
		for m in ours.find_children(part + "*", "MeshInstance3D", true, false): (m as Node3D).transform = p.parts[part]

## A hand turned as on the gun bone in `turn`, with the measured pinch spot at `at` (skeleton space).
func on_spot(turn: Transform3D, f: Dictionary, main: Transform3D, at: Vector3) -> Transform3D:
	var h := ts.find_bone("hand_L"); var keep := fingers(); for n: String in f: ts.set_bone_pose_rotation(ts.find_bone(n + "_L"), f[n])
	var rel := ts.get_bone_global_pose(h).affine_inverse() * pinch(); for n: String in keep: ts.set_bone_pose_rotation(ts.find_bone(n + "_L"), keep[n])
	var b := (main.basis * turn.basis).orthonormalized(); return Transform3D(b, at - b * rel)

func pump(t: float) -> Dictionary:
	seek("reload", t); var arms := read_pose(); var main := main_now(); var dg := {}; var hl := ts.find_bone("hand_L"); var i := gk.find_bone("Forearm"); var fv := gk.get_bone_pose(i) * gk.get_bone_rest(i).affine_inverse()
	seek("idle", 0.0); var rest := main_now().affine_inverse() * (idle_g[hl] as Transform3D).origin; seek("reload", t)
	var off := (main.affine_inverse() * (arms[hl] as Transform3D).origin).distance_to(fv * rest); var w := 1.0 - smoothstep(0.03, 0.14, off)      # 1: the hand is on the pump
	var H: Transform3D = arms[hl]; H.origin += main.basis * fit.basis * (G.shift as Vector3) * w; arm("L", arms, H, dg)
	return {"arms": arms, "main": main, "f": load_f, "f_w": 0.0, "gun": {}, "parts": {"Pump": fit.affine_inverse() * fv * fit}, "dg": dg, "hold": 0.0, "spot": Vector3.ZERO, "hold_mag": 0.0, "spot_mag": Vector3.ZERO}
const CRANE := Vector3(-0.012, -0.044, 0.0); const CYL := Vector3(0.0, -0.0145, 0.165); const SWUNG := 88.0
func out_at(t: float) -> Transform3D: return about(CRANE, Basis(Vector3.BACK, deg_to_rad(SWUNG) * ramp(t, 0.26, 0.42) * (1.0 - pow(clampf(inverse_lerp(length - 0.62, length - 0.46, t), 0, 1), 1.6))))
func swing(t: float) -> Dictionary:
	seek("idle", 0.0); var arms := read_pose(); var m0 := main_now(); var dg := {}; var hl := ts.find_bone("hand_L"); var hr := ts.find_bone("hand_R"); var piv: Vector3 = (arms[hr] as Transform3D).origin; var L := length; var t_shut := L - 0.62
	var w := pulse(t, 0.0, 0.26, L - 0.44, L - 0.03); var up := pulse(t, 0.40, 0.54, 0.60, 0.84); var snap := sin(PI * clampf(inverse_lerp(t_shut + 0.10, t_shut + 0.34, t), 0, 1))
	var turn := Basis(Vector3.BACK, deg_to_rad(20.0) * w - deg_to_rad(9.0) * snap) * Basis(Vector3.RIGHT, deg_to_rad(-6.0) * w - deg_to_rad(38.0) * up) * Basis(Vector3.UP, deg_to_rad(-10.0) * w)
	var mv := Transform3D(Basis(), Vector3(0.03, 0.03, -0.04) * w + Vector3(0.0, 0.01, -0.02) * up) * about(piv, turn); var main := mv * m0
	arm("R", arms, mv * (arms[hr] as Transform3D), dg)
	var cyl := out_at(t); var gi := (main * fit).affine_inverse(); var back := Vector3.BACK
	# the rounds: with the cylinder; slid out of the back and gone; new ones up from below, in line, in
	var t0 := 0.48; var t1 := 0.57; var t2 := 0.74; var t3 := t_shut - 0.22; var t4 := t_shut - 0.06; var rd := cyl; var mid := CYL + Vector3(0, 0, 0.004)
	var low := gi.basis * Vector3(0.07, -0.28, 0.08) + mid
	if t > t0 and t <= t1: rd = cyl * Transform3D(Basis(), back * 0.055 * pow(inverse_lerp(t0, t1, t), 2.0))
	elif t > t1 and t <= t2: var u := inverse_lerp(t1, t2, t); var from := cyl * (mid + back * 0.055); rd = Transform3D(cyl.basis, from + (low - from) * u * u - cyl.basis * mid) if t < t2 else rd
	elif t > t2 and t < t4:
		var in0 := cyl * (mid + back * 0.060); var push := -back * 0.30; var c := herm(low, in0, Vector3.ZERO, push, t2, t3, t) if t < t3 else cyl * (mid + back * 0.060 * pow(1.0 - inverse_lerp(t3, t4, t), 1.0)); rd = Transform3D(cyl.basis, c - cyl.basis * mid)
	# the left hand: off the grip, the cylinder out, down for the loader, up with it, in, the cylinder shut, back
	var on := mv * (idle_g[hl] as Transform3D); on.basis = on.basis.orthonormalized(); var F := main * fit
	var ease_ := 0.4 * pulse(t, 0.46, 0.60, 0.80, t3 - 0.04); var tf := Transform3D(Basis(pull_hand.basis.get_rotation_quaternion().slerp((main.basis.orthonormalized().inverse() * on.basis).get_rotation_quaternion(), ease_)), Vector3.ZERO)      # down there the wrist is let hang
	var side := func(c: Transform3D) -> Transform3D: return on_spot(tf, pull_f, main, F * c * (CYL + Vector3(-0.027, 0.004, 0.0)))
	var held := func(r: Transform3D) -> Transform3D: return on_spot(tf, pull_f, main, F * r * (mid + Vector3(-0.012, 0.006, 0.026)))
	var H := on; var fw := 0.0; var hold := 0.0; var hm := 0.0; var spot := Vector3.ZERO; var sm := F * rd * (mid + Vector3(-0.012, 0.006, 0.026))
	if t < 0.26: fw = ramp(t, 0.04, 0.22); H = mix(on, side.call(cyl), ramp(t, 0.02, 0.24)); H.origin += main.basis * Vector3(-0.02, 0.0, -0.05) * sin(PI * ramp(t, 0.02, 0.24))
	elif t < 0.42: fw = 1.0; H = side.call(cyl); hold = 1.0; spot = F * cyl * (CYL + Vector3(-0.027, 0.004, 0.0))
	elif t < t2: fw = 1.0; H = mix(side.call(cyl), on_spot(tf, pull_f, main, F * (Transform3D(cyl.basis, low - cyl.basis * mid) * (mid + Vector3(-0.012, 0.006, 0.026)))), ramp(t, 0.42, t2))
	elif t < t4: fw = 1.0; H = held.call(rd); hm = 1.0
	elif t < t_shut: fw = 1.0; H = mix(held.call(cyl), side.call(cyl), ramp(t, t4, t_shut)); H.origin += main.basis * Vector3(-0.012, 0.0, -0.025) * sin(PI * ramp(t, t4, t_shut))
	elif t < t_shut + 0.16: fw = 1.0; H = side.call(cyl); hold = 1.0; spot = F * cyl * (CYL + Vector3(-0.027, 0.004, 0.0))
	else: var k := ramp(t, t_shut + 0.16, L - 0.02); fw = 1.0 - ramp(t, t_shut + 0.18, L - 0.08); H = mix(side.call(cyl), on, k); H.origin += main.basis * Vector3(-0.02, 0.0, -0.05) * sin(PI * k)
	arm("L", arms, H, dg)
	if t > 0.5 and t < t3 - 0.08: dg.short_L = 0.0; hm = 0.0      # out of the picture
	return {"arms": arms, "main": main, "f": pull_f, "f_w": fw, "gun": {"Magazine": rd, "Slide": cyl}, "parts": {"Cylinder": cyl, "Magazine_rounds": rd}, "dg": dg, "hold": hold, "spot": spot, "hold_mag": hm, "spot_mag": sm}
func pose(t: float) -> Dictionary: return swing(t) if G.get("swing", false) else pump(t) if G.get("pump", false) else pistol(t) if G.arms == "pistol" else break_open(t)

# the game's change up to 1.25 s in 1.1; the slide while the gun is still tipped; then its last part
const T_IN := 1.06; const T_ON := 1.17; const T_PULL := 1.21; const T_BACK := 1.33; const T_OFF := 1.37; const T_HOME := 1.56
var topup := OS.get_environment("TOPUP") != ""      # 0.37.0: rounds left in the gun: the slide stays alone, the game's own way back to the grip
func when(t: float) -> float:
	if topup: return t
	if t < T_IN: return t / T_IN * 1.21
	if t < T_OFF: return lerpf(1.21, 1.30, inverse_lerp(T_IN, T_OFF, t))
	return lerpf(1.30, length, inverse_lerp(T_OFF, length, t))
func pistol(t: float) -> Dictionary:
	var s := when(t); seek("reload", s); var arms := read_pose(); var main := main_now(); var dg := {}; var hb := ts.find_bone("hand_L")
	var mag_i := gk.find_bone("Magazine"); var mv := gk.get_bone_pose(mag_i) * gk.get_bone_rest(mag_i).affine_inverse(); var mag := fit.affine_inverse() * mv * fit      # the magazine's move, our space
	if G.has("aside"): mag = Transform3D(Basis(), Vector3(-float(G.aside) * pulse(s, 0.16, 0.34, 0.98, 1.17), 0, 0)) * mag; mv = fit * mag * fit.affine_inverse()
	# for the pull the gun comes over to the left hand, the right hand with it
	var over := Transform3D(Basis(), (G.show as Vector3) * (0.0 if topup else pulse(t, T_IN - 0.12, T_ON, T_OFF, T_HOME + 0.08))); var hr := ts.find_bone("hand_R")
	var H: Transform3D = arms[hb]; var wm := pulse(s, 0.10, 0.25, 1.22, 1.38)
	var spot := main * mv * fit * (G.grab as Vector3); H.origin += (spot - pinch()) * wm; H = over * H; spot = over * spot
	if over.origin.length() > 0.0: arm("R", arms, over * (arms[hr] as Transform3D), dg); main = over * main
	# the magazine sits still until the fingers have it, and is in for good once the game's is
	var wr := pulse(t, T_IN - 0.02, T_ON, T_OFF, T_HOME) * (0.0 if topup else 1.0); var out_by := pulse(t, T_PULL, T_BACK, T_OFF, T_OFF + 0.05) * float(G.pull) * (0.0 if topup else 1.0); var back := Vector3(0, 0, out_by)
	var r: Vector3 = G.turn; var tf := Transform3D(Basis.from_euler(Vector3(deg_to_rad(r.x), deg_to_rad(r.y), deg_to_rad(r.z))) * pull_hand.basis, Vector3.ZERO); var at := main * fit * ((G.rack as Vector3) + back)
	if t > T_OFF: at = main * fit * ((G.rack as Vector3) + Vector3(-0.02, 0.01, float(G.pull)) * (1.0 + ramp(t, T_OFF, T_HOME) * 0.4))      # let go: it snaps home, the hand comes away
	var P := on_spot(tf, pull_f, main, at); H = mix(H, P, wr)
	if not topup: H.origin += main.basis * Vector3(-0.02, 0.0, -0.05) * sin(PI * clampf(inverse_lerp(T_IN - 0.02, T_ON, t), 0.0, 1.0))      # round the outside of the gun, not through it
	if wm > 0.0 or wr > 0.0:
		arm("L", arms, H, dg); var miss: Vector3 = (arms[hb] as Transform3D).origin - H.origin
		if wr <= 0.0 and miss.length() > 0.0005: mag.origin += (main * fit).basis.inverse() * miss; spot += miss; dg.short_L = 0.0      # out of reach (off the screen): the magazine stays in the hand
	var gun := {"Magazine": mag, "Slide": Transform3D(Basis(), back)}; var parts := {G.part: Transform3D(Basis(), back)}; for m: String in G.mag: parts[m] = mag
	if G.has("cock"): parts["Hammer"] = about(G.pivot, Basis(Vector3.RIGHT, deg_to_rad(float(G.cock)) * minf(1.0, out_by / float(G.by))))
	if name_ == "deagle": parts["Hammer"] = about(Vector3(0, -0.0225, 0.2385), Basis(Vector3.RIGHT, deg_to_rad(65.0) * minf(1.0, out_by / 0.012)))
	return {"arms": arms, "main": main, "f": pull_f, "f_w": wr, "gun": gun, "parts": parts, "dg": dg, "hold": 0.0 if topup else pulse(t, T_ON, T_ON + 0.001, T_OFF - 0.001, T_OFF), "spot": main * fit * ((G.rack as Vector3) + back), "hold_mag": pulse(s, 0.25, 0.251, 1.19, 1.2), "spot_mag": spot}

const HINGE := Vector3(0.0, -0.036, 0.236); const OPEN := 40.0
const HELD := Vector3(-0.010, -0.012, 0.352)      # where the fingers have the two shells
const MARK := 0.02      # how far the "mark" bone is off its place: x while the new shells are out of sight, y while the spent ones are there
func gun_at(t: float, piv: Vector3) -> Transform3D:
	var w := pulse(t, 0.0, 0.2, 1.08, length - 0.02); var kick := sin(PI * clampf(inverse_lerp(1.06, 1.24, t), 0, 1))
	var fl: bool = G.get("flick", false); if fl: kick = 0.0
	var turn := Basis(Vector3.BACK, deg_to_rad(-16.0) * w) * Basis(Vector3.RIGHT, deg_to_rad(-13.0) * w + deg_to_rad(5.0) * kick) * Basis(Vector3.UP, deg_to_rad(-6.0) * w)
	if fl:      # muzzle up while the shells fall out; then down, and snapped up again
		var up := deg_to_rad(-34.0) * pulse(t, 0.05, 0.24, 0.40, 0.56); var snap := deg_to_rad(16.0) * pulse(t, 0.90, 1.0, 1.0, 1.07) + deg_to_rad(-15.0) * pulse(t, 1.0, 1.09, 1.10, 1.26)
		turn = turn * Basis(Vector3.RIGHT, up + snap)
	var mv := Transform3D(Basis(), Vector3(0.05, 0.0, 0.07) * w) * about(piv, turn); return mv

# the spent shells (a piece of their own): slid out of the barrels, then falling free, to the right of the gun
const T_OUT := 0.18; const T_FREE := 0.30; const OUT := 0.066; const T_GONE := 0.80
func spent(t: float, lid: Transform3D, m0: Transform3D, piv: Vector3, main: Transform3D) -> Transform3D:
	if t <= T_FREE: var u := clampf(inverse_lerp(T_OUT, T_FREE, t), 0.0, 1.0); return lid * Transform3D(Basis(), Vector3.BACK * OUT * u * u)
	var fl: bool = G.get("flick", false); var dt := t - T_FREE; var at := gun_at(T_FREE, piv) * m0 * fit; var from := at * lid_at(T_FREE) * Transform3D(Basis(), Vector3.BACK * OUT)
	var v := 2.0 * OUT / (T_FREE - T_OUT); var soft := func(tau: float) -> float: return dt - tau * (1.0 - exp(-dt / tau))      # starts gently
	var go := (at.basis * lid_at(T_FREE).basis * Vector3.BACK).normalized() * v * 0.09 * (1.0 - exp(-dt / 0.09)) + Vector3(-1.25, 0.75 if not fl else 0.35, 0.0) * float(soft.call(0.05)) + Vector3(0, -4.6, 0) * dt * dt
	var c := from * Vector3(0, 0, 0.33); var spin := Basis(Vector3.BACK, 5.0 * float(soft.call(0.06))) * Basis(Vector3.RIGHT, -4.0 * float(soft.call(0.06)))
	return (main * fit).affine_inverse() * Transform3D(Basis(), go) * about(c, spin) * from
func lid_at(t: float) -> Transform3D:
	var o := ramp(t, 0.07, 0.21) * (1.0 - pow(clampf(inverse_lerp(1.0 if not G.get("flick", false) else 1.02, 1.10, t), 0, 1), 2.0))
	return about(HINGE, Basis(Vector3.RIGHT, deg_to_rad(-OPEN) * (o + 0.06 * sin(PI * clampf(inverse_lerp(0.19, 0.32, t), 0, 1)))))
## Through a, b, c, d at times ta..td without stopping at b and c, where it moves as vb and vc (per second).
func herm(p: Vector3, q: Vector3, vp: Vector3, vq: Vector3, ta: float, tb: float, t: float) -> Vector3:
	var h := tb - ta; var u := clampf((t - ta) / h, 0.0, 1.0); var u2 := u * u; var u3 := u2 * u
	return p * (2 * u3 - 3 * u2 + 1) + vp * h * (u3 - 2 * u2 + u) + q * (3 * u2 - 2 * u3) + vq * h * (u3 - u2)

func break_open(t: float) -> Dictionary:
	seek("idle", 0.0); var arms := read_pose(); var m0 := main_now(); var dg := {}; var hl := ts.find_bone("hand_L"); var hr := ts.find_bone("hand_R")
	var piv: Vector3 = (arms[hr] as Transform3D).origin; var fl: bool = G.get("flick", false); var mv := gun_at(t, piv); var main := mv * m0
	arm("R", arms, mv * (arms[hr] as Transform3D), dg); arms[hr].basis = (mv.basis * (idle_g[hr] as Transform3D).basis).orthonormalized()
	var lid := lid_at(t); var open := about(HINGE, Basis(Vector3.RIGHT, deg_to_rad(-OPEN))); var axis := open.basis * Vector3.BACK      # out of the breech
	# the shells: with the barrels; thrown out; under the screen into the hand; up, in line, in
	var sh := lid; var S0 := open; var gi := (main * fit).affine_inverse()
	var line := func(d: float) -> Transform3D: return Transform3D(Basis(), axis * d) * open
	var low := Transform3D(Basis(), gi.basis * Vector3(0.10, -0.42, 0.12)) * (line.call(0.10) as Transform3D)
	# the new ones: out of sight until T_NEW (t_new), then in the hand all the way, never stopping on the way
	var t_new := CARD_T if G.has("card") else 0.50; var c0 := Vector3(0, 0, 0.33); var in0 := (line.call(0.085) as Transform3D) * c0; var push := -axis * 0.62
	if G.has("card"):      # off the card (brass down, side by side along the barrel), out to the side and round behind the breech
		var q := Basis(Vector3.UP, deg_to_rad(90.0)) * Basis(Vector3.RIGHT, deg_to_rad(90.0)); var on_card := lid * Transform3D(q, (G.card as Vector3) - q * c0); low = on_card
		if t >= 0.28 and t < 0.76:
			var a0 := on_card * c0; var a1 := (lid * Transform3D(Basis(), (G.card as Vector3) + Vector3(-0.050, 0.0, 0.03))).origin; var v1 := (in0 - a0) * 2.2 + gi.basis * Vector3(0.10, 0.0, -0.05)
			var at := a0 if t < CARD_T else (herm(a0, a1, Vector3.ZERO, v1, CARD_T, 0.56, t) if t < 0.56 else herm(a1, in0, v1, push, 0.56, 0.76, t))
			var b := Basis(on_card.basis.get_rotation_quaternion().slerp(open.basis.get_rotation_quaternion(), ramp(t, CARD_T + 0.03, 0.75))); sh = Transform3D(b, at - b * c0)
	elif t >= 0.28 and t < 0.76: sh = Transform3D(low.basis, herm(low * c0, in0, Vector3.ZERO, push, 0.50, 0.76, t) - low.basis * c0)
	if t >= 0.76 and t < 0.89: sh = open; sh.origin += herm(axis * 0.085, Vector3.ZERO, push, Vector3.ZERO, 0.76, 0.88, t)
	var old := spent(t, lid, m0, piv, main) if t < T_GONE + 0.08 else lid      # hidden at T_GONE, home a little later
	# the left hand: on the forend, down for the shells, up with them, back to the forend
	var on := mv * Transform3D(Basis(), Vector3.ZERO) * m0 * fit * lid * (m0 * fit).affine_inverse() * (idle_g[hl] as Transform3D); on.basis = on.basis.orthonormalized()
	var lturn := Transform3D(Basis(Vector3.BACK, deg_to_rad(-8.0)) * load_hand.basis, Vector3.ZERO)
	var with := func(x: Transform3D) -> Transform3D: return on_spot(lturn, load_f, main, main * fit * x * HELD)
	var H := on; var fw := 0.0
	if G.has("card") and t >= 0.18 and t < CARD_T: fw = ramp(t, 0.18, 0.38); H = mix(on, with.call(low), ramp(t, 0.18, 0.42)); H.origin += main.basis * Vector3(0, -0.02, -0.05) * sin(PI * ramp(t, 0.18, 0.42))
	elif G.has("card") and t >= CARD_T and t < 0.50: fw = 1.0; H = with.call(sh)
	elif t >= 0.25 and t < 0.50: fw = ramp(t, 0.25, 0.42); H = mix(on, with.call(low), ramp(t, 0.25, 0.50))
	elif t >= 0.50 and t < 0.90: fw = 1.0; H = with.call(sh)
	elif fl and t >= 0.90 and t < 1.24: var k := ramp(t, 0.90, 1.24); fw = 1.0 - k; H = mix(with.call(line.call(0.0)), on, k); H.origin += main.basis * Vector3(0.0, -0.05, -0.12) * sin(PI * k)
	elif t >= 0.90 and t < 1.02 and not fl: var k := ramp(t, 0.90, 1.02); fw = 1.0 - k; H = mix(with.call(lid), on, k); H.origin += main.basis * Vector3(0.0, -0.03, -0.06) * sin(PI * k)
	arm("L", arms, H, dg)
	return {"arms": arms, "main": main, "f": load_f, "f_w": fw, "gun": {"LoadingPort": lid, "BulletInChamber": sh, "MagazineLoadingPort": old, "Trigger": Transform3D(Basis(), Vector3(MARK if t < t_new else 0.0, MARK if t < T_GONE else 0.0, 0))},
		"parts": {"Barrels": lid, "Cartridges": sh, "Spent": old}, "show": {"Cartridges": t >= t_new, "Spent": t < T_GONE}, "dg": dg, "hold": 1.0 if t >= 0.55 and t < 0.89 else 0.0, "spot": main * fit * sh * HELD, "hold_mag": 0.0, "spot_mag": Vector3.ZERO}

func times() -> Array: return range(KEYS).map(func(k: int) -> float: return length * k / (KEYS - 1))
var home_clip := "idle"      # where the game has the hand before and after
var step_max := 0.09
func check() -> bool:
	if G.get("pump", false): home_clip = "reload"; seek("idle", 0.0); print("pump hand, our space: ", fit.affine_inverse() * main_now().affine_inverse() * pinch(), " right ", fit.affine_inverse() * main_now().affine_inverse() * ts.get_bone_global_pose(ts.find_bone("hand_R")).origin)
	var good := true; var mx := {"short_L": 0.0, "short_R": 0.0, "twist_L": 0.0, "twist_R": 0.0, "bend_L": 0.0, "bend_R": 0.0, "hold": 0.0, "mag": 0.0, "step": 0.0}; var at := {}; var last := Vector3.INF; var ends := []; var hl := ts.find_bone("hand_L"); var slip := 0.0; var hr := ts.find_bone("hand_R"); var r0 := Vector3.INF
	for t: float in times():
		var p := pose(t); write_pose(p)
		for k: String in p.dg: if p.dg[k] > mx[k]: mx[k] = p.dg[k]; at[k] = snappedf(t, 0.01)
		if p.hold > 0.99: var d := pinch().distance_to(p.spot); if d > mx.hold: mx.hold = d; at.hold = t
		if p.hold_mag > 0.99: var d := pinch().distance_to(p.spot_mag); if d > mx.mag: mx.mag = d; at.mag = t
		var h := ts.get_bone_global_pose(hl).origin; if last != Vector3.INF and h.distance_to(last) > mx.step: mx.step = h.distance_to(last); at.step = snappedf(t, 0.01)
		last = h; ends.append((p.main as Transform3D).affine_inverse() * h)
		var r := (p.main as Transform3D).affine_inverse() * ts.get_bone_global_pose(hr).origin; if r0 == Vector3.INF: r0 = r
		slip = maxf(slip, r.distance_to(r0))
	seek(home_clip, 0.0); var g0 := main_now().affine_inverse() * ts.get_bone_global_pose(hl).origin
	print(name_, " length ", length, " scale ", snappedf(sc, 0.001), " fit ", fit.origin, " worst at ", at)
	for r: Array in [[mx.hold < 0.015, "fingers on the moving part, %.1f cm off at most" % (mx.hold * 100)], [mx.mag < 0.02, "fingers on the magazine, %.1f cm off at most" % (mx.mag * 100)], [mx.short_L < 0.03, "left arm reaches (%.1f cm short)" % (mx.short_L * 100)], [mx.short_R < 0.02, "right arm reaches (%.1f cm short)" % (mx.short_R * 100)],
		[mx.twist_L < 95.0, "left wrist turned %.0f deg" % mx.twist_L], [mx.bend_L < 80.0 or G.get("pump", false), "left wrist bent %.0f deg" % mx.bend_L], [mx.bend_R < 80.0, "right wrist bent %.0f deg" % mx.bend_R], [slip < 0.02, "right hand on the grip (%.1f cm)" % (slip * 100)],
		[(ends[0] as Vector3).distance_to(g0) < 0.015 and (ends[-1] as Vector3).distance_to(g0) < 0.015, "starts and ends on the game's grip (%.1f, %.1f cm)" % [(ends[0] as Vector3).distance_to(g0) * 100, (ends[-1] as Vector3).distance_to(g0) * 100]], [mx.step < step_max, "no jumps (%.1f cm a key)" % (mx.step * 100)]]:
		print("  %s %s" % ["ok  " if r[0] else "FAIL", r[1]]); good = good and r[0]
	return good

func bake(path: String) -> void:
	var rows := {}
	for t: float in times():
		write_pose(pose(t))
		for sk: Skeleton3D in [ts, gk]:
			for i in sk.get_bone_count():
				var key := ("gun/" if sk == gk else "arms/") + sk.get_bone_name(i); if not rows.has(key): rows[key] = [[], []]
				var q := sk.get_bone_pose_rotation(i).normalized(); var qs: Array = rows[key][0]
				if not qs.is_empty() and (qs[-1] as Quaternion).dot(q) < 0.0: q = -q
				qs.append(q); rows[key][1].append(sk.get_bone_pose_position(i))
	var bones := {}
	for key: String in rows:
		var rs: Array = rows[key][0]; var ps: Array = rows[key][1]
		if rs.all(func(q: Quaternion) -> bool: return absf(q.dot(rs[0])) > 0.9999999): rs = [rs[0]]
		if ps.all(func(v: Vector3) -> bool: return v.distance_to(ps[0]) < 0.00005): ps = [ps[0]]
		var b := {"r": [], "p": []}
		for q: Quaternion in rs: for v in [q.x, q.y, q.z, q.w]: b.r.append(snappedf(v, 0.00001))
		for v3: Vector3 in ps: for v in [v3.x, v3.y, v3.z]: b.p.append(snappedf(v, 0.00001))
		bones[key] = b
	var out := {"_about": "First-person reload made with kit_game.gd on the game's own %s arms (own_clips.gd says what is in it). length 0 = as long as the game's." % G.arms, "fit": [snappedf(fit.origin.x, 0.0001), snappedf(fit.origin.y, 0.0001), snappedf(fit.origin.z, 0.0001)],
		"clips": {"reload": {"length": 0.0, "keys": KEYS, "bones": bones}}}
	if G.arms == "pistol": out["bolt"] = {"part": String(G.part).to_lower(), "bone": "Slide", "always": true, "most": snappedf(float(G.pull) * sc, 0.0001)}
	if topup: out["when"] = "partly"
	if G.get("pump", false): out["bolt"] = {"part": "pump", "bone": "Forearm", "always": true, "most": 0.16}
	if G.has("marks"): out["card"] = G.marks      # when the shells on the holder go: [0..1 of the reload, how much of them is left]
	if name_ == "deagle": out.bolt["hammer"] = {"part": "hammer", "pivot": [0.0, -0.0225, 0.2385], "turn": 65.0, "by": snappedf(0.012 * sc, 0.0001)}
	if G.has("cock"): out.bolt.part = "hammer"; out.bolt["still"] = true      # nothing slides: only the hammer turns
	if G.has("cock"): out.bolt["hammer"] = {"part": "hammer", "pivot": [G.pivot.x, G.pivot.y, G.pivot.z], "turn": G.cock, "by": snappedf(float(G.by) * sc, 0.0001)}
	if G.get("swing", false): out.erase("bolt"); out["cover"] = {"part": "cylinder", "bone": "Slide"}
	if name_.begins_with("sawn_off"): out["cover"] = {"part": "barrels", "bone": "LoadingPort", "riders": true}; out["shells"] = {"part": "cartridges", "bone": "BulletInChamber", "spent": "MagazineLoadingPort", "mark": "Trigger", "mark_by": snappedf(MARK * sc, 0.00001)}
	var was: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if was is Dictionary and was.has("when") and not out.has("when"): out["when"] = was.when      # empty / partly: which reload it is
	if was is Dictionary and was.has("place"): out["place"] = was.place     # where the model sits on the gun bone (smgtest/held.gd, PLACE=1)
	var f := FileAccess.open(path, FileAccess.WRITE); f.store_string(JSON.stringify(out)); f.close(); print("  baked ", path)

func sheet(n: int, path: String, view: String) -> void:
	var W := 480; var H := 300; var vp := SubViewport.new(); vp.size = Vector2i(W, H); vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(vp); root.remove_child(game); vp.add_child(game)
	var cam := Camera3D.new(); cam.near = 0.01; vp.add_child(cam); cam.current = true
	if view == "fp": cam.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.08, 0)); cam.fov = 60
	else: var at := Vector3(-0.12, -0.05, 0.42); var fr := at + ({"side": Vector3(0.7, 0.1, 0.05), "left": Vector3(0.45, 0.35, -0.45)}[view] as Vector3); cam.transform = Transform3D(Basis.looking_at(at - fr, Vector3.UP), fr); cam.fov = 48
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, 150, 0); vp.add_child(sun)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.3, 0.42, 0.5); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.6; we.environment = e; vp.add_child(we)
	for m: MeshInstance3D in ours.find_children("*", "MeshInstance3D", true, false): for i in m.mesh.get_surface_count(): (m.get_active_material(i) as BaseMaterial3D).metallic = 0.0
	var img := Image.create(W * 5, H * ceili(n / 5.0), false, Image.FORMAT_RGB8)
	for k in n:
		write_pose(pose(length * k / (n - 1))); for i in 2: await process_frame
		await RenderingServer.frame_post_draw
		var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); img.blit_rect(im, Rect2i(0, 0, W, H), Vector2i(k % 5 * W, k / 5 * H))
	img.save_png(path)

func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); await setup(a[0])
	if a[1] == "sheet": await sheet(int(a[2]), a[3], a[4] if a.size() > 4 else "side")
	else:
		var good := check()
		if a[1] == "bake": if good: bake(a[2])
		else: print("  NOT baked: fix the FAILs above") if a[1] == "bake" else null
	quit()
