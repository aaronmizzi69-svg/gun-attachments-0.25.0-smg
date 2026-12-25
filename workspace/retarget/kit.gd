extends SceneTree
## One tool for every gun's first-person clips: an animated gun + arms from someone else -> the game's rifle
## arms (Base_Rifle.glb) holding one of Gun Attachments' guns. The hand fixes found on the SMG (0.25.0) are
## built in here, so every gun gets them without asking:
##   1. ANATOMY   a source bone's turn is carried over by the hand's shape (wrist, knuckles, thumb side), not by
##                the two rigs' bone axes. (Trial: fingers bent the wrong way.)
##   2. CONTACT   what is placed is the spot between thumb and index finger, on the same spot of our gun; the
##                hand hangs off it at its real size. (Trial: the hand floated 8 cm off a smaller magazine.)
##   3. ARM MATHS the forearm's swing starts from where the upper arm's swing has taken it. (Trial: creased wrist.)
##   4. ELBOW     falls in line behind the hand once it is off the handguard, not forward.
##   5. TWIST     the wrist never turns past WRIST_MAX from the idle grip; the forearm takes the rest.
##   7. BEND      the wrist never bends past BEND_MAX: the hand turns back about the spot it holds.
##   8. REACH     where our arm is too short the magazine stays in the hand.
##   9. HANDLE    (0.27.0) the fingertips are measured on the bolt's handle and stay on it while it moves; the right hand
##                may leave the grip for it, with the same fixes as the left one.
##   6. GRIP      starts and ends on the game's own idle grip, and the right hand never leaves the gun but for 9.
## check() measures 2-6 on every key and says FAIL if one is broken; bake() refuses to write then.
##
## godot --headless --path . -s kit.gd -- <gun> check | bake <out.json>
## xvfb-run -a godot --path . --rendering-driver opengl3 --audio-driver Dummy -s kit.gd -- <gun> sheet <clip> <n> <out.png> [side|right|fp]

## 0.28.0: VARIETY. A second or third version of a gun's reload is an entry with "of": the gun it is for (it takes that
## gun's settings and changes some). Skinned sources (guns that are bones): the barrel's way and the magazine are
## measured on their vertices. arms "pistol": the same on the game's pistol arms.
const ARMS := {"rifle": ["Base_Rifle.glb", "Rifle_Idle.glb", "ChargeHandle"], "pistol": ["game/Base_Pistol.glb", "game/pistol_idle_loop.glb", "Slide"]}
const FINGERS := ["thumb1", "thumb2", "thumb3", "index1", "index2", "index3", "middle1", "middle2", "middle3", "ring1", "ring2", "ring3", "pinky1", "pinky2", "pinky3"]
const OUR_FINGER := {"thumb": "thumb_0", "index": "f_index_0", "middle": "f_middle_0", "ring": "f_ring_0", "pinky": "f_pinky_0"}
const WRIST_MAX := deg_to_rad(180.0)      # the game's own reload goes this far
const UPPER_TWIST := 0.35
const FADE := [0.02, 0.12]                # metres the source hand is off its idle grip: ours still on the game's .. on the source's
const BEND_MAX := deg_to_rad(75.0)         # wrist against the forearm
const TIGHT := 1.0                        # share of the source's gun movement

