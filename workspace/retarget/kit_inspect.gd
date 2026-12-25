extends "res://kit_game.gd"
## 0.37.0: a look at the gun, one of its own for each: godot --headless --path . -s kit_inspect.gd -- <gun> check | bake <out.json>; or ... -- <gun> sheet <n> <out.png> side|fp|left
## Keyed here on the game's idle pose with kit_game.gd's hand rules and checks. Camera space (the skeleton's): x to the player's LEFT, y up, z forward.
## way: [t, moved by, pitch (+ = muzzle down), yaw (+ = muzzle to the left: its left side shows), roll (+ = left side up)], the gun and the right hand together, about that hand.
## left: [from, there, leaving, home, what, ...]: "off" + where to; "pull" + spot, how far back, part (the hand is on the part itself); "touch" + spot; "lid" (stays on the barrels, which open)
## spin: [from, to, turns, about]: round the trigger finger
const OFF := Vector3(0.10, -0.42, -0.10)
var LOOK := {
	"pistol": {"arms": "pistol", "game": true, "len": 3.0, "way": [[0.0], [0.45, Vector3(0.05, 0.05, -0.02), -12, 38, 22], [1.15, Vector3(0.05, 0.06, -0.02), -16, 44, 26], [1.65, Vector3(0.11, 0.05, 0.02), -14, -38, -30], [2.35, Vector3(0.12, 0.055, 0.02), -18, -44, -34], [3.0]], "left": [[0.0, 0.35, 2.55, 2.95, "off", OFF]]},
	"deagle": {"arms": "pistol", "len": 3.7, "way": [[0.0], [0.4, Vector3(0.04, 0.05, 0.0), -26, 14, 6], [0.95, Vector3(0.04, 0.05, 0.0), -20, 12, 6], [1.45, Vector3(0.07, 0.06, -0.02), -14, 40, 24], [2.0, Vector3(0.09, 0.04, 0.0), -5, 12, 14], [2.75, Vector3(0.09, 0.04, 0.0), -6, 14, 18], [3.7]],
		"left": [[0.0, 0.4, 1.55, 2.05, "off", OFF], [1.6, 2.1, 2.75, 3.15, "pull", Vector3(-0.006, 0.004, 0.212), 0.030, "Slide"]], "spin": [0.38, 0.98, -1.0, Vector3(0.0, -0.058, 0.196)]},
	"machine_pistol": {"arms": "pistol", "len": 3.2, "way": [[0.0], [0.4, Vector3(0.07, 0.07, 0.02), -4, 8, 70], [1.2, Vector3(0.08, 0.08, 0.03), -8, 14, 80], [1.65, Vector3(0.09, 0.0, -0.08), -5, 14, 12], [2.35, Vector3(0.09, 0.0, -0.08), -8, 16, 14], [3.2]],
		"left": [[0.0, 0.4, 1.25, 1.75, "off", OFF], [1.3, 1.8, 2.35, 2.75, "pull", Vector3(-0.021, 0.005, 0.092), 0.036, "Bolt"]]},
	"homemade_pistol": {"arms": "pistol", "len": 3.3, "way": [[0.0], [0.45, Vector3(0.11, 0.05, 0.02), -14, -36, -30], [0.62, Vector3(0.11, 0.035, 0.02), -8, -34, -36], [0.76, Vector3(0.11, 0.055, 0.02), -16, -37, -28], [0.90, Vector3(0.11, 0.035, 0.02), -8, -34, -36], [1.05, Vector3(0.11, 0.05, 0.02), -14, -36, -30], [1.6, Vector3(0.09, 0.03, 0.0), -8, 14, 14], [2.4, Vector3(0.09, 0.03, 0.0), -8, 16, 16], [3.3]],
		"left": [[0.0, 0.4, 1.2, 1.7, "off", OFF], [1.25, 1.75, 2.35, 2.75, "pull", Vector3(-0.004, 0.011, 0.212), 0.018, "Striker"]]},
	# 0.37.0's guns
	"duty_pistol": {"arms": "pistol", "len": 3.4, "way": [[0.0], [0.4, Vector3(0.10, 0.05, 0.02), -10, -30, -34], [1.1, Vector3(0.11, 0.055, 0.02), -14, -36, -42], [1.6, Vector3(0.08, 0.05, -0.02), -30, 10, 10], [2.45, Vector3(0.09, 0.04, 0.0), -8, 16, 18], [3.4]],
		"left": [[0.0, 0.4, 1.3, 1.8, "off", OFF], [1.35, 1.85, 2.45, 2.85, "pull", Vector3(-0.004, 0.0, 0.165), 0.028, "Slide"]]},
	"battle_rifle": {"arms": "rifle", "glb": MOD + "battle_rifle/battle_rifle.glb", "fit": [0.922308, 0.161423, 0.0], "size": 0.976192, "curl": 1.45, "len": 3.9, "way": [[0.0], [0.55, Vector3(0.02, 0.05, 0.02), -30, 14, 30], [1.3, Vector3(0.02, 0.055, 0.02), -34, 17, 36], [2.0, Vector3(0.14, 0.03, 0.06), -12, -26, -26], [2.95, Vector3(0.14, 0.035, 0.06), -15, -30, -32], [3.9]], "left": [[0.05, 0.45, 2.95, 3.55, "off", OFF]]},
	"pump_shotgun": {"arms": "shotgun", "len": 3.7, "hand": Vector3(0.0, -0.0220, 0.7800), "sit": Vector3(0.003, 0.012, 0.008), "way": [[0.0], [0.5, Vector3(0.03, 0.045, 0.03), -22, 28, 20], [1.2, Vector3(0.03, 0.05, 0.03), -26, 32, 24], [1.85, Vector3(0.11, 0.03, 0.05), -10, -22, -46], [2.8, Vector3(0.12, 0.035, 0.05), -13, -26, -54], [3.7]], "left": [[1.15, 1.70, 2.75, 3.4, "off", OFF]]},
	# 0.38.0's guns
	"ak47": {"arms": "rifle", "glb": MOD + "ak47/ak47.glb", "fit": [0.722189, 0.161423, 0.0], "size": 0.976192, "len": 3.8, "way": [[0.0], [0.5, Vector3(0.05, 0.03, 0.05), -22, 22, 34], [1.3, Vector3(0.05, 0.035, 0.05), -27, 28, 42], [1.95, Vector3(0.10, 0.03, 0.05), -12, -28, -32], [2.85, Vector3(0.10, 0.035, 0.05), -17, -33, -38], [3.8]], "left": [[0.05, 0.45, 2.85, 3.45, "off", OFF]]},
	"magnum": {"arms": "pistol", "len": 4.0, "way": [[0.0], [0.45, Vector3(0.05, 0.05, 0.0), -34, -20, -14], [1.1, Vector3(0.05, 0.055, 0.0), -40, -26, -18], [1.6, Vector3(0.05, 0.05, 0.0), -20, 8, 6], [2.35, Vector3(0.05, 0.06, -0.02), -16, 40, 24], [3.2, Vector3(0.05, 0.065, -0.02), -22, 47, 30], [4.0]], "left": [[0.0, 0.4, 3.2, 3.75, "off", OFF]], "spin": [1.35, 2.0, 1.0, Vector3(0.0, -0.058, 0.196)]},
	"navy_revolver": {"arms": "pistol", "len": 3.9, "way": [[0.0], [0.4, Vector3(0.05, 0.05, 0.0), -26, 12, 6], [0.95, Vector3(0.05, 0.05, 0.0), -20, 10, 6], [1.5, Vector3(0.05, 0.06, -0.02), -14, 42, 22], [2.2, Vector3(0.05, 0.065, -0.02), -18, 47, 26], [2.7, Vector3(0.10, 0.05, 0.02), -14, -34, -26], [3.15, Vector3(0.10, 0.055, 0.02), -17, -38, -30], [3.9]], "left": [[0.0, 0.4, 3.15, 3.7, "off", OFF]], "spin": [0.38, 0.98, -1.0, Vector3(0.0, -0.052, 0.222)]},
	"crossbow": {"arms": "rifle", "glb": MOD + "crossbow/crossbow.glb", "fit": [0.65076, 0.1614, 0.0], "size": 0.976192, "len": 3.8, "way": [[0.0], [0.55, Vector3(0.05, 0.03, 0.05), -10, 12, 28], [1.35, Vector3(0.05, 0.035, 0.05), -12, 15, 34], [2.0, Vector3(0.12, 0.02, 0.06), -14, -20, -30], [2.85, Vector3(0.12, 0.025, 0.06), -18, -24, -36], [3.8]], "left": [[0.05, 0.45, 2.85, 3.45, "off", OFF]]},
	"hunting_rifle": {"arms": "rifle", "glb": MOD + "hunting_rifle/hunting_rifle.glb", "fit": [0.96705, 0.1614, 0.0], "size": 0.976192, "curl": 1.45, "len": 4.0, "way": [[0.0], [0.55, Vector3(0.12, 0.03, 0.06), -12, -28, -22], [1.4, Vector3(0.12, 0.035, 0.06), -16, -32, -28], [2.1, Vector3(0.03, 0.05, 0.02), -34, 14, 24], [3.0, Vector3(0.03, 0.055, 0.02), -38, 17, 30], [4.0]], "left": [[0.05, 0.45, 3.0, 3.6, "off", OFF]]},
	"typewriter": {"arms": "rifle", "glb": MOD + "typewriter/typewriter.glb", "fit": [0.723, 0.1614, 0.0], "size": 0.976192, "len": 3.7, "way": [[0.0], [0.5, Vector3(0.05, 0.04, 0.05), -20, 24, 30], [1.25, Vector3(0.05, 0.045, 0.05), -24, 28, 36], [1.9, Vector3(0.12, 0.03, 0.05), -12, -28, -34], [2.75, Vector3(0.12, 0.035, 0.05), -16, -32, -40], [3.7]], "left": [[0.05, 0.45, 2.75, 3.35, "off", OFF]]},
	"heavy_mg": {"arms": "rifle", "glb": MOD + "heavy_mg/heavy_mg.glb", "fit": [0.89286, 0.1614, 0.0], "size": 0.976192, "len": 4.3, "way": [[0.0], [0.65, Vector3(0.12, 0.03, 0.06), -10, -18, -24], [1.55, Vector3(0.12, 0.035, 0.06), -13, -21, -28], [2.3, Vector3(0.03, 0.05, 0.03), -16, 20, 20], [3.2, Vector3(0.03, 0.055, 0.03), -20, 24, 24], [4.3]], "left": [[0.05, 0.5, 3.2, 3.9, "off", OFF]]},
	"rifle": {"arms": "rifle", "game": true, "len": 3.6, "way": [[0.0], [0.55, Vector3(0.03, 0.03, 0.02), -16, 30, 18], [1.4, Vector3(0.03, 0.035, 0.02), -20, 35, 22], [2.0, Vector3(0.13, 0.02, 0.05), -16, -28, -34], [2.8, Vector3(0.14, 0.025, 0.05), -20, -32, -40], [3.6]], "left": [[1.35, 1.75, 2.8, 3.3, "off", OFF]]},
	"ar15": {"arms": "rifle", "len": 3.7, "way": [[0.0], [0.5, Vector3(0.06, 0.03, 0.05), -26, 6, -16], [1.25, Vector3(0.06, 0.035, 0.05), -30, 8, -20], [1.85, Vector3(0.04, 0.03, 0.03), -12, 28, 34], [2.8, Vector3(0.04, 0.035, 0.03), -16, 32, 38], [3.7]], "left": [[0.05, 0.4, 2.8, 3.4, "off", OFF]]},
	"smg": {"arms": "rifle", "len": 3.5, "way": [[0.0], [0.45, Vector3(0.10, 0.03, 0.04), -10, -30, -36], [1.2, Vector3(0.11, 0.035, 0.04), -14, -34, -42], [1.75, Vector3(0.06, 0.02, 0.10), -6, 12, 12], [2.55, Vector3(0.06, 0.02, 0.10), -8, 14, 14], [3.5]],
		"left": [[0.0, 0.4, 1.3, 1.8, "off", OFF], [1.35, 1.88, 2.5, 3.0, "pull", Vector3(-0.0175, 0.026, 0.266), 0.040, "Bolt"]]},
	"lmg": {"arms": "rifle", "len": 4.2, "way": [[0.0], [0.6, Vector3(0.02, 0.055, 0.02), -14, 20, 16], [1.05, Vector3(0.02, 0.03, 0.02), -9, 20, 18], [1.6, Vector3(0.02, 0.06, 0.02), -18, 25, 20], [2.4, Vector3(0.12, 0.03, 0.06), -12, -18, -26], [3.2, Vector3(0.12, 0.035, 0.06), -15, -21, -30], [4.2]], "left": [[1.6, 2.1, 3.2, 3.85, "off", OFF]]},
	"dks501": {"arms": "rifle", "len": 4.0, "way": [[0.0], [0.6, Vector3(0.10, 0.045, 0.06), -10, -24, -14], [1.5, Vector3(0.11, 0.05, 0.06), -13, -28, -18], [2.2, Vector3(0.03, 0.03, 0.03), -34, 18, 26], [3.05, Vector3(0.03, 0.035, 0.03), -37, 21, 30], [4.0]], "left": [[0.05, 0.5, 3.0, 3.65, "off", OFF]]},
	"shotgun": {"arms": "shotgun", "game": true, "len": 3.4, "way": [[0.0], [0.55, Vector3(0.08, 0.05, 0.05), -20, -16, -72], [1.4, Vector3(0.09, 0.055, 0.05), -24, -19, -80], [2.0, Vector3(0.03, 0.03, 0.02), -12, 28, 18], [2.6, Vector3(0.03, 0.035, 0.02), -15, 32, 21], [3.4]], "left": [[0.0, 0.4, 2.5, 3.1, "off", OFF]]},
	"sawn_off": {"arms": "shotgun", "len": 3.4, "way": [[0.0], [0.45, Vector3(0.05, 0.05, 0.05), -4, 8, -14], [1.0, Vector3(0.05, 0.03, 0.05), -1, 6, -14], [1.9, Vector3(0.05, 0.035, 0.05), 0, 9, -18], [2.25, Vector3(0.04, 0.05, 0.03), -14, 4, -6], [2.7, Vector3(0.03, 0.03, 0.02), -8, 16, 10], [3.4]], "left": [], "lid": [0.4, 0.75, 2.05, 2.25]},
}
const RIFLES := {"rifle": [Vector3.ZERO, "", 0.0], "ar15": ["ar15_clips.json", "ar15/ar15.glb"], "smg": ["smg_clips.json", "smg/ga_smg.glb"], "lmg": ["lmg_clips.json", "lmg/lmg.glb"], "dks501": ["sniper_clips.json", "sniper_rifle/sniper_rifle.glb"]}
const MOD := "/home/user/ga/gun_attachments/guns/"
var L: Dictionary; var scale_of := {"ar15": 0.0, "smg": 0.0}

