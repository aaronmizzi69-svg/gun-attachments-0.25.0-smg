extends "res://kit_inspect.gd"
## 0.37.0: a reload for an EMPTY gun out of one that is there already (rifle, ar15): the same change in a little less time, then the left hand slaps the bolt catch.
## godot --headless --path . -s kit_empty.gd -- rifle|ar15 check | bake <out.json>; or sheet <n> <out.png> fp|side
## from: the file, until: its share of the clip when the new magazine is in, at: when that is now, tap: the hand's spot on the receiver's left side (gun bone: x muzzle, y up, z right)
const SRC := {"rifle": {"from": "rifle/rifle_clips.json", "until": 0.78, "at": 0.65, "tap": Vector3(0.115, 0.13, -0.05)}, "ar15": {"from": "ar15/ar15_clips_3.json", "until": 0.78, "at": 0.65, "tap": Vector3(0.115, 0.13, -0.05)}}
var E: Dictionary; var clip: Dictionary; var src_file: Dictionary
func setup(g: String) -> void:
	await super.setup(g); E = SRC[g]; src_file = JSON.parse_string(FileAccess.get_file_as_string(MOD + String(E.from))); clip = src_file.clips.reload; L = {"arms": "rifle", "len": 0.0, "way": [[0.0], [1.0]], "left": []}; length = ap.get_animation("reload").length
	step_max = 0.12      # the magazine hand below the picture, a little quicker than in the file it comes from
	seek("idle", 0.0); var gi := main_now().affine_inverse(); print("right hand on the gun bone ", gi * ts.get_bone_global_pose(ts.find_bone("hand_R")).origin, " left ", gi * ts.get_bone_global_pose(ts.find_bone("hand_L")).origin)
func from_file(u: float) -> void:
	var n := int(clip.keys); var x := clampf(u, 0.0, 1.0) * (n - 1); var k := mini(int(x), n - 2)
	for key: String in clip.bones:
		var q := key.split("/"); var sk := ts if q[0] == "arms" else gk; var i := sk.find_bone(q[1]); var r: Array = clip.bones[key].r; var p: Array = clip.bones[key].p
		var a := k if r.size() > 4 else 0; var b := k if p.size() > 3 else 0; var c := 1 if r.size() > 4 else 0; var d := 1 if p.size() > 3 else 0
		sk.set_bone_pose_rotation(i, Quaternion(r[a * 4], r[a * 4 + 1], r[a * 4 + 2], r[a * 4 + 3]).normalized().slerp(Quaternion(r[(a + c) * 4], r[(a + c) * 4 + 1], r[(a + c) * 4 + 2], r[(a + c) * 4 + 3]).normalized(), x - k)); sk.set_bone_pose_position(i, Vector3(p[b * 3], p[b * 3 + 1], p[b * 3 + 2]).lerp(Vector3(p[(b + d) * 3], p[(b + d) * 3 + 1], p[(b + d) * 3 + 2]), x - k))
func pose(t: float) -> Dictionary:
	var u := t / length; var s: float = u / float(E.at) * float(E.until) if u < float(E.at) else lerpf(E.until, 1.0, ramp(u, float(E.at) + 0.18, 0.97)); from_file(s)
	var arms := read_pose(); var main := main_now(); var dg := {}; var hl := ts.find_bone("hand_L"); var hr := ts.find_bone("hand_R"); var a: float = E.at; var w := pulse(u, a - 0.02, a + 0.12, a + 0.20, 0.99)
	var kick := pulse(u, a + 0.115, a + 0.14, a + 0.15, a + 0.26); var jolt := Transform3D(Basis(), Vector3(-0.012, 0.004, 0.0) * kick) * about((arms[hr] as Transform3D).origin, Basis(Vector3.BACK, deg_to_rad(-3.0) * kick)); main = jolt * main
	arm("R", arms, jolt * (arms[hr] as Transform3D), dg)
	if w > 0.0:      # an open hand, flat on the receiver's side, drawn back a little before it lands
		var out_by := 0.05 * (1.0 - ramp(u, a + 0.09, a + 0.125)) + 0.05 * ramp(u, a + 0.17, a + 0.25); var at := main * ((E.tap as Vector3) + Vector3(0, 0, -out_by))
		var flat := Transform3D(pull_hand.basis, Vector3.ZERO); var H := mix(arms[hl], on_spot(flat, open_hand(), main, at), w); arm("L", arms, H, dg)
	return {"arms": arms, "main": main, "f": open_hand(), "f_w": w, "loose": 0.0, "gun": {}, "parts": {}, "dg": dg, "hold": 1.0 if u > a + 0.13 and u < a + 0.16 else 0.0, "spot": main * (E.tap as Vector3), "hold_mag": 0.0, "spot_mag": Vector3.ZERO}
var _open := {}
func open_hand() -> Dictionary:
	if _open.is_empty():
		for f: String in FINGERS: var i := ts.find_bone(f + "_L"); _open[f] = (pull_f[f] as Quaternion).slerp(ts.get_bone_rest(i).basis.get_rotation_quaternion(), 0.6)
	return _open
func times() -> Array: return range(KEYS).map(func(k: int) -> float: return length * k / (KEYS - 1))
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
	var out := src_file.duplicate(); out["_about"] = String(src_file._about) + " The empty one: kit_empty.gd."; out["when"] = "empty"; out["clips"] = {"reload": {"length": 0.0, "keys": KEYS, "bones": bones}}
	var f := FileAccess.open(path, FileAccess.WRITE); f.store_string(JSON.stringify(out)); f.close(); print("  baked ", path)