# name patterns of each source rig. %s = side
const RIGS := {
	"dj": {"L": "L", "R": "R", "arm": "%s_arm_", "elbow": "%s_elbow_", "wrist": "%s_wrist_", "thumb": "%s_thumb#_", "index": "%s_point#_", "middle": "%s_middle#_", "ring": "%s_ring#_", "pinky": "%s_pink#_", "tip": "%s_@_", "unit": 0.01},
	"m4": {"L": "Left", "R": "Right", "arm": "%sArm_", "elbow": "%sForeArm_", "wrist": "%sHand_", "thumb": "%sHandThumb#_", "index": "%sHandIndex#_", "middle": "%sHandMiddle#_", "ring": "%sHandRing#_", "pinky": "%sHandPinky#_", "unit": 1.0},
	"manny": {"L": "l", "R": "r", "arm": "upperarm_%s_0", "elbow": "lowerarm_%s_0", "wrist": "hand_%s_", "thumb": "thumb_0#_%s_", "index": "index_0#_%s_", "middle": "middle_0#_%s_", "ring": "ring_0#_%s_", "pinky": "pinky_0#_%s_", "unit": 0.4375},
	"beretta": {"L": "L", "R": "R", "arm": "%s_arm_", "elbow": "%s_elbow_", "wrist": "%s_wrist_", "thumb": "%s_thumb#_", "index": "%s_point#_", "middle": "%s_middle#_", "ring": "%s_ring#_", "pinky": "%s_pink#_", "unit": 1.0},
	# Cransh: every finger starts with a bone at the wrist, the joints are the ones after it
	"cransh": {"L": "L", "R": "R", "arm": "UpArm_%s", "elbow": "Forearm_%s", "wrist": "Hand_%s", "thumb": ["Bone_%s.020", "Bone_%s.021", "Bone_%s.022"], "index": ["Bone_%s.005", "Bone_%s.006", "Bone_%s.007"], "middle": ["Bone_%s.009", "Bone_%s.010", "Bone_%s.011"], "ring": ["Bone_%s.013", "Bone_%s.014", "Bone_%s.015"], "pinky": ["Bone_%s.017", "Bone_%s.018", "Bone_%s.019"], "unit": 0.48, "skinned": true},
	"just": {"L": "L", "R": "R", "arm": "Upperarm.%s", "elbow": "Forearm.%s", "wrist": "Hand.%s", "thumb": ["Thumb.%s.001", "Thumb.%s.002", "Thumb.%s.003"], "index": ["Index.%s.004", "Index.%s.005", "Index.%s.006"], "middle": ["Middle.%s.001", "Middle.%s.002", "Middle.%s.003"], "ring": ["Ring.%s.001", "Ring.%s.002", "Ring.%s.003"], "pinky": ["Pinky.%s.001", "Pinky.%s.002", "Pinky.%s.003"], "unit": 1.0, "skinned": true},
}
# ref: [animation, second] of the source's idle grip. mag_box: the source's magazine in its gun's space (low, high);
# our_mag: ours. scale: source gun space -> ours. fit: how the mod puts the gun on the rifle's bone.
# clips: name -> [animation, first second, last, length in the game (0 = the game's), keys, metres it comes up from below]
# lid, our_lid, hinge: the source's feed cover, ours, and where ours turns (our gun's space). It rides on the unused DustCover bone.
# touch: [animation, in from, in by, out from, out by, "mag"/"gun"/"lid", metres]: moves the hand to sit right on ours ("lid": from their hinge to ours, plus metres)
# show: [animation, in from, in by, out from, out by, metres, degrees rolled (minus: to the left)]: gun and hands held out there (x left, y up, z ahead), to be seen
# bolt: node = the source's, part = ours, knob = where the fingers hold ours, pull = how far back ours goes (our gun's
#   space, +z), full = the source's (metres), hand, hold = [animation, in from, in by, out from, out by]: the fingers go to our knob and stay on it. It rides on the unused ChargeHandle bone.
#   A clip called "bolt" is no clip of the game's: the mod lays it over whatever plays (guns/pose_layer.gd).
const GUNS := {
	"lmg": {"src": "src_lmg.glb", "rig": "dj", "gun": "LMG", "mag": "mag", "ref": ["allanims", 0.0],
		"ours": "ga_lmg.glb", "our_mag": ["Magazine"], "lid": "lid_2", "our_lid": "Cover", "hinge": Vector3(0.0, 0.0308, 0.5053), "scale": 0.0073976, "fit": ["hand", Vector3(0.0, -0.1141, 0.6732)],
		"clips": {"reload": ["allanims", 1.2, 4.9, 5.25, 105], "draw": ["allanims", 7.97, 8.5, 0.8, 32, 0.42]},
		# our box hangs lower under its belt
		"touch": [["allanims", 1.4, 1.6, 1.8, 2.0, "lid", Vector3.ZERO], ["allanims", 1.95, 2.15, 2.95, 3.15, "mag", Vector3(0.0, -0.075, 0.0)], ["allanims", 3.95, 4.15, 4.35, 4.5, "lid", Vector3.ZERO]],
		"credit": "\"LMG animated\" by DJMaesen (CC-BY-4.0)"},
	"sniper": {"src": "src_sniper.glb", "rig": "dj", "gun": "sniper", "mag": "mag", "ref": ["allanims", 0.0],
		"ours": "ga_sniper.glb", "our_mag": ["sniper_magazine", "sniper_bullet"], "scale": 0.5952, "fit": ["long", 0.038, 12.371, -50.0],
		"clips": {"reload": ["allanims", 1.95, 3.5, 0.0, 64], "draw": ["allanims", 6.3, 6.83, 0.0, 28, 0.45], "bolt": ["allanims", 0.2, 1.95, 1.15, 44]}, "touch": [],
		"show": [["allanims", 0.4, 0.8, 1.5, 1.9, Vector3(0.05, 0.03, 0.03), -38.0]],
		# the knob is small and close to the gun: held from 3 cm further out, so no finger goes through the receiver
		"bolt": {"node": "bolt", "part": "sniper_bolt", "knob": Vector3(3.6, 3.2, -23.6), "pull": 5.8, "full": 0.10, "hand": "R", "hold": [["allanims", 0.5, 0.85, 1.58, 1.8]]},
		"credit": "\"sniper animated\" by DJMaesen (CC-BY-4.0)"},
	# its magazine shows only under the grip; the pull handle under the rear sight goes back with the bolt
	"smg": {"src": "smg_src.glb", "rig": "dj", "gun": "smg", "mag": "mag", "ref": ["allanims", 0.0],
		"ours": "ga_smg.glb", "our_mag": ["Magazine"], "scale": 0.006767, "fit": ["hand", Vector3(0.0, -0.0489, 0.1886)],
		"clips": {"reload": ["allanims", 0.2, 2.9, 0.0, 64], "draw": ["allanims", 5.4, 6.9, 0.8, 36]},
		"touch": [["allanims", 0.35, 0.75, 1.72, 2.0, "mag", Vector3(0.0, -0.046, 0.0)]],
		"show": [["allanims", 1.75, 2.05, 2.4, 2.75, Vector3(0.05, 0.02, 0.12)], ["allanims", 5.5, 5.9, 6.35, 6.7, Vector3(0.03, -0.02, 0.12)]],
		"bolt": {"node": "bolt", "part": "Bolt", "knob": Vector3(-0.0175, 0.026, 0.266), "pull": 0.045, "full": 0.0875, "hand": "L",
			"hold": [["allanims", 1.8, 2.07, 2.4, 2.65], ["allanims", 5.55, 5.93, 6.38, 6.6]]},
		"credit": "\"smg animated\" by DJMaesen (CC-BY-4.0)"},
	"ar15": {"src": "src_ar15.glb", "rig": "manny", "gun": "body_", "mag": "mag_0171", "mag2": "mag_2", "swap": ["Reload", 1.16], "ref": ["Reload", 2.4],
		"ours": "ga_ar15.glb", "our_mag": ["Mag_low"], "scale": 22.88, "fit": ["long", 0.768, 8.35, -8.27],
		"clips": {"reload": ["Reload", 0.0, 2.1, 0.0, 84], "draw": ["Draw_2", 0.0, 0.5, 0.0, 28]}, "touch": [],
		"credit": "\"AR-15 Animations Miniset\" by TheParaziT (CC-BY-4.0)"},
	"rifle": {"src": "src_m4.glb", "rig": "m4", "gun": "Main_j_", "mag": "Mag1_j_", "ref": ["Reload", 3.6],
		"ours": "", "our_mag": [], "scale": 0.0113, "fit": ["game"],
		"clips": {"reload": ["Reload", 0.15, 3.0, 0.0, 80], "draw": ["Draw", 8.97, 9.75, 0.0, 28]}, "touch": [],
		"credit": "\"M4 - FPS Weapon Animations Pack (v.1)\" by BarcodeGames (CC-BY-4.0)"},
	# 0.37.0: the battle rifle is this pack's own gun: a magazine change, with the bolt worked (empty) and without
	"battle_rifle": {"src": "src_rifle.glb", "rig": "dj", "gun": "base", "mag": "mag", "ref": ["allanims", 0.0],
		"ours": "ga_battle_rifle.glb", "our_mag": ["Magazine"], "scale": 0.0085805, "fit": ["hand", Vector3(0.0, -0.0360, 0.8300)],
		"clips": {"reload": ["allanims", 0.3, 3.08, 0.0, 84]}, "touch": [],
		"bolt": {"node": "bolt", "part": "Bolt", "knob": Vector3(-0.0240, 0.016, 0.600), "pull": 0.075, "full": 0.0875, "hand": "L", "hold": []},
		"credit": "\"rifle animated\" by DJMaesen (CC-BY-4.0)"},
	"battle_rifle_b": {"of": "battle_rifle", "clips": {"reload": ["allanims", 3.08, 4.95, 0.0, 72]}, "bolt": null},
	# ---- 0.38.0: guns that came with their own animations, on their own models (tools/build_guns_38.py)
	"hunting_rifle": {"src": "src_sniper.glb", "rig": "dj", "gun": "sniper", "mag": "mag", "ref": ["allanims", 0.0],
		"ours": "ga_hunting_rifle.glb", "our_mag": ["Magazine"], "scale": 0.0078104, "fit": ["hand", Vector3(0.0, -0.0680, 0.8760)],
		"clips": {"reload": ["allanims", 1.95, 3.5, 0.0, 64], "bolt": ["allanims", 0.2, 1.95, 1.05, 44]}, "touch": [],
		"show": [["allanims", 0.4, 0.8, 1.5, 1.9, Vector3(0.03, 0.02, 0.03), -24.0]],
		"bolt": {"node": "bolt", "part": "Bolt", "knob": Vector3(0.0400, -0.0250, 0.8200), "pull": 0.075, "full": 0.10, "hand": "R", "hold": [["allanims", 0.5, 0.85, 1.58, 1.8]]},
		"credit": "\"sniper animated\" by DJMaesen (CC-BY-4.0)"},
	"heavy_mg": {"src": "src_lmg.glb", "rig": "dj", "gun": "LMG", "mag": "mag", "ref": ["allanims", 0.0],
		"ours": "ga_heavy_mg.glb", "our_mag": ["Magazine"], "lid": "lid_2", "our_lid": "Cover", "hinge": Vector3(0.0002, 0.0303, 0.5569), "scale": 0.0082489, "fit": ["hand", Vector3(0.0, -0.0950, 0.8000)],
		"clips": {"reload": ["allanims", 1.2, 4.9, 5.25, 105], "draw": ["allanims", 7.97, 8.5, 0.8, 32, 0.42]}, "touch": [],
		"credit": "\"LMG animated\" by DJMaesen (CC-BY-4.0)"},
	"typewriter": {"src": "smg_src.glb", "rig": "dj", "gun": "smg", "mag": "mag", "ref": ["allanims", 0.0],
		"ours": "ga_typewriter.glb", "our_mag": ["Magazine"], "scale": 0.0100398, "fit": ["hand", Vector3(0.0, -0.0900, 0.6260)],
		"clips": {"reload": ["allanims", 0.2, 2.9, 0.0, 64], "draw": ["allanims", 5.4, 6.9, 0.8, 36]}, "touch": [],
		"show": [["allanims", 1.75, 2.05, 2.4, 2.75, Vector3(0.03, 0.01, 0.06)], ["allanims", 5.5, 5.9, 6.35, 6.7, Vector3(0.02, -0.02, 0.06)]],
		"bolt": {"node": "bolt", "part": "Bolt", "knob": Vector3(-0.0380, 0.0130, 0.4760), "pull": 0.075, "full": 0.0875, "hand": "L",
			"hold": [["allanims", 1.8, 2.07, 2.4, 2.65], ["allanims", 5.55, 5.93, 6.38, 6.6]]},
		"credit": "\"smg animated\" by DJMaesen (CC-BY-4.0)"},
	"crossbow": {"src": "src_xbow.glb", "rig": "dj", "gun": "crossbow", "mag": "stick", "ref": ["allanimations", 0.0],
		"ours": "ga_crossbow.glb", "our_mag": ["Magazine_bolt"], "late_mag": true, "lid": "loader", "our_lid": "Lever", "hinge": Vector3(0.0, -0.0365, 0.4548), "scale": 0.0105756, "fit": ["hand", Vector3(0.0, -0.1000, 0.5520)],
		"clips": {"reload": ["allanimations", 0.3, 3.35, 2.6, 78]}, "touch": [],
		"credit": "\"crossbow animated\" by DJMaesen (CC-BY-4.0)"},
	# 0.39.0: the AK: a magazine change with the bolt pulled (empty), and two without
	"ak47": {"src": "src_m4.glb", "rig": "m4", "gun": "Main_j_", "mag": "Mag1_j_", "ref": ["Reload", 3.6], "scale": 0.0113,
		"ours": "ga_ak47.glb", "our_mag": ["Magazine"], "fit": ["hand", Vector3(0.0, -0.0420, 0.6250)],
		"clips": {"reload": ["Reload", 0.15, 3.0, 0.0, 80], "draw": ["Draw", 8.97, 9.75, 0.0, 28]}, "touch": [],
		"credit": "\"M4 - FPS Weapon Animations Pack (v.1)\" by BarcodeGames (CC-BY-4.0)"},
	"ak47_b": {"of": "ak47", "src": "src_just.glb", "rig": "just", "gun": "Base_", "mag": "Mag_", "ref": ["Akito Rig|Reload", 0.0], "scale": 1.0, "elbow_low": true, "clips": {"reload": ["Akito Rig|Reload", 0.0, 3.96, 0.0, 84], "draw": ["Akito Rig|Take", 0.0, 0.62, 0.0, 28]}, "credit": "\"Animated Rifle\" by JUST (CC-BY-4.0)"},
	"ak47_c": {"of": "ak47", "src": "src_rifle.glb", "rig": "dj", "gun": "base", "mag": "mag", "ref": ["allanims", 0.0], "scale": 0.0085805, "clips": {"reload": ["allanims", 0.3, 3.08, 0.0, 84]},
		"bolt": {"node": "bolt", "part": "Bolt", "knob": Vector3(0.0400, 0.018, 0.420), "pull": 0.075, "full": 0.0875, "hand": "L", "hold": []}, "credit": "\"rifle animated\" by DJMaesen (CC-BY-4.0)"},
	# ---- more versions ----
	"lmg_b": {"of": "lmg", "src": "src_lmg2.glb", "lid": "lid", "clips": {"reload": ["allanims", 1.35, 5.45, 5.25, 105], "draw": ["allanims", 8.53, 9.25, 0.8, 32, 0.42]}, "touch": [], "credit": "\"lmg animated\" (2) by DJMaesen (CC-BY-4.0)"},
	"lmg_c": {"of": "lmg", "src": "src_lmg2.glb", "lid": "lid", "clips": {"reload": ["allanims", 10.0, 13.95, 5.25, 105]}, "touch": [], "credit": "\"lmg animated\" (2) by DJMaesen (CC-BY-4.0)"},
	"sniper_b": {"of": "sniper", "src": "src_sniper2.glb", "mag": "clip", "clips": {"reload": ["allanims", 1.65, 3.3, 0.0, 64], "draw": ["allanims", 6.2, 6.65, 0.0, 28, 0.45]}, "touch": [], "show": [], "bolt": null, "credit": "\"sniper animated\" (2) by DJMaesen (CC-BY-4.0)"},
	"smg_b": {"of": "smg", "src": "src_kdw.glb", "rig": "cransh", "gun": "Rif_", "mag": "Pmag_061", "ref": ["Rig|KDW_Reload_fast", 0.0], "scale": 0.62, "elbow_low": true, "clips": {"reload": ["Rig|KDW_Reload_fast", 0.0, 3.4, 0.0, 72], "draw": ["Rig|KDW_Draw", 0.15, 0.65, 0.8, 36]}, "touch": [], "show": [], "bolt": null, "credit": "\"SMG FPS Animations\" by Cransh (CC-BY-4.0)"},
	"ar15_b": {"of": "ar15", "src": "src_just.glb", "rig": "just", "gun": "Base_", "mag": "Mag_", "mag2": null, "ref": ["Akito Rig|Reload", 0.0], "scale": 19.5, "elbow_low": true, "clips": {"reload": ["Akito Rig|Reload", 0.0, 3.96, 0.0, 84], "draw": ["Akito Rig|Take", 0.0, 0.62, 0.0, 28]}, "credit": "\"Animated Rifle\" by JUST (CC-BY-4.0)"},
	"ar15_c": {"of": "ar15", "src": "src_m4.glb", "rig": "m4", "gun": "Main_j_", "mag": "Mag1_j_", "mag2": null, "ref": ["Reload", 3.6], "scale": 0.195, "clips": {"reload": ["Reload", 0.15, 3.0, 0.0, 80]}, "credit": "\"M4 - FPS Weapon Animations Pack (v.1)\" by BarcodeGames (CC-BY-4.0)"},
	"rifle_b": {"of": "rifle", "src": "src_just.glb", "rig": "just", "gun": "Base_", "mag": "Mag_", "ref": ["Akito Rig|Reload", 0.0], "scale": 1.05, "elbow_low": true, "clips": {"reload": ["Akito Rig|Reload", 0.0, 3.96, 0.0, 84], "draw": ["Akito Rig|Take", 0.0, 0.62, 0.0, 28]}, "credit": "\"Animated Rifle\" by JUST (CC-BY-4.0)"},
	# the pistols: the slide is let go by the thumb (kit_game.gd makes the one where it is pulled)
	"deagle_b": {"arms": "pistol", "src": "src_beretta.glb", "rig": "beretta", "gun": "base", "mag": "mag", "ref": ["allanimations", 0.0], "scale": 1.0, "ours": "ga_deagle.glb", "our_mag": ["Magazine", "Magazine_body"], "fit": ["at", Vector3(0.473643, 0.184359, 0.002537), 1.8533], "touch": [],
		"clips": {"reload": ["allanimations", 0.5, 2.35, 0.0, 80]}, "bolt": {"node": "slide", "part": "Slide", "knob": Vector3(-0.006, 0.004, 0.212), "pull": 0.032, "full": 0.04, "hand": "L", "hold": []}, "credit": "\"animated pistol\" by DJMaesen (CC-BY-4.0)"},
	"machine_pistol_b": {"of": "deagle_b", "ours": "ga_machine_pistol.glb", "our_mag": ["Magazine"], "fit": ["at", Vector3(0.458632, 0.184359, 0.002537), 1.8533], "bolt": {"node": "slide", "part": "Bolt", "knob": Vector3(-0.021, 0.005, 0.092), "pull": 0.04, "full": 0.04, "hand": "L", "hold": []}},
	"homemade_pistol_b": {"of": "deagle_b", "ours": "ga_homemade_pistol.glb", "our_mag": ["Magazine"], "fit": ["at", Vector3(0.373381, 0.184359, 0.002537), 1.8533], "bolt": {"node": "slide", "part": "Striker", "knob": Vector3(-0.004, 0.011, 0.212), "pull": 0.02, "full": 0.04, "hand": "L", "hold": []}},
}