func setup(g: String) -> void:
	L = LOOK[g].duplicate(); if OS.get_environment("NOSPIN") != "": L.erase("spin")      # <gun>_stock.json: with a stock on, nothing twirls
	ARMS["rifle"] = {"base": "Base_Rifle.glb", "idle": "Rifle_Idle.glb", "reload": "Rifle_Reload.glb", "muzzle": Vector3(-0.13, -0.05, 0.9), "held": 0.5, "hand_z": 0.0, "real": 0.9}
	if not GUNS.has(g): GUNS[g] = {"arms": L.arms, "hand": L.get("hand", Vector3.ZERO), "sit": L.get("sit", Vector3.ZERO), "file": L.get("file", g if L.arms != "rifle" else "sawn_off")}
	var glb: String = L.get("glb", ""); if RIFLES.has(g) and g != "rifle": glb = MOD + String(RIFLES[g][1])
	if glb != "": OS.set_environment("GLB", glb)
	await super.setup(g); G["pump"] = false; home_clip = "idle"; length = L.len; step_max = 0.11
	if L.get("game", false): fit = Transform3D(); ours.free(); ours = Node3D.new(); root.add_child(ours)
	elif L.arms == "rifle":
		var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MOD + ("sniper_rifle/" if g == "dks501" else g + "/") + String(RIFLES[g][0]))) if RIFLES.has(g) else {"fit": L.fit}
		var s: float = L.get("size", SIZES.get(g, 1.0)); fit = Transform3D(Basis(Vector3.UP.cross(Vector3.LEFT), Vector3.UP, Vector3.LEFT).scaled(Vector3.ONE * s), Vector3(j.fit[0], j.fit[1], j.fit[2])); sc = s; ours.transform = fit
	for m: MeshInstance3D in game.find_children("*", "MeshInstance3D", true, false):
		if m.name != &"ArmsMesh" and not ours.is_ancestor_of(m): m.visible = L.get("game", false)
	for m in ours.find_children("Spent*", "MeshInstance3D", true, false): (m as Node3D).visible = false
	seek("idle", 0.0); for i in ts.get_bone_count(): idle_g[i] = ts.get_bone_global_pose(i)
