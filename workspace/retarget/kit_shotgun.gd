extends "res://kit_game.gd"
## 0.30.0: the game's own Shotgun with a shell holder or a drum on: godot --headless --path . -s kit_shotgun.gd -- shell_holder|drum_mag check | bake <out.json>
## or ... -- <att> sheet <n> <out.png> side|fp|left (as kit_game.gd). The gun, the right hand and the pump are the game's
## reload (retimed); only the left hand is made here, with kit_game.gd's hand rules and checks. Everything below is in the
## gun bone's space: x to the muzzle, y up, z right. The shell the hand carries is the game's own (BulletInChamber);
## with a drum that bone carries the drum (the mod hides the shell then).

const SIZE := 1.04913      # how big main.gd draws it on this gun, and where (smgtest/mags.gd, WHERE=1)
const AT := {"shell_holder": Vector3(0.02245, 0.09029, -0.01898), "drum_mag": Vector3(0.03823, 0.08858, 0.0)}
const FILE := {"shell_holder": "mag_shell_holder.glb", "drum_mag": "mag_drum.glb"}
const PORT := Vector3(0.1253, 0.0633, 0.0)                 # the game's shell where it lies in the gun
const TAKE := [0.24, 0.66]; const IN := [0.50, 0.91]       # seconds: the two shells off the holder, and pushed home
const T_PUMP := 0.93
var att := ""; var rider: Node3D; var bits: Node3D; var fist := {}

func setup(g: String) -> void:
	await super.setup("sawn_off"); att = g; name_ = "shotgun_" + g; home_clip = "reload"; G = {"arms": "shotgun"}; ours.free(); fit = Transform3D()
	if att == "shell_holder": G["marks"] = [[0.0, 1.0], [TAKE[0] / length, 1.0], [TAKE[0] / length + 0.0001, 5.0 / 6.0], [TAKE[1] / length, 5.0 / 6.0], [TAKE[1] / length + 0.0001, 4.0 / 6.0], [0.995, 4.0 / 6.0], [1.0, 1.0]]
	for m: MeshInstance3D in game.find_children("*", "MeshInstance3D", true, false): m.visible = not (att == "drum_mag" and String(m.name).begins_with("BuckShot"))
	var mount := BoneAttachment3D.new(); gk.add_child(mount); mount.bone_name = "Main"; ours = Node3D.new(); mount.add_child(ours); rider = Node3D.new(); ours.add_child(rider)
	bits = ld("/home/user/ga/gun_attachments/models/magazine/" + String(FILE[att])); rider.add_child(bits); bits.transform = Transform3D(Basis(Vector3.FORWARD, Vector3.UP, Vector3.RIGHT).scaled(Vector3.ONE * SIZE), AT[att])
	seek("reload", 0.55); var lp := read_pose(); for b: String in ["upper_arm_L", "forearm_L", "hand_L"]: ready_arm[ts.find_bone(b)] = lp[ts.find_bone(b)]
	seek("idle", 0.0); fist = fingers()
	for f: String in fist: if not f.begins_with("palm"): fist[f] = (fist[f] as Quaternion).slerp(Quaternion(), 0.45 if not f.begins_with("thumb") else 0.2)

## While our hand is at work the elbow stays where the game has it for loading (its own clip drops the arm first).
var ready_arm := {}
func steady(arms: Dictionary, t: float) -> void:
	var hb := ts.find_bone("hand_L"); var mid := (arms[hb] as Transform3D).basis.orthonormalized().inverse() * (cur_mid["L"] as Vector3)
	for b: int in ready_arm: arms[b] = mix(arms[b], ready_arm[b], pulse(t, 0.02, 0.2, 0.92, 1.05))
	cur_mid["L"] = (arms[hb] as Transform3D).basis * mid

func write_pose(p: Dictionary) -> void:
	super.write_pose(p)
	if att == "drum_mag": rider.transform = p.gun["BulletInChamber"]
	else:
		var shown := 6 - int(cur > TAKE[0]) - int(cur > TAKE[1]); for i in 6: for q in ["shell_%d", "shell_%d_head"]: (bits.find_child(q % i, true, false) as Node3D).visible = i < shown
var cur := 0.0