var G: Dictionary; var rig: Dictionary
var src: Node3D; var sap: AnimationPlayer; var ss: Skeleton3D; var sbone := {}; var snode := {}
var game: Node3D; var ts: Skeleton3D; var gk: Skeleton3D; var main_i := -1; var mag_i := -1; var spare_i := -1; var bolt_i := -1
var ours: Node3D; var idle_g := {}; var idle_l := {}; var gun_l := {}
var main0: Transform3D; var main_parent_inv: Transform3D; var mag_g0: Transform3D
var m_fit: Transform3D            # our gun's space -> the gun bone
var af: Transform3D               # the source gun's space (metres) -> our gun's space
var A := Basis(Vector3.UP, PI)    # its turn: all four sources point their guns down +Z
var turn := {}                    # skinned sources: the gun bone turned so that the barrel is +Z and up +Y
var hs := 0.0                     # hand size: source metres -> our gun's space
var u := 1.0
var s0 := {}; var ana := {}; var corr := {}; var fix := {}; var palm := {}     # both hands, by side
var cur := ""

func _load(p: String) -> Node3D:
	var doc := GLTFDocument.new(); var st := GLTFState.new()
	if doc.append_from_file("res://" + p.trim_prefix("res://"), st) != OK: push_error("load " + p)
	return doc.generate_scene(st) as Node3D

func _find(pat: String) -> int:
	for i in ss.get_bone_count(): if ss.get_bone_name(i).begins_with(pat): return i
	return -1

func _ortho(t: Transform3D) -> Transform3D: return Transform3D(t.basis.orthonormalized(), t.origin * u)

func _at(key: String) -> Transform3D:      # a source bone or node, metres, no scale
	if snode.has(key): return _ortho((snode[key] as Node3D).global_transform)
	var t := _ortho(ss.global_transform * ss.get_bone_global_pose(int(sbone[key])))
	return Transform3D(t.basis * (turn[key] as Basis), t.origin) if turn.has(key) else t

## The vertices that hang on one bone, in its own space (metres).
func _verts_on(bone: int) -> PackedVector3Array:
	var out := PackedVector3Array(); var k := (ss.global_transform * ss.get_bone_global_pose(bone)).basis.get_scale().x * u
	for m: MeshInstance3D in src.find_children("*", "MeshInstance3D", true, false):
		if m.skin == null: continue
		var bind := -1
		for i in m.skin.get_bind_count(): if m.skin.get_bind_bone(i) == bone or String(m.skin.get_bind_name(i)) == ss.get_bone_name(bone): bind = i
		if bind < 0: continue
		for f in m.mesh.get_surface_count():
			var ar := m.mesh.surface_get_arrays(f); var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]; var bo: PackedInt32Array = ar[Mesh.ARRAY_BONES]; var we: PackedFloat32Array = ar[Mesh.ARRAY_WEIGHTS]; var per := bo.size() / v.size()
			for i in v.size(): for j in per: if bo[i * per + j] == bind and we[i * per + j] > 0.9: out.append(m.skin.get_bind_pose(bind) * v[i] * k)
	return out

func _measure_gun() -> void:      # the longest way through the gun is its barrel; it points ahead (+Z) at rest
	var g := _ortho(ss.global_transform * ss.get_bone_global_pose(int(sbone.gun))); var v := _verts_on(int(sbone.gun)); var c := Vector3(); for p in v: c += p / v.size()
	var ax := g.basis.inverse() * Vector3.BACK
	for i in 40:
		var n := Vector3(); for p in v: n += (p - c) * (p - c).dot(ax)
		ax = n.normalized()
	if (g.basis * ax).z < 0.0: ax = -ax
	var up := g.basis.inverse() * Vector3.UP; var x := up.cross(ax).normalized(); turn["gun"] = Basis(x, ax.cross(x), ax)
	var lo := INF; var hi := -INF; for p in v: lo = minf(lo, p.dot(ax)); hi = maxf(hi, p.dot(ax))
	print("  source gun: %d points, %.3f m long, barrel %s in the world at rest" % [v.size(), hi - lo, g.basis * ax])