const SIZES := {"smg": 0.976192, "ar15": 0.0499256, "lmg": 0.976192, "dks501": 0.0133037}

func way(t: float) -> Array:
	var W: Array = (L.way as Array).map(func(r: Array) -> Array: return r if r.size() > 1 else [r[0], Vector3.ZERO, 0, 0, 0]); var k := 0
	while k < W.size() - 2 and t > float(W[k + 1][0]): k += 1
	var a: Array = W[k]; var b: Array = W[k + 1]; var p: Array = W[maxi(k - 1, 0)]; var n: Array = W[mini(k + 2, W.size() - 1)]; var h := float(b[0]) - float(a[0]); var u := clampf((t - float(a[0])) / h, 0.0, 1.0); var out := []
	for i in range(1, 5):      # smooth through the keys, standing still at both ends, never past a key
		var va: Variant = (b[i] - p[i]) / maxf(float(b[0]) - float(p[0]), 0.01) * h if k > 0 else a[i] * 0.0; var vb: Variant = (n[i] - a[i]) / maxf(float(n[0]) - float(a[0]), 0.01) * h if k < W.size() - 2 else a[i] * 0.0
		va = lim(va, a[i], b[i], p[i]); vb = lim(vb, a[i], b[i], n[i])
		var u2 := u * u; var u3 := u2 * u; out.append(a[i] * (2 * u3 - 3 * u2 + 1) + va * (u3 - 2 * u2 + u) + b[i] * (3 * u2 - 2 * u3) + vb * (u3 - u2))
	return out
