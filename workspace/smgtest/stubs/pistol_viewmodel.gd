class_name PistolViewmodel extends Node3D
## Stand-in for the game's view (its source is not here): same fields and tree layout as the mod relies on.
static var shared: AnimationLibrary          # one library for every rifle view, like the game's packed scene
static var clip_names := {&"idle": "idle_loop", &"aim_start": "aimIdle_loop", &"aim_idle": "aimIdle_loop", &"reload": "reload", &"draw": "draw", &"fire": "fire", &"aim_fire": "aimFire", &"holster": "holster"}
var sway_amount := 0.0; var sway_return := 0.0; var flash_scale := 1.0
var _rest_position := Vector3.ZERO; var _rest_rotation := Vector3.ZERO
var _anim: AnimationPlayer; var _tree: AnimationTree; var _clips := {}; var _model: Node3D
static var puts_away := 0      # switch.gd: 1 = the holster clip plays and then the view is hidden, 2 = hidden at once; 0: neither (the older tests)
var _busy := false; var _oneshot := &""; var _want_aim := false; var _t := 0.0; var _eq := false; var _mz: Marker3D
static func glb(p: String) -> Node3D:
	var d := GLTFDocument.new(); var s := GLTFState.new(); d.append_from_file(ProjectSettings.globalize_path("res://").path_join("../retarget/" + p), s); return d.generate_scene(s) as Node3D
static func lib() -> AnimationLibrary:
	if shared: return shared
	shared = AnimationLibrary.new()
	for f in ["idle_loop", "aimIdle_loop", "reload", "draw", "fire", "aimFire"]:
		var sc := glb("game/pistol_%s.glb" % f); var ap := sc.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var n := ap.get_animation_list()[0]; var an := ap.get_animation(n).duplicate(true) as Animation
		for k in an.get_track_count():
			var parts := str(an.track_get_path(k)).split("/")
			an.track_set_path(k, NodePath("%s/Skeleton3D:%s" % [parts[0], parts[-1]]))
		shared.add_animation(f, an); sc.free()
	shared.add_animation("holster", shared.get_animation("draw").duplicate(true))
	return shared
func _ready() -> void:
	_rest_position = position; _rest_rotation = rotation
	_clips = clip_names.duplicate()
	_model = glb("game/Base_Pistol.glb"); add_child(_model)
	_anim = AnimationPlayer.new(); _model.add_child(_anim); _anim.add_animation_library("", lib()); _anim.root_node = _anim.get_path_to(_model)
	var bt := AnimationNodeBlendTree.new(); var sm := AnimationNodeStateMachine.new()
	sm.add_node(&"hip", _anim_node(&"idle")); var go := AnimationNodeStateMachineTransition.new(); go.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_AUTO; sm.add_transition(&"Start", &"hip", go)
	bt.add_node(&"stance", sm); bt.add_node(&"clip", _anim_node(&"draw")); var os := AnimationNodeOneShot.new(); os.fadein_time = 0.08; os.fadeout_time = 0.12
	bt.add_node(&"shot", os); bt.connect_node(&"shot", 0, &"stance"); bt.connect_node(&"shot", 1, &"clip"); bt.connect_node(&"output", 0, &"shot")
	_tree = AnimationTree.new(); _model.add_child(_tree); _tree.tree_root = bt; _tree.anim_player = _tree.get_path_to(_anim); _tree.root_node = _tree.get_path_to(_model); _tree.active = true
	var g := gun_skeleton(); var ba := BoneAttachment3D.new(); g.add_child(ba); ba.bone_name = "Main"; _mz = Marker3D.new(); ba.add_child(_mz)
	_mz.position = Vector3(0.323343, 0.184359, 0.002537)   # the end of the barrel, as retarget.gd _ga_fit measures it
	_mz.basis = Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT)      # its -Z down the barrel, as in the game's scenes
func _anim_node(k: StringName) -> AnimationNodeAnimation:
	var a := AnimationNodeAnimation.new(); a.animation = clip_names[k]; return a
func gun_skeleton() -> Skeleton3D: return _model.find_children("*", "Skeleton3D", true, false).filter(func(s): return s.get_bone_count() < 20)[0]
func _muzzle() -> Node3D: return _mz
func clip_length(k: StringName) -> float: return _anim.get_animation(_clips[k]).length
func _shot(k: StringName) -> void:
	((_tree.tree_root as AnimationNodeBlendTree).get_node(&"clip") as AnimationNodeAnimation).animation = _clips[k]
	_tree.set("parameters/shot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE); _busy = true; _oneshot = k; _t = clip_length(k)
func play_reload() -> void: _shot(&"reload")
func play_fire() -> void: _shot(&"aim_fire" if _is_ads() else &"fire")
func set_equipped(on: bool) -> void:
	_eq = on
	if puts_away > 0:
		if on: visible = true; _set_tree_active(true)
		elif puts_away == 1: _shot(&"holster")
		else: _busy = false; visible = false; _set_tree_active(false)
	if on: _shot(&"draw")
func is_equipped() -> bool: return _eq
func is_busy() -> bool: return _busy
func set_aiming(a: bool) -> void: _want_aim = a
func set_moving(_m: bool) -> void: pass
func set_skin_tone(_x) -> void: pass
func skin_tone() -> int: return 0
func _weapon_id() -> StringName: return &"pistol"
func _set_tree_active(on: bool) -> void:
	if puts_away > 0: _tree.active = on
func _is_ads() -> bool: return false
func _tick_aim() -> void: pass
func _process(d: float) -> void:
	_t -= d
	if _t <= 0.0:
		if puts_away == 1 and _busy and _oneshot == &"holster" and not _eq: visible = false; _set_tree_active(false)
		_busy = false
	_tick_aim()

func _stance_name() -> StringName:      # aim.gd: the state its own guns are in
	var pb: Variant = _tree.get("parameters/stance/playback"); return (pb as AnimationNodeStateMachinePlayback).get_current_node() if pb is AnimationNodeStateMachinePlayback else &""