func _seek(an: String, t: float) -> void:
	if cur != an: sap.play(an); cur = an
	sap.seek(t, true); sap.advance(0)

func _state(an: String, t: float) -> Dictionary:
	_seek(an, t)
	var d := {}
	for k: String in sbone: d[k] = _at(k)
	for k: String in snode: d[k] = _at(k)
	return d

func _ready_source() -> void:
	rig = RIGS[G.rig]; u = rig.unit
	src = _load(G.src); root.add_child(src); await process_frame
	sap = src.find_child("AnimationPlayer", true, false) as AnimationPlayer
	for s in src.find_children("*", "Skeleton3D", true, false): if (s as Skeleton3D).get_bone_count() > 20: ss = s
	for side: String in ["L", "R"]:
		for part in ["arm", "elbow", "wrist"]: sbone[side + "_" + part] = _find(String(rig[part]).replace("%s", rig[side]))
		for f: String in FINGERS:
			var pat: Variant = rig[f.left(-1)]; sbone[side + "_" + f] = _find(String(pat[int(f.right(1)) - 1] if pat is Array else pat).replace("%s", rig[side]).replace("#", f.right(1)))
	if G.has("bolt"): snode["bolt"] = src.find_child(G.bolt.node, true, false)
	for part in ["gun", "mag", "mag2", "lid"]:
		if not G.has(part): continue
		var b := _find(G[part])
		if b >= 0 and not String(G.rig) in ["dj", "beretta"]: sbone[part] = b
		else: snode[part] = src.find_child(G[part], true, false)
	for k: String in sbone: if int(sbone[k]) < 0: push_error("no source bone for " + k)
	if rig.get("skinned", false): _seek(G.ref[0], G.ref[1]); _measure_gun()

func _remap(src_an: Animation) -> Animation:
	var an := src_an.duplicate(true) as Animation
	for k in an.get_track_count():
		var p := str(an.track_get_path(k))
		if p.contains(":"): continue
		var parts := p.split("/")
		an.track_set_path(k, NodePath("%s/Skeleton3D:%s" % [parts[0], parts[-1]]))
	return an

func _set_local(sk: Skeleton3D, i: int, t: Transform3D) -> void:
	sk.set_bone_pose_position(i, t.origin); sk.set_bone_pose_rotation(i, t.basis.get_rotation_quaternion()); sk.set_bone_pose_scale(i, t.basis.get_scale())

func _ready_game() -> void:
	game = _load(ARMS[G.get("arms", "rifle")][0]); root.add_child(game); await process_frame
	for s in game.find_children("*", "Skeleton3D", true, false):
		if (s as Skeleton3D).get_bone_count() < 20: gk = s
		else: ts = s
	main_i = gk.find_bone("Main"); mag_i = gk.find_bone("Magazine"); spare_i = gk.find_bone("DustCover"); bolt_i = gk.find_bone(ARMS[G.get("arms", "rifle")][2])
	var idle := _load(ARMS[G.get("arms", "rifle")][1]); var iap := idle.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var gap := AnimationPlayer.new(); game.add_child(gap); gap.root_node = gap.get_path_to(game)
	var lib := AnimationLibrary.new(); lib.add_animation("idle", _remap(iap.get_animation(iap.get_animation_list()[0]))); gap.add_animation_library("", lib)
	gap.play("idle"); gap.seek(0.0, true); gap.advance(0)
	for i in ts.get_bone_count(): idle_g[i] = ts.get_bone_global_pose(i); idle_l[i] = ts.get_bone_pose(i)
	for i in gk.get_bone_count(): gun_l[i] = gk.get_bone_pose(i)
	main0 = gk.global_transform * gk.get_bone_global_pose(main_i); mag_g0 = gun_l[mag_i]
	var mp := gk.get_bone_parent(main_i)
	main_parent_inv = (gk.global_transform * (gk.get_bone_global_pose(mp) if mp >= 0 else Transform3D())).affine_inverse()
	gap.free()
	for i in ts.get_bone_count(): _set_local(ts, i, idle_l[i])
	for i in gk.get_bone_count(): _set_local(gk, i, gun_l[i])

## Where the mod puts this gun on the gun bone (mod_gun.gd / ar15 / sniper _fit_fp).
func _fit() -> Transform3D:
	if G.fit[0] == "at": return Transform3D(Basis(Vector3.UP.cross(Vector3.LEFT), Vector3.UP, Vector3.LEFT).scaled(Vector3.ONE * float(G.fit[2])), G.fit[1])
	var bone_inv := main0.affine_inverse(); var box := AABB(); var have := false
	for node in game.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if String(mi.name).to_lower().contains("arm") or mi.skin == null: continue
		for i in mi.skin.get_bind_count():
			if String(mi.skin.get_bind_name(i)) == "Main" or mi.skin.get_bind_bone(i) == main_i:
				for k in 8:
					var pt := mi.skin.get_bind_pose(i) * mi.mesh.get_aabb().get_endpoint(k)
					box = box.expand(pt) if have else AABB(pt, Vector3.ZERO); have = true
				break
	var ln := box.size.x
	var front := bone_inv * (gk.global_transform * gk.get_bone_global_pose(gk.find_bone("FrontSight"))).origin
	var muzzle := Vector3(box.end.x, front.y - 0.045, front.z)
	var b := Basis(Vector3.UP.cross(Vector3.LEFT), Vector3.UP, Vector3.LEFT)
	if G.fit[0] == "game": return Transform3D(b, muzzle)
	if G.fit[0] == "hand":
		var hand: Vector3 = G.fit[1]; var s := ln / 0.85; b = b.scaled(Vector3.ONE * s)
		return Transform3D(b, muzzle - Vector3.RIGHT * (0.5 / 0.85 * ln) + Vector3.UP * hand.y * s - b * hand)
	b = b.scaled(Vector3.ONE * (ln / (float(G.fit[2]) - float(G.fit[3]))))
	return Transform3D(b, Vector3(box.get_center().x - ln * 0.5, muzzle.y, muzzle.z) - b * Vector3(0.0, G.fit[1], G.fit[2]))

func _frame(dir: Vector3, side_v: Vector3) -> Basis:
	var x := dir.normalized(); var z := (side_v - x * side_v.dot(x)).normalized()
	return Basis(x, z.cross(x), z)

func _tb(f: String, side := "L") -> int: return ts.find_bone(String(OUR_FINGER[f.left(-1)]) + f.right(1) + "_" + side)

func _anatomy(side: String) -> void:
	var sp := func(n: String) -> Transform3D: return s0[side + "_" + n]
	var tp := func(n: String) -> Transform3D: return idle_g[ts.find_bone("hand_" + side) if n == "wrist" else _tb(n, side)]
	var s_side: Vector3 = sp.call("pinky1").origin - sp.call("index1").origin
	var t_side: Vector3 = tp.call("pinky1").origin - tp.call("index1").origin
	var s_hand := _frame(sp.call("middle1").origin - sp.call("wrist").origin, s_side)
	var t_hand := _frame(tp.call("middle1").origin - tp.call("wrist").origin, t_side)
	ana[side] = sp.call("wrist").basis.inverse() * s_hand * t_hand.inverse() * tp.call("wrist").basis.orthonormalized()
	for f: String in FINGERS:
		var k := int(f.right(1)); var stem := f.left(-1); var sd: Vector3; var td: Vector3
		var sb: Basis = sp.call(f).basis; var tb: Basis = tp.call(f).basis.orthonormalized()
		if k < 3:
			sd = sp.call(stem + str(k + 1)).origin - sp.call(f).origin; td = tp.call(stem + str(k + 1)).origin - tp.call(f).origin
		else:       # the last joint points on as the one before it does, seen in its own frame
			sd = sb * (sp.call(stem + "2").basis.inverse() * (sp.call(f).origin - sp.call(stem + "2").origin))
			td = tb * (tp.call(stem + "2").basis.orthonormalized().inverse() * (tp.call(f).origin - tp.call(stem + "2").origin))
		ana[side + "_" + f] = sb.inverse() * _frame(sd, s_hand.y if stem == "thumb" else s_side) * _frame(td, t_hand.y if stem == "thumb" else t_side).inverse() * tb
	hs = tp.call("wrist").origin.distance_to(tp.call("middle1").origin) / sp.call("wrist").origin.distance_to(sp.call("middle1").origin) / m_fit.basis.get_scale().x

func _mid(s: Dictionary, side := "L") -> Vector3: return ((s[side + "_index2"] as Transform3D).origin + (s[side + "_thumb3"] as Transform3D).origin) * 0.5