func lim(v: Variant, a: Variant, b: Variant, o: Variant) -> Variant:      # the slope at a key: none where the way turns back
	if v is Vector3: return Vector3(lim(v.x, a.x, b.x, o.x), lim(v.y, a.y, b.y, o.y), lim(v.z, a.z, b.z, o.z))
	var d := float(b) - float(a); return 0.0 if float(v) * d <= 0.0 else signf(d) * minf(absf(v), absf(d) * 2.0)

func pose(t: float) -> Dictionary:
	seek("idle", 0.0); var arms := read_pose(); var m0 := main_now(); var dg := {}; var hl := ts.find_bone("hand_L"); var hr := ts.find_bone("hand_R"); var piv: Vector3 = (arms[hr] as Transform3D).origin
	var w := way(t); var R := Basis(Vector3.UP, deg_to_rad(w[2])) * Basis(Vector3.RIGHT, deg_to_rad(w[1])) * Basis(Vector3.BACK, deg_to_rad(w[3])); var mv := Transform3D(Basis(), w[0]) * about(piv, R); var main := mv * m0
	arm("R", arms, mv * (arms[hr] as Transform3D), dg)
	var parts := {}; var lid := Transform3D()
	if L.has("lid"):
		var q: Array = L.lid; var o := ramp(t, q[0], q[1]) * (1.0 - pow(clampf(inverse_lerp(q[2], q[3], t), 0, 1), 2.0)); lid = about(HINGE, Basis(Vector3.RIGHT, deg_to_rad(-OPEN) * o)); parts = {"Barrels": lid, "Cartridges": lid}
	var on := mv * (m0 * fit * lid * (m0 * fit).affine_inverse()) * (idle_g[hl] as Transform3D); on.basis = on.basis.orthonormalized(); var H := on; var fw := 0.0; var hold := 0.0; var spot := Vector3.ZERO
	for q: Array in L.left:
		var k := pulse(t, q[0], q[1], q[2], q[3]); if k <= 0.0: continue
		if q[4] == "off": var away := Transform3D((idle_g[hl] as Transform3D).basis, (idle_g[hl] as Transform3D).origin + (q[5] as Vector3)); H = mix(H, away, k)
		else:
			var pull: float = q[6]; var t2 := lerpf(q[1], q[2], 0.25); var t3 := lerpf(q[1], q[2], 0.5); var by := pulse(t, t2, t3, float(q[2]) - 0.02, float(q[2]) + 0.05) * pull; var back := Vector3(0, 0, by); parts[q[7]] = Transform3D(Basis(), back)
			if q[7] == "Slide": parts["Hammer"] = about(Vector3(0, -0.0225, 0.2385), Basis(Vector3.RIGHT, deg_to_rad(65.0) * minf(1.0, by / 0.012)))
			var at := main * fit * ((q[5] as Vector3) + back); if t > q[2]: at = main * fit * ((q[5] as Vector3) + Vector3(-0.02, 0.01, pull * (1.0 + 0.4 * ramp(t, q[2], q[3]))))
			H = mix(H, on_spot(Transform3D(pull_hand.basis, Vector3.ZERO), pull_f, main, at), k); fw = k; H.origin += main.basis * Vector3(-0.02, 0.0, -0.05) * sin(PI * clampf(inverse_lerp(q[0], q[1], t), 0.0, 1.0))
			if t > q[1] and t < q[2]: hold = 1.0; spot = main * fit * ((q[5] as Vector3) + back)
	arm("L", arms, H, dg)
	var loose := 0.0
	if L.has("spin"):      # round the trigger finger, the other fingers open
		var q: Array = L.spin; var k := clampf(inverse_lerp(q[0], q[1], t), 0.0, 1.0); var ang := TAU * float(q[2]) * (k * k * (3.0 - 2.0 * k) * 0.5 + k * 0.5); loose = pulse(t, float(q[0]) - 0.10, float(q[0]) + 0.05, float(q[1]) - 0.10, float(q[1]) + 0.06)
		if k > 0.0 and k < 1.0: main = main * fit * about(q[3], Basis(Vector3.RIGHT, -ang)) * fit.affine_inverse()
	for s in ["L", "R"]: if String("short_" + s) in dg and s == "L" and pulse(t, 0, 0.01, 99, 100) > 0 and hold < 1.0 and (L.left as Array).any(func(q: Array) -> bool: return q[4] == "off" and t > q[0] and t < q[3]): dg["short_L"] = 0.0      # on its way out of the picture
	return {"arms": arms, "main": main, "f": pull_f, "f_w": fw, "loose": loose, "gun": {}, "parts": parts, "dg": dg, "hold": hold, "spot": spot, "hold_mag": 0.0, "spot_mag": Vector3.ZERO, "slip_ok": loose > 0.0, "t": t}