func pose(t: float) -> Dictionary: cur = t; return holder(t) if att == "shell_holder" else drum(t)
func when(t: float) -> float: return t / 0.90 * 0.70 if t < 0.90 else lerpf(0.70, length, inverse_lerp(0.90, length, t))
func rz(d: float) -> Basis: return Basis(Vector3.BACK, deg_to_rad(d))
func rx(d: float) -> Basis: return Basis(Vector3.RIGHT, deg_to_rad(d))

func holder(t: float) -> Dictionary:
	seek("reload", when(t)); var arms := read_pose(); var main := main_now(); var dg := {}
	var grip := grip_pump(main)
	var n := 0 if t < 0.53 else 1; var a: float = TAKE[n]; var b: float = IN[n]
	# the shell, as it moves from where it lies in the gun: on the holder (brass down), pulled off to the side, under the port, in
	var c := AT[att] as Vector3; var zed := 0.054 - 0.0216 * n; var on_card := Transform3D(rz(90.0), c + Vector3(zed, -0.004, -0.015) * SIZE)
	var off := Transform3D(rz(70.0), on_card.origin + Vector3(0.01, -0.01, -0.045)); var under := Transform3D(rz(16.0), PORT + Vector3(-0.012, -0.048, -0.006)); var inn := Transform3D(Basis(), PORT)
	var sh := inn; var u := inverse_lerp(a, b, t)
	if t > a and t <= b:
		if u < 0.28: sh = mix(on_card, off, ramp(u, 0.0, 0.28))
		elif u < 0.72: sh = mix(off, under, ramp(u, 0.28, 0.72)); sh.origin += Vector3(0, -0.012, -0.02) * sin(PI * inverse_lerp(0.28, 0.72, u))
		else: sh = mix(under, inn, ramp(u, 0.72, 1.0))
	# the hand: pinch on the shell's rear half, turned half as much as the shell
	var hold := func(s: Transform3D) -> Transform3D:
		var k := clampf(s.basis.x.y, 0.0, 1.0)
		var turn := Transform3D(rz(50.0 * k) * rx(-12.0) * load_hand.basis, Vector3.ZERO); return on_spot(turn, load_f, main, main * (s * Vector3(-0.004, 0.0, -0.006)))
	var H := grip; var fw := 0.0
	var ca: Transform3D = Transform3D(rz(90.0), c + Vector3(0.054, -0.004, -0.015) * SIZE); var cb := Transform3D(rz(90.0), c + Vector3(0.0324, -0.004, -0.015) * SIZE)
	var push := Transform3D(Basis(), PORT + Vector3(0.0, -0.016, 0.0))      # the thumb stops at the port, the shell goes on in
	var stop := func(s: Transform3D) -> Transform3D: return Transform3D(s.basis, Vector3(s.origin.x, minf(s.origin.y, push.origin.y) if u > 0.72 else s.origin.y, s.origin.z))
	if t <= TAKE[0]: fw = ramp(t, 0.02, 0.18); H = mix(grip, hold.call(ca), ramp(t, 0.03, 0.21)); H.origin += main.basis * Vector3(0, -0.02, -0.06) * sin(PI * ramp(t, 0.03, 0.21))
	elif t <= IN[0]: fw = 1.0; H = hold.call(stop.call(sh))
	elif t <= TAKE[1]: fw = 1.0; var k := ramp(t, IN[0], TAKE[1] - 0.02); H = mix(hold.call(push), hold.call(cb), k); H.origin += main.basis * Vector3(0, -0.02, -0.05) * sin(PI * k)
	elif t <= IN[1]: fw = 1.0; H = hold.call(stop.call(sh))
	else: var k := ramp(t, IN[1], 1.05); fw = 1.0 - k; H = mix(hold.call(push), grip, k); H.origin += main.basis * Vector3(0, -0.03, -0.03) * sin(PI * k)
	if t < 1.05: steady(arms, t); arm("L", arms, H, dg)
	var flap := 0.0; for e: float in IN: flap = maxf(flap, pulse(t, e - 0.10, e - 0.03, e, e + 0.05))
	return {"arms": arms, "main": main, "f": load_f, "f_w": fw, "gun": {"BulletInChamber": Transform3D(sh.basis, sh.origin) * Transform3D(Basis(), -PORT), "MagazineLoadingPort": about(Vector3(0.1011, 0.0553, 0), rz(28.0 * flap))}, "parts": {}, "dg": dg,
		"hold": 1.0 if (t > a + 0.01 and u < 0.74) else 0.0, "spot": main * (sh * Vector3(-0.004, 0.0, -0.006)), "hold_mag": 0.0, "spot_mag": Vector3.ZERO}