func _setup(gun: String) -> void:
	G = GUNS[gun].duplicate(true)
	while G.has("of"):
		var up: Dictionary = GUNS[G.of].duplicate(true); G.erase("of"); up.merge(G, true); G = up
	for k: String in G.keys(): if G[k] == null: G.erase(k)
	if G.has("hold"): G.bolt.hold = G.hold
	await _ready_source(); await _ready_game()
	m_fit = _fit()
	s0 = _state(G.ref[0], G.ref[1])
	# the magazines on each other: middle of the top of ours on the middle of the top of the source's
	var sg_inv := (s0.gun as Transform3D).affine_inverse()
	var sm := _src_mag_box(sg_inv); var om: AABB
	if G.ours != "":
		for m in game.find_children("*", "MeshInstance3D", true, false): if not String(m.name).to_lower().contains("arm"): (m as MeshInstance3D).visible = false
		ours = _load(G.ours)
		var mount := BoneAttachment3D.new(); gk.add_child(mount); mount.bone_name = "Main"; mount.add_child(ours); ours.transform = m_fit
		var first := true
		for m in _our_mags():
			var t := Transform3D(); var n: Node = m
			while n != ours: t = (n as Node3D).transform * t; n = n.get_parent()
			var a: AABB = t * (m as MeshInstance3D).mesh.get_aabb(); om = a if first else om.merge(a); first = false
		_mount_mags()
	else:
		var mm := game.find_child("Magazine_Mesh", true, false) as MeshInstance3D
		for i in mm.skin.get_bind_count():      # skinned: where its bone puts it, not where its node is
			if String(mm.skin.get_bind_name(i)) == "Magazine" or mm.skin.get_bind_bone(i) == mag_i:
				om = (main0 * m_fit).affine_inverse() * (gk.global_transform * gk.get_bone_global_pose(mag_i)) * mm.skin.get_bind_pose(i) * mm.mesh.get_aabb()
	var top := func(b: AABB) -> Vector3: return Vector3(b.get_center().x, b.end.y, b.get_center().z)
	var c := float(G.scale) / u if G.rig == "dj" else float(G.scale)
	if G.rig == "m4": c = float(G.scale) * 100.0
	if G.rig in ["manny", "cransh", "just", "beretta"]: c = float(G.scale)
	af = Transform3D(A.scaled(Vector3.ONE * c), top.call(om) - A * (top.call(sm) as Vector3) * c)
	for side in ["R", "L"]: _anatomy(side)      # the left one last: hs is its size
	for side in ["L", "R"]:
		var mapped := (main0 * m_fit).basis.orthonormalized() * A * (s0.gun as Transform3D).basis.inverse() * (s0[side + "_wrist"] as Transform3D).basis
		corr[side] = mapped.inverse() * (idle_g[ts.find_bone("hand_" + side)] as Transform3D).basis.orthonormalized()
	for side: String in ["L", "R"]:
		var h0: Transform3D = idle_g[ts.find_bone("hand_" + side)]
		palm[side] = h0.basis.orthonormalized().inverse() * ((idle_g[ts.find_bone("palm_02_" + side)] as Transform3D).origin - h0.origin).normalized()
		fix[side] = (main0 * m_fit).affine_inverse() * h0.origin - _hand_at(s0, side)
	print("%s: gun scale %.4f m/m, hands %.4f, source mag %s, ours %s" % [gun, c * m_fit.basis.get_scale().x, hs * m_fit.basis.get_scale().x, sm, om])
	print("  m_fit scale ", m_fit.basis.get_scale().x)
	print("  fit %s  idle grip off by %.3f m" % [m_fit.origin, (fix.L * m_fit.basis.get_scale().x).length()])

func _our_mags() -> Array:
	var out := []
	for m in ours.find_children("*", "MeshInstance3D", true, false):
		for p: String in G.our_mag: if String(m.name).begins_with(p): out.append(m); break
	return out

var mag_pivot: Node3D; var spare_pivot: Node3D; var lid_node: Node3D; var bolt_node: Node3D; var bolt_up := Transform3D(); var bolt_own := Transform3D()
func _mount_mags() -> void:       # so that moving the pivot moves the magazine in our gun's space
	mag_pivot = Node3D.new(); ours.add_child(mag_pivot)
	if G.has("bolt"): bolt_node = ours.find_child(String(G.bolt.part) + "*", true, false)
	if bolt_node:
		var n: Node = bolt_node.get_parent()
		while n != ours: bolt_up = (n as Node3D).transform * bolt_up; n = n.get_parent()
		bolt_own = bolt_node.transform
	if G.has("our_lid"): lid_node = ours.find_child(G.our_lid, true, false)
	if G.has("mag2"): spare_pivot = Node3D.new(); ours.add_child(spare_pivot)
	for m: MeshInstance3D in _our_mags():
		var t := Transform3D(); var n: Node = m
		while n != ours: t = (n as Node3D).transform * t; n = n.get_parent()
		if spare_pivot: var d := m.duplicate() as MeshInstance3D; spare_pivot.add_child(d); d.transform = t
		m.get_parent().remove_child(m); mag_pivot.add_child(m); m.transform = t

func _src_mag_box(gi: Transform3D) -> AABB:
	if G.rig == "manny": return (gi * (s0.mag2 as Transform3D)) * AABB(Vector3(-0.0138, -0.0014, -0.0614), Vector3(0.0275, 0.1917, 0.0944))
	if G.rig == "m4": return AABB(Vector3(-0.0080, -0.1857, 0.0263), Vector3(0.0220, 0.1916, 0.0929))
	var b := AABB(); var first := true
	if rig.get("skinned", false):
		var mt := _ortho(ss.global_transform * ss.get_bone_global_pose(int(sbone.mag)))
		for p in _verts_on(int(sbone.mag)): var q := gi * mt * p; b = b.expand(q) if not first else AABB(q, Vector3.ZERO); first = false
		return b
	var inv := (snode.gun as Node3D).global_transform.orthonormalized().affine_inverse()
	for m in (snode.mag as Node3D).get_children():
		if m is MeshInstance3D:
			var a: AABB = inv * (m as MeshInstance3D).global_transform * (m as MeshInstance3D).mesh.get_aabb(); b = a if first else b.merge(a); first = false
	return AABB(b.position * u, b.size * u)

## Our left hand in our gun's space: the thumb-index spot where the source has it, the hand its own size.
func _mag_mid(k: String) -> Vector3:     # the middle of a source magazine in its own frame
	var ref := "mag2" if G.has("mag2") else "mag"
	return ((s0[ref] as Transform3D).affine_inverse() * (s0.gun as Transform3D)) * _src_mag_box((s0.gun as Transform3D).affine_inverse()).get_center()

func _hand_at(s: Dictionary, side := "L") -> Vector3:
	var gi := (s.gun as Transform3D).affine_inverse(); var mid := gi * _mid(s, side)
	return af * mid + hs * (A * (gi * (s[side + "_wrist"] as Transform3D).origin - mid))

func _bolt_src(s: Dictionary) -> Vector3:      # how far the source's bolt is from its place, in its gun's space
	return (s.gun as Transform3D).affine_inverse() * (s.bolt as Transform3D).origin - (s0.gun as Transform3D).affine_inverse() * (s0.bolt as Transform3D).origin

func _bolt_ours(s: Dictionary) -> Vector3:     # and ours, in our gun's: only ever straight back
	return Vector3(0.0, 0.0, float(G.bolt.pull) * clampf(-_bolt_src(s).z / float(G.bolt.full), 0.0, 1.0)) if G.has("bolt") else Vector3.ZERO

## Moves the hand so its fingers are on our bolt's knob, and go back and forward with it.
func _on_bolt(s: Dictionary, an: String, t: float, side: String) -> Vector3:
	var add := Vector3.ZERO
	if not G.has("bolt") or G.bolt.hand != side: return add
	for k in (G.bolt.hold as Array).size():
		var q: Array = G.bolt.hold[k]
		if q[0] == an: add += ((G.bolt.knob as Vector3) + _bolt_ours(s) - af * ((s.gun as Transform3D).affine_inverse() * _mid(s, side))) * _ramp(t, q)
	return add

## The cover's turn, about our own hinge, in our gun's space.
func _lid_move(s: Dictionary) -> Transform3D:
	var turn := ((s.gun as Transform3D).affine_inverse() * (s.lid as Transform3D)).basis.orthonormalized() * ((s0.gun as Transform3D).affine_inverse() * (s0.lid as Transform3D)).basis.orthonormalized().inverse()
	return Transform3D(Basis(), G.hinge) * Transform3D(A * turn * A.inverse(), Vector3.ZERO) * Transform3D(Basis(), -(G.hinge as Vector3))

func _ramp(t: float, m: Array) -> float: return smoothstep(m[1], m[2], t) * (1.0 - smoothstep(m[3], m[4], t))