func write_pose(p: Dictionary) -> void:
	super.write_pose(p)
	if L.has("curl"):      # a fist made for a pistol grip, closed further round a straight stock while the gun is turned to be seen
		var w := pulse(float(p.get("t", 0.0)), 0.05, 0.5, length - 0.6, length - 0.05); for f in ["f_middle", "f_ring", "f_pinky", "f_index"]: for n in 3: var i := ts.find_bone("%s_0%d_R" % [f, n + 1]); var a := ts.get_bone_rest(i).basis.get_rotation_quaternion(); var b := ts.get_bone_pose_rotation(i); ts.set_bone_pose_rotation(i, a.slerp(b, lerpf(1.0, float(L.curl) if f != "f_index" else 1.0, w)))
	if float(p.get("loose", 0.0)) > 0.0:
		for f in ["f_middle_01", "f_middle_02", "f_ring_01", "f_ring_02", "f_pinky_01", "f_pinky_02"]:
			var i := ts.find_bone(f + "_R"); ts.set_bone_pose_rotation(i, ts.get_bone_pose_rotation(i).slerp(ts.get_bone_rest(i).basis.get_rotation_quaternion(), 0.75 * float(p.loose)))
func times() -> Array: var n := roundi(length * 24.0) + 1; return range(n).map(func(k: int) -> float: return length * k / (n - 1))
func check() -> bool:
	if not L.has("spin"): return super.check()
	var q: Array = L.spin; L.erase("spin"); var good := super.check(); L["spin"] = q; return good      # the gun leaves the palm in the spin, and only then