## The left hand on the pump where the game's clip has it now.
func grip_pump(main: Transform3D) -> Transform3D:
	var s := ap.current_animation_position; var hl := ts.find_bone("hand_L"); var fb := gk.find_bone("Forearm"); var pump := gk.get_bone_pose_position(fb) - gk.get_bone_rest(fb).origin
	seek("reload", 0.0); var rel := main_now().affine_inverse() * ts.get_bone_global_pose(hl); var p0 := gk.get_bone_pose_position(fb) - gk.get_bone_rest(fb).origin; seek("reload", s)
	var g := main * Transform3D(Basis(), pump - p0) * rel; g.basis = g.basis.orthonormalized(); return g

const D_ON := 0.20; const D_AWAY := 0.44; const D_UP := 0.50; const D_IN := 0.86
func drum(t: float) -> Dictionary:
	seek("reload", when(t)); var arms := read_pose(); var main := main_now(); var dg := {}; var grip := grip_pump(main)
	# the drum: unhooked, down and out under the screen; the new one up, tipped, and pushed home
	var away := Vector3(0.02, -0.36, -0.10); var d := Transform3D(); var top := AT.drum_mag as Vector3
	if t > D_ON and t <= D_AWAY: var u := inverse_lerp(D_ON, D_AWAY, t); d = Transform3D(Basis(), Vector3(0, -0.075, 0) * ramp(u, 0.0, 0.45) + (away - Vector3(0, -0.075, 0)) * ramp(u, 0.3, 1.0)) * about(top, rz(-22.0 * ramp(u, 0.35, 1.0)))
	elif t > D_AWAY and t <= D_UP: d = Transform3D(Basis(), away) * about(top, rz(-22.0))
	elif t > D_UP and t <= D_IN: var u := inverse_lerp(D_UP, D_IN, t); d = Transform3D(Basis(), (away - Vector3(0, -0.075, 0)) * (1.0 - ramp(u, 0.0, 0.66)) + Vector3(0, -0.075, 0) * (1.0 - ramp(u, 0.68, 0.95))) * about(top, rz(-22.0 * (1.0 - ramp(u, 0.1, 0.7))))
	var turn := Transform3D(DRUM_TURN * load_hand.basis, Vector3.ZERO)
	var hold := func(x: Transform3D) -> Transform3D: return on_spot(Transform3D(x.basis * turn.basis, Vector3.ZERO), fist, main, main * (x * GRAB))
	var H := Transform3D(); var fw := 1.0
	if t <= D_ON: fw = ramp(t, 0.02, 0.16); H = mix(grip, hold.call(d), ramp(t, 0.02, 0.18)); H.origin += main.basis * Vector3(0, -0.05, -0.04) * sin(PI * ramp(t, 0.02, 0.18))
	elif t <= 0.90: H = hold.call(d)
	else: var k := ramp(t, 0.90, 1.05); fw = 1.0 - k; H = mix(hold.call(d), grip, k); H.origin += main.basis * Vector3(0, -0.05, -0.04) * sin(PI * k)
	if t < 1.05: steady(arms, t); arm("L", arms, H, dg); var miss: Vector3 = (arms[ts.find_bone("hand_L")] as Transform3D).origin - H.origin; if miss.length() > 0.0005 and t > D_ON and t < D_IN: d.origin += main.basis.inverse() * miss; dg.short_L = 0.0      # out of reach, off the screen: it stays in the hand
	return {"arms": arms, "main": main, "f": fist, "f_w": fw, "gun": {"BulletInChamber": d}, "parts": {}, "dg": dg, "hold": 0.0, "spot": Vector3.ZERO, "hold_mag": 1.0 if t > D_ON and t < 0.90 else 0.0, "spot_mag": main * (d * GRAB)}
var GRAB := Vector3(0.075, -0.058, -0.035); var DRUM_TURN := Basis()