func _mag_move(s: Dictionary, key: String) -> Transform3D:
	var mx := (s.gun as Transform3D).affine_inverse() * (s[key] as Transform3D)
	var mx0 := (s0.gun as Transform3D).affine_inverse() * (s0["mag2" if G.has("mag2") else "mag"] as Transform3D)
	return af * mx * mx0.affine_inverse() * af.affine_inverse()

func _clip_pose(clip: String, t: float) -> Dictionary:
	var c: Array = G.clips[clip]
	var p := _pose(c[0], t)
	if c.size() <= 5: return p
	# the gun comes up from below: gun, hands and shoulders together, so the arms never stretch
	var down := Vector3.DOWN * float(c[5]) * (1.0 - smoothstep(0.0, 0.6, inverse_lerp(c[1], c[2], t)))
	for i: int in p.bones:
		var b: Transform3D = p.bones[i]
		if b.origin != Vector3.INF: b.origin += down; p.bones[i] = b
	for k in ["main", "gun_cam"]: var x: Transform3D = p[k]; x.origin += down; p[k] = x
	p.diag.want += down
	return p

func _held(an: String, t: float) -> float:      # 0..1: the hand has our bolt
	var v := 0.0
	if G.has("bolt"): for q: Array in G.bolt.hold: if q[0] == an: v = maxf(v, _ramp(t, q))
	return v

## 9: where our own fingers end up on the bolt's handle is measured, and the hand moved by what is missing.
var nudge := Vector3.ZERO
func _pose(an: String, t: float) -> Dictionary:
	nudge = Vector3.ZERO; var p := _solve(an, t); var hold := _held(an, t)
	if hold <= 0.0: return p
	for i in 3:
		var glob := {}; var side: String = G.bolt.hand
		var mid := (_place(_tb("index2", side), p.bones, glob).origin + _place(_tb("thumb3", side), p.bones, glob).origin) * 0.5
		var gi := (p.gun_cam as Transform3D).affine_inverse()
		nudge += ((G.bolt.knob as Vector3) + (p.bolt as Vector3) - gi * mid) * (hold if i == 0 else 0.0) if hold < 1.0 else (G.bolt.knob as Vector3) + (p.bolt as Vector3) - gi * mid
		p = _solve(an, t)
	return p

func _solve(an: String, t: float) -> Dictionary:
	var s := _state(an, t); var sg: Transform3D = s.gun; var sg0: Transform3D = s0.gun
	var R := sg.basis * sg0.basis.inverse()
	var hr := ts.find_bone("hand_R"); var p0: Vector3 = (idle_g[hr] as Transform3D).origin
	var grip := (s0.R_wrist as Transform3D).origin
	for q: Array in G.get("show", []):
		if q[0] != an: continue
		p0 += (q[5] as Vector3) * _ramp(t, q)
		if q.size() > 6: R = Basis(Vector3.BACK, deg_to_rad(q[6]) * _ramp(t, q)) * R
	var shift := (sg * (sg0.affine_inverse() * grip) - grip) * TIGHT
	var main := Transform3D(Basis(), p0 + shift) * Transform3D(R, Vector3.ZERO) * Transform3D(Basis(), -(idle_g[hr] as Transform3D).origin) * main0
	var gun_cam := main * m_fit
	var mag := _mag_move(s, "mag"); var spare := Transform3D()
	if G.has("mag2"):
		spare = _mag_move(s, "mag2")
		if an != G.swap[0]: spare = Transform3D()
		elif t >= float(G.swap[1]): var x := mag; mag = spare; spare = x
	var out := {}; var diag := {}; 
	for side: String in ["L", "R"]:
		var touch := Vector3.ZERO; var free: bool = side == "L" or (G.has("bolt") and G.bolt.hand == "R" and t < 1.95)      # the right hand holds the gun but to work the bolt
		var hb := ts.find_bone("hand_" + side); var h0: Transform3D = idle_g[hb]; var ht: Transform3D; var w := 0.0
		if not free: ht = main * main0.affine_inverse() * h0
		else:
			var rel := sg.affine_inverse() * (s[side + "_wrist"] as Transform3D)
			var off := rel.origin.distance_to((sg0.affine_inverse() * (s0[side + "_wrist"] as Transform3D)).origin)
			w = smoothstep(FADE[0], FADE[1], off) if side == "L" else _held(an, t)      # the right hand never goes far
			var pos_m := _hand_at(s, side) + (fix[side] as Vector3) * (1.0 - w)
			for q: Array in G.touch:
				if q[0] != an or side != "L": continue
				var add: Vector3 = (q[6] as Vector3) / m_fit.basis.get_scale().x
				if q[5] == "lid": add += (G.hinge as Vector3) - af * ((s0.gun as Transform3D).affine_inverse() * (s0.lid as Transform3D)).origin
				touch += (mag.basis * add if q[5] == "mag" else add) * _ramp(t, q)
			touch += _on_bolt(s, an, t, side) + (nudge if G.has("bolt") and G.bolt.hand == side else Vector3.ZERO)
			pos_m += touch
			var base := gun_cam.basis.orthonormalized() * A * rel.basis
			var rot := (base * (corr[side] as Basis)).get_rotation_quaternion().slerp((base * (ana[side] as Basis)).get_rotation_quaternion(), w)
			ht = Transform3D(Basis(rot), gun_cam * pos_m)
		if w > 0.0:      # 7: too sharp a wrist: the hand turns back about the spot it holds, and the arm is solved again
			var hold: Vector3 = gun_cam * (af * ((sg.affine_inverse()) * _mid(s, side))) + (ht.origin - gun_cam * _hand_at(s, side))
			for i in 6:
				var ax0 := _fore_dir(ht, side, s, w); var palm_w := (ht.basis * (palm[side] as Vector3)).normalized(); var ang := palm_w.angle_to(ax0)
				if ang <= BEND_MAX: break
				ht = Transform3D(Basis(palm_w.cross(ax0).normalized(), (ang - BEND_MAX) * 0.8 * w), Vector3.ZERO) * Transform3D(ht.basis, ht.origin - hold)
				ht.origin += hold
		var ub := ts.find_bone("upper_arm_" + side); var fb := ts.find_bone("forearm_" + side)
		var S: Vector3 = (idle_g[ub] as Transform3D).origin; var F0: Vector3 = (idle_g[fb] as Transform3D).origin
		var a := S.distance_to(F0); var b := F0.distance_to(h0.origin); var to := ht.origin - S
		var d := clampf(to.length(), absf(a - b) + 0.001, (a + b) * 0.999); var dir := to.normalized(); var hpos := S + dir * d
		var E := _elbow(ht, side, s, w)
		var up_q := Basis(Quaternion((F0 - S).normalized(), (E - S).normalized()))
		var u0: Transform3D = idle_g[ub]; var f0: Transform3D = idle_g[fb]
		var fore := Basis(Quaternion((up_q * (h0.origin - F0)).normalized(), (hpos - E).normalized())) * up_q * f0.basis
		var upper := up_q * u0.basis; var tw := 0.0; var bend := 0.0
		var swung := (fore * f0.basis.inverse() * h0.basis).orthonormalized()
		var q := (ht.basis.orthonormalized() * swung.inverse()).get_rotation_quaternion(); var ax := (hpos - E).normalized()
		var way := 1.0 if side == "L" else -1.0      # the right wrist is the left one mirrored
		tw = wrapf(way * 2.0 * atan2(Vector3(q.x, q.y, q.z).dot(ax), q.w), -PI / 3.0, PI * 5.0 / 3.0) if free else 0.0
		var over := maxf(0.0, tw - WRIST_MAX)
		if over > 0.0: fore = Basis(ax, way * over) * fore; upper = Basis((E - S).normalized(), way * over * UPPER_TWIST) * upper
		bend = rad_to_deg((ht.basis.orthonormalized() * (palm[side] as Vector3)).angle_to(ax)) if free else 0.0
		out[ub] = Transform3D(upper, S); out[fb] = Transform3D(fore, E); out[hb] = Transform3D(ht.basis, hpos)
		if side == "L": diag = {"short": hpos.distance_to(ht.origin), "twist": rad_to_deg(tw), "bend": bend, "w": w, "want": ht.origin, "touch": touch}
		else: diag.merge({"short_r": hpos.distance_to(ht.origin), "twist_r": rad_to_deg(tw), "bend_r": bend if w > 0.0 else 0.0, "w_r": w, "touch_r": touch, "free_r": free})
		var hsb: Basis = (s[side + "_wrist"] as Transform3D).basis; var hsb0: Basis = (s0[side + "_wrist"] as Transform3D).basis; var cb: Basis = corr[side]
		for f: String in FINGERS:
			var tb := _tb(f, side)
			var fs := hsb.inverse() * (s[side + "_" + f] as Transform3D).basis; var fs0 := hsb0.inverse() * (s0[side + "_" + f] as Transform3D).basis
			var ft := (cb.inverse() * fs * fs0.inverse() * cb * h0.basis.orthonormalized().inverse() * (idle_g[tb] as Transform3D).basis.orthonormalized()).get_rotation_quaternion()
			if w > 0.0: ft = ft.slerp(((ana[side] as Basis).inverse() * fs * (ana[side + "_" + f] as Basis)).get_rotation_quaternion(), w)
			# 15 (0.38.0): the three fingers that do not hold the bolt close as they do round the gun, not spread out before the camera
			if G.has("bolt") and G.bolt.hand == side and side == "L" and f.left(-1) in ["middle", "ring", "pinky"]:
				ft = ft.slerp(_closed(tb, hb).get_rotation_quaternion(), _held(an, t) * float(G.get("curl", 0.9)))
			out[tb] = Transform3D(ht.basis * Basis(ft), Vector3.INF)
	# 8: out of our arm's reach: the magazine in the hand stays in the hand
	var miss: Vector3 = (out[ts.find_bone("hand_L")] as Transform3D).origin - (diag.want as Vector3)
	if miss.length() > 0.0005:
		var back := gun_cam.basis.inverse() * miss; var mid := _mid(s)
		var swapped: bool = G.has("mag2") and an == G.swap[0] and t >= float(G.swap[1])
		for k: String in (["mag", "mag2"] if G.has("mag2") else ["mag"]):
			var out_of_gun := (_mag_move(s, k).origin * m_fit.basis.get_scale().x).length()
			var wt := smoothstep(0.01, 0.04, out_of_gun) * (1.0 - smoothstep(0.18, 0.26, mid.distance_to((s[k] as Transform3D) * _mag_mid(k))))
			if (k == "mag2") != swapped: spare.origin += back * wt
			else: mag.origin += back * wt
	if G.has("lid"): spare = _lid_move(s)
	return {"bones": out, "main": main, "mag": mag, "spare": spare, "diag": diag, "gun_cam": gun_cam, "s": s, "bolt": _bolt_ours(s)}