func bake(path: String) -> void:
	var rows := {}; var moves := {}; var T := times(); var F := fit
	for t: float in T:
		var p := pose(t); write_pose(p)
		for part: String in p.parts:
			var d: Transform3D = F * (p.parts[part] as Transform3D) * F.affine_inverse(); var q := d.basis.get_rotation_quaternion()
			(moves.get_or_add(part.to_lower(), []) as Array).append_array([q.x, q.y, q.z, q.w, d.origin.x, d.origin.y, d.origin.z].map(func(v: float) -> float: return snappedf(v, 0.00001)))
		for part: String in moves: while (moves[part] as Array).size() < 7 * (T.find(t) + 1): (moves[part] as Array).append_array([0, 0, 0, 1, 0, 0, 0])
		for sk: Skeleton3D in [ts, gk]:
			for i in sk.get_bone_count():
				if sk == gk and i != mb: continue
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
		for q: Quaternion in rs: for v in [q.x, q.y, q.z, q.w]: b.r.append(snappedf(v, 0.0001))
		for v3: Vector3 in ps: for v in [v3.x, v3.y, v3.z]: b.p.append(snappedf(v, 0.0001))
		bones[key] = b
	for part: String in moves:      # a part that starts to move late: still until then
		var n: int = moves[part].size() / 7; if n < T.size(): var pad := []; for i in T.size() - n: pad.append_array([0, 0, 0, 1, 0, 0, 0]); moves[part] = pad + moves[part]
	var out := {"_about": "A look at the gun, made with kit_inspect.gd on the game's own %s arms; inspect.gd lays it over the game's animations. moves: a part's turn and place on the gun bone, per key." % L.arms, "layer": {"keys": T.size(), "length": length, "bones": bones, "moves": moves, "riders": L.has("lid")}}
	var f := FileAccess.open(path, FileAccess.WRITE); f.store_string(JSON.stringify(out)); f.close(); print("  baked ", path)