## A finger joint of a closed hand, in the hand's space: every joint bent further the way the game's hand on the gun bends it.
func _closed(i: int, hand: int) -> Basis:
	var up := ts.get_bone_parent(i); var own := ts.get_bone_rest(i).basis.get_rotation_quaternion()
	var bent := own * Quaternion.IDENTITY.slerp(own.inverse() * (idle_l[i] as Transform3D).basis.get_rotation_quaternion(), float(G.get("fist", 1.8)))
	return (_closed(up, hand) if up != hand and up >= 0 else Basis()) * Basis(bent)

func _elbow(ht: Transform3D, side: String, s: Dictionary, w: float) -> Vector3:
	var S: Vector3 = (idle_g[ts.find_bone("upper_arm_" + side)] as Transform3D).origin; var F0: Vector3 = (idle_g[ts.find_bone("forearm_" + side)] as Transform3D).origin
	var a := S.distance_to(F0); var b := F0.distance_to((idle_g[ts.find_bone("hand_" + side)] as Transform3D).origin); var to := ht.origin - S
	var d := clampf(to.length(), absf(a - b) + 0.001, (a + b) * 0.999); var dir := to.normalized(); var hpos := S + dir * d
	var pole: Vector3 = F0 + (s[side + "_elbow"] as Transform3D).origin - (s0[side + "_elbow"] as Transform3D).origin
	pole = pole.lerp(hpos - (ht.basis * (palm[side] as Vector3)) * b + Vector3(0.05 if side == "L" else -0.05, -0.05, 0.0), w)
	if G.get("elbow_low", false): pole.y = lerpf(pole.y, minf(pole.y, (S.y + hpos.y) * 0.5 - 0.18), w)      # never up into the picture
	var cos_a := (a * a + d * d - b * b) / (2.0 * a * d)
	return S + dir * a * cos_a + dir.cross(pole - S).cross(dir).normalized() * a * sqrt(maxf(0.0, 1.0 - cos_a * cos_a))

func _fore_dir(ht: Transform3D, side: String, s: Dictionary, w: float) -> Vector3:
	return (ht.origin - _elbow(ht, side, s, w)).normalized()

func _place(i: int, bones: Dictionary, glob: Dictionary) -> Transform3D:
	if glob.has(i): return glob[i]
	var par := ts.get_bone_parent(i); var pg: Transform3D = _place(par, bones, glob) if par >= 0 else Transform3D()
	var g: Transform3D = bones[i] if bones.has(i) else pg * (idle_l[i] as Transform3D)
	if g.origin == Vector3.INF: g.origin = (pg * (idle_l[i] as Transform3D)).origin
	glob[i] = g
	return g

func _apply(p: Dictionary) -> void:
	var glob := {}
	for i in ts.get_bone_count(): _place(i, p.bones, glob)
	for i in ts.get_bone_count():
		var par := ts.get_bone_parent(i)
		_set_local(ts, i, (glob[par] as Transform3D if par >= 0 else Transform3D()).affine_inverse() * (glob[i] as Transform3D))
	_set_local(gk, main_i, main_parent_inv * (p.main as Transform3D))
	_set_local(gk, mag_i, m_fit * (p.mag as Transform3D) * m_fit.affine_inverse() * mag_g0)
	if G.has("mag2") or G.has("lid"): _set_local(gk, spare_i, m_fit * (p.spare as Transform3D) * m_fit.affine_inverse() * (gun_l[spare_i] as Transform3D))
	if G.has("bolt"): _set_local(gk, bolt_i, Transform3D(Basis(), m_fit.basis * (p.bolt as Vector3)) * (gun_l[bolt_i] as Transform3D))
	if bolt_node: bolt_node.transform = bolt_up.affine_inverse() * Transform3D(Basis(), p.bolt) * bolt_up * bolt_own
	if mag_pivot: mag_pivot.transform = p.mag
	if lid_node: lid_node.transform = p.spare
	if spare_pivot: spare_pivot.transform = p.spare; spare_pivot.visible = (p.spare as Transform3D).origin.length() > 0.001

func _times(clip: String) -> Array:
	var c: Array = G.clips[clip]; var out := []
	for k in int(c[4]): out.append(lerpf(c[1], c[2], k / float(int(c[4]) - 1)))
	return out

func check() -> bool:
	var good := true; var sc := m_fit.basis.get_scale().x
	var say := func(c: bool, w: String) -> void: print("  %s %s" % ["ok  " if c else "FAIL", w])
	for clip: String in G.clips:
		var an: String = G.clips[clip][0]; var mx := {"short": 0.0, "short_r": 0.0, "twist": 0.0, "bend": 0.0, "off": 0.0, "hold": 0.0, "step": 0.0, "twist_r": 0.0, "bend_r": 0.0, "knob": 0.0, "pull": 0.0}; var at := {}
		var hb := ts.find_bone("hand_L"); var prev := Vector3.INF; var ends := []; var hr := ts.find_bone("hand_R"); var rslip := 0.0; var r_ends := []
		for t: float in _times(clip):
			var p := _clip_pose(clip, t); var dg: Dictionary = p.diag; _apply(p)
			for k in ["short", "short_r", "twist", "bend", "twist_r", "bend_r"]: if absf(dg[k]) > mx[k]: mx[k] = absf(dg[k]); at[k] = t
			# contact: our thumb-index spot against the source's, on our gun, when well off the handguard
			var mid := (ts.get_bone_global_pose(_tb("index2")).origin + ts.get_bone_global_pose(_tb("thumb3")).origin) * 0.5
			var want: Vector3 = p.gun_cam * (af * ((p.s.gun as Transform3D).affine_inverse() * _mid(p.s)) + p.diag.touch)
			if float(dg.w) > 0.99 and dg.short < 0.001:
				if mid.distance_to(want) > mx.off: mx.off = mid.distance_to(want); at.off = t
			if G.has("bolt"):      # on the knob, all the while the bolt is back
				var out_m := (p.bolt as Vector3).length() * sc; mx.pull = maxf(mx.pull, out_m)
				if out_m > 0.002 and (G.bolt.hold as Array).any(func(q: Array) -> bool: return q[0] == an and _ramp(t, q) > 0.999):
					var sd: String = G.bolt.hand; var f_at := (ts.get_bone_global_pose(_tb("index2", sd)).origin + ts.get_bone_global_pose(_tb("thumb3", sd)).origin) * 0.5
					var d: float = f_at.distance_to((p.gun_cam as Transform3D) * ((G.bolt.knob as Vector3) + (p.bolt as Vector3)))
					if d > mx.knob: mx.knob = d; at.knob = t
			var h := ts.get_bone_global_pose(hb).origin
			if prev != Vector3.INF and h.distance_to(prev) > mx.step: mx.step = h.distance_to(prev); at.step = t
			prev = h; ends.append((p.main as Transform3D).affine_inverse() * h)
			if clip == "bolt": r_ends.append(((p.main as Transform3D).affine_inverse() * ts.get_bone_global_pose(hr).origin).distance_to(main0.affine_inverse() * (idle_g[hr] as Transform3D).origin))
			else: rslip = maxf(rslip, ((p.main as Transform3D).affine_inverse() * ts.get_bone_global_pose(hr).origin).distance_to(main0.affine_inverse() * (idle_g[hr] as Transform3D).origin))
		var g0 := main0.affine_inverse() * (idle_g[hb] as Transform3D).origin
		print(" ", clip, "  worst at ", at)
		var res := [[mx.off < 0.06, "contact: fingers within %.1f cm of where the source holds" % (mx.off * 100)], [mx.short < 0.35, "left arm out of reach by %.1f cm at most, the magazine goes with the hand" % (mx.short * 100)],
			[mx.short_r < 0.06, "right arm reaches (%.1f cm short)" % (mx.short_r * 100)], [mx.twist < 290.0, "wrist twist %.0f deg before the forearm takes it" % mx.twist], [mx.bend < 85.0, "wrist bend %.0f deg" % mx.bend],
			[(ends[-1] as Vector3).distance_to(g0) < 0.015, "ends on the game's grip (%.1f cm)" % ((ends[-1] as Vector3).distance_to(g0) * 100)], [rslip < 0.06, "right hand on the gun (%.1f cm)" % (rslip * 100)]]
		if mx.pull > 0.0: res.append([mx.knob < 0.03, "fingers stay on the bolt's handle while they have it, %.1f cm back (%.1f cm off at most)" % [mx.pull * 100, mx.knob * 100]])
		if clip == "bolt": res.append_array([[r_ends[0] < 0.015 and r_ends[-1] < 0.015, "right hand starts and ends on the grip (%.1f, %.1f cm)" % [r_ends[0] * 100, r_ends[-1] * 100]],
			[mx.twist_r < 290.0, "right wrist twist %.0f deg" % mx.twist_r], [mx.bend_r < 85.0, "right wrist bend %.0f deg" % mx.bend_r]])
		if clip == "reload": res.append([(ends[0] as Vector3).distance_to(g0) < 0.015, "starts on the game's grip (%.1f cm)" % ((ends[0] as Vector3).distance_to(g0) * 100)])
		for r: Array in res: say.call(r[0], r[1]); good = good and bool(r[0])
	return good

const MARK := "EjectionCover"

func bake(path: String) -> void:
	var out := {"_about": "First-person clips made from %s with kit.gd. bone: r = turns (x y z w per key), p = places (x y z per key); one key = it stays put. length: seconds, 0 = as long as the game's rifle clip it replaces. fit: where the gun model sits on the gun bone these were made for." % G.credit,
		"fit": [snappedf(m_fit.origin.x, 0.0001), snappedf(m_fit.origin.y, 0.0001), snappedf(m_fit.origin.z, 0.0001)], "clips": {}}
	if G.has("lid"): out["cover"] = {"part": String(G.our_lid).to_lower(), "bone": gk.get_bone_name(spare_i)}   # the mod turns that part with that bone
	if G.has("bolt") and not G.clips.has("bolt"): out["bolt"] = {"part": String(G.bolt.part).to_lower(), "bone": gk.get_bone_name(bolt_i)}
	if G.has("mag2"):       # the second magazine rides on a gun bone this gun does not show
		var sr: Transform3D = gun_l[spare_i]; var sq := sr.basis.get_rotation_quaternion()
		out["spare"] = {"bone": gk.get_bone_name(spare_i), "rest": [sq.x, sq.y, sq.z, sq.w, sr.origin.x, sr.origin.y, sr.origin.z].map(func(v: float) -> float: return snappedf(v, 0.00001))}
		# and another unused bone is held 10 cm off its place all through: the mod shows the second magazine
		# only while that bone is all the way there (= the clip isn't blending in or out)
		var mr: Vector3 = (gun_l[gk.find_bone(MARK)] as Transform3D).origin
		out.spare.merge({"mark": MARK, "mark_by": 0.1, "mark_rest": [0, 0, 0, 1, mr.x, mr.y, mr.z]})
		if gk.get_bone_parent(spare_i) != main_i: push_error("spare bone is not on the gun bone")
	for clip: String in G.clips:
		var rows := {}; var c: Array = G.clips[clip]; var moves := []
		for t: float in _times(clip):
			var p := _clip_pose(clip, t); _apply(p); var mv: Vector3 = m_fit.basis * (p.bolt as Vector3)
			for v in [mv.x, mv.y, mv.z]: moves.append(snappedf(v, 0.00001))
			for sk: Skeleton3D in [ts, gk]:
				for i in sk.get_bone_count():
					var key := ("gun/" if sk == gk else "arms/") + sk.get_bone_name(i)
					if not rows.has(key): rows[key] = [[], []]
					var q := sk.get_bone_pose_rotation(i).normalized(); var qs: Array = rows[key][0]
					if not qs.is_empty() and (qs[-1] as Quaternion).dot(q) < 0.0: q = -q
					qs.append(q); (rows[key][1] as Array).append(sk.get_bone_pose_position(i))
		if G.has("mag2"): rows["gun/" + MARK][1] = [(gun_l[gk.find_bone(MARK)] as Transform3D).origin + Vector3(0.0, 0.1, 0.0)]
		var bones := {}
		for key: String in rows:
			var rs: Array = rows[key][0]; var ps: Array = rows[key][1]
			if rs.all(func(q: Quaternion) -> bool: return absf(q.dot(rs[0])) > 0.9999999): rs = [rs[0]]
			if ps.all(func(v: Vector3) -> bool: return v.distance_to(ps[0]) < 0.00005): ps = [ps[0]]
			var b := {"r": [], "p": []}
			for q: Quaternion in rs: for v in [q.x, q.y, q.z, q.w]: (b.r as Array).append(snappedf(v, 0.00001))
			for v3: Vector3 in ps: for v in [v3.x, v3.y, v3.z]: (b.p as Array).append(snappedf(v, 0.00001))
			bones[key] = b
		if G.get("late_mag", false):      # in its place, out of sight (works.gd), until it is furthest away in the hand
			var mp: Array = bones["gun/Magazine"].p; var mr2: Array = bones["gun/Magazine"].r; var cnt := mp.size() / 3; var far := 0; var fd := 0.0; var home := Vector3(mp[-3], mp[-2], mp[-1])
			for k in cnt: var dd := Vector3(mp[k * 3], mp[k * 3 + 1], mp[k * 3 + 2]).distance_to(home); if absf(float(mp[k * 3 + 2]) - home.z) > 0.02 and dd > fd: fd = dd; far = k
			for k in far:
				for q in 3: mp[k * 3 + q] = mp[mp.size() - 3 + q]
				if mr2.size() > 4: for q in 4: mr2[k * 4 + q] = mr2[mr2.size() - 4 + q]
		if clip == "bolt":      # laid over the rest: the arms and the gun, and how far the handle is moved on the gun bone
			for key: String in bones.keys(): if key.begins_with("gun/") and key != "gun/Main": bones.erase(key)
			out["layer"] = {"part": String(G.bolt.part).to_lower(), "length": c[3], "keys": c[4], "bones": bones, "moves": moves}
			continue
		(out.clips as Dictionary)[clip] = {"length": c[3], "keys": c[4], "bones": bones}
	var was: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if was is Dictionary and was.has("when") and not out.has("when"): out["when"] = was.when      # empty / partly: which reload it is
	if was is Dictionary and was.has("place"): out["place"] = was.place     # where the model sits on the gun bone (smgtest/held.gd, PLACE=1)
	var f := FileAccess.open(path, FileAccess.WRITE); f.store_string(JSON.stringify(out)); f.close(); print("  baked ", path)

func sheet(clip: String, n: int, path: String, view: String) -> void:
	var W := 480; var H := 300; var vp := SubViewport.new(); vp.size = Vector2i(W, H); vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(vp)
	game.get_parent().remove_child(game); vp.add_child(game)
	var cam := Camera3D.new(); cam.near = 0.01; vp.add_child(cam); cam.current = true
	if view == "fp": cam.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.08, 0)); cam.fov = 75
	else:
		var at := Vector3(-0.12, -0.12, 0.38); var from: Vector3 = at + ({"side": Vector3(0.85, 0.1, 0.1), "right": Vector3(-0.75, 0.25, -0.1)}.get(view, Vector3(0.45, -0.25, 0.6)) as Vector3)
		cam.transform = Transform3D(Basis.looking_at(at - from, Vector3.UP), from); cam.fov = 50
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, 150, 0); vp.add_child(sun)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.42, 0.45, 0.5); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.8; we.environment = e; vp.add_child(we)
	var c: Array = G.clips[clip]; var cols := 5; var img := Image.create(W * cols, H * ceili(n / float(cols)), false, Image.FORMAT_RGB8)
	for k in n:
		_apply(_clip_pose(clip, lerpf(c[1], c[2], k / float(n - 1))))
		for i in 2: await process_frame
		await RenderingServer.frame_post_draw
		var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); img.blit_rect(im, Rect2i(0, 0, W, H), Vector2i(k % cols * W, k / cols * H))
	img.save_png(path)

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	await _setup(a[0])
	if a[1] == "sheet": await sheet(a[2], int(a[3]), a[4], a[5] if a.size() > 5 else "side")
	else:
		var good := check()
		if a[1] == "bake":
			if good: bake(a[2])
			else: print("  NOT baked: fix the FAILs above")
	quit(0)
