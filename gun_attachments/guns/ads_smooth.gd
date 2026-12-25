extends RefCounted
## Gun Attachments 0.17.3: smooth aiming for this mod's own first-person gun views (the five view
## scripts in guns/ hold one of these). The game blends hip fire and aiming with a small state
## machine: the aim-in clip plays, then the aim loop, and letting go plays the aim-in clip
## backwards from its end. Let go half way in and the arms jump to the end of the clip first, and
## each change is an 80 ms cross-fade, so quick taps look jerky.
## Here the view's "stance" becomes a blend tree driven by one number, the aim weight (0 hip, 1
## aimed), which follows the aim button like a critically damped spring (no overshoot, no jump when
## it turns round):
##   ads blend   hip pose -> aim pose over the first HIP_IN of the weight, eased
##   aim_seek    the aim-in clip held at weight x its length, so it scrubs both ways
##   aim_mix     aim-in clip -> aim loop over the last part (from LOOP_FROM), eased
## The animation tree and player also update every rendered frame (not on physics ticks).
## main.gd reads weight() for the optic line-up and zoom, and sets aim_speed from the gun's
## handling (attachments that make aiming faster or slower).
## If the view's tree isn't the game's usual one, nothing is changed and the game's own aiming runs.

const IN_W := 12.0                      # spring rate aiming in (per second; higher = quicker)
const OUT_W := 15.0                     # and letting go
const HIP_IN := 0.45                    # the hip -> aim pose blend is done by this weight (v0.33.0: 0.18, too sudden)
const LOOP_FROM := 0.8                  # the aim loop takes over from here

var on := false                         # the blend tree is in place
var failed := false                     # tried and not possible on this view: the game's aiming runs
var x := 0.0                            # the aim weight
var vel := 0.0
var aim_speed := 1.0                    # main.gd: the gun's aim speed (1 = normal)
var _dt := 0.0
var _clip_len := 0.0


## Each frame, before the view's own _process.
func pre(view: Node, delta: float) -> void:
	_dt = delta
	if on or failed:
		return
	var tree := view.get(&"_tree") as AnimationTree
	if tree != null and tree.active and (view as Node3D).visible and not bool(view.get(&"_busy")):
		build(view)


## Replaces the view's state-machine stance with the blend tree. True when it is in place.
func build(view: Node) -> bool:
	failed = true
	var tree := view.get(&"_tree") as AnimationTree
	var anim := view.get(&"_anim") as AnimationPlayer
	var clips: Variant = view.get(&"_clips")
	if tree == null or anim == null or not (clips is Dictionary) or not view.has_method(&"_anim_node"):
		return false
	for key: StringName in [&"aim_start", &"aim_idle"]:
		if not (clips as Dictionary).has(key):
			return false
	var root := tree.tree_root as AnimationNodeBlendTree
	if root == null or not root.has_node(&"stance") or not root.has_node(&"shot"):
		return false
	var old := root.get_node(&"stance") as AnimationNodeStateMachine
	if old == null or not old.has_node(&"hip"):
		return false
	var clip := anim.get_animation(String((clips as Dictionary)[&"aim_start"]))
	if clip == null or clip.length <= 0.0:
		return false
	_clip_len = clip.length
	var was_aim := false
	var pb: Variant = tree.get(&"parameters/stance/playback")
	if pb is AnimationNodeStateMachinePlayback:
		var cur := String((pb as AnimationNodeStateMachinePlayback).get_current_node())
		was_aim = cur == "aim" or cur == "aim_in"
	var hip := old.get_node(&"hip")
	old.remove_node(&"hip")             # one node can only sit in one graph
	var stance := AnimationNodeBlendTree.new()
	stance.add_node(&"hip", hip, Vector2(20, 40))
	stance.add_node(&"aim_in", view.call(&"_anim_node", &"aim_start") as AnimationNode, Vector2(20, 160))
	stance.add_node(&"aim_seek", AnimationNodeTimeSeek.new(), Vector2(200, 160))
	stance.add_node(&"aim", view.call(&"_anim_node", &"aim_idle") as AnimationNode, Vector2(20, 280))
	stance.add_node(&"aim_mix", AnimationNodeBlend2.new(), Vector2(380, 200))
	stance.add_node(&"ads", AnimationNodeBlend2.new(), Vector2(560, 100))
	stance.connect_node(&"aim_seek", 0, &"aim_in")
	stance.connect_node(&"aim_mix", 0, &"aim_seek")
	stance.connect_node(&"aim_mix", 1, &"aim")
	stance.connect_node(&"ads", 0, &"hip")
	stance.connect_node(&"ads", 1, &"aim_mix")
	stance.connect_node(&"output", 0, &"ads")
	var walk: Variant = tree.get(&"parameters/stance/hip/loco/blend_amount")
	root.disconnect_node(&"shot", 0)
	root.remove_node(&"stance")
	root.add_node(&"stance", stance, Vector2(40, 80))
	root.connect_node(&"shot", 0, &"stance")
	tree.set(&"parameters/stance/hip/loco/blend_amount", float(walk) if walk != null else 0.0)
	for mixer: AnimationMixer in [tree, anim]:
		mixer.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	x = 1.0 if was_aim else 0.0
	vel = 0.0
	_make_kick(view, anim, clips as Dictionary)
	on = true
	failed = false
	_apply(tree)
	return true


## The view's tree was switched on or off (drawn, holstered): start from hip.
func reset() -> void:
	x = 0.0
	vel = 0.0


## In place of the game's _tick_aim: moves the weight towards the aim button and poses the arms.
func tick(view: Node, want: bool) -> void:
	var tree := view.get(&"_tree") as AnimationTree
	if tree == null:
		return
	_step(1.0 if want else 0.0, clampf(_dt, 0.0, 0.1))
	_apply(tree)


func weight() -> float:
	return x if on else -1.0


func is_ads() -> bool:
	return x > 0.5


func _apply(tree: AnimationTree) -> void:
	tree.set(&"parameters/stance/ads/blend_amount", ease_in_out(x / HIP_IN))
	tree.set(&"parameters/stance/aim_mix/blend_amount", ease_in_out((x - LOOP_FROM) / (1.0 - LOOP_FROM)))
	tree.set(&"parameters/stance/aim_seek/seek_request", clampf(x, 0.0, 1.0) * _clip_len)


# Critically damped spring towards `target`, solved exactly for the frame's time (steady at any
# frame rate).
func _step(target: float, d: float) -> void:
	if d <= 0.0:
		return
	var w := (IN_W if target > x else OUT_W) * clampf(aim_speed, 0.5, 2.0)
	var e := x - target
	var a := vel + w * e
	var k := exp(-w * d)
	x = target + (e + a * d) * k
	vel = (vel - w * a * d) * k
	if x <= 0.0 or x >= 1.0:
		x = clampf(x, 0.0, 1.0)
		vel = 0.0
	if absf(x - target) < 0.0005 and absf(vel) < 0.005:
		x = target
		vel = 0.0


# ---- A SHOT WHILE AIMED (v0.38.0) ----------------------------------------------------------------------
# The game's rifle has one fire clip, made from the hip: fired while aimed, it threw the gun down to the hip and back
# for every shot. Aimed in, the arms keep the aim pose and only the clip's kick is added: how the gun moves in it,
# given to the gun and the arms as one, so the hands stay on it. Guns with an aimed fire clip of their own (the game's
# pistol and shotgun) play that one, and nothing here is used.

const KICK := "ga_aimed_"
var _kick := &""


func _make_kick(view: Node, anim: AnimationPlayer, clips: Dictionary) -> void:
	if not clips.has(&"fire") or not view.has_method(&"gun_skeleton"):
		return
	var fire := String(clips[&"fire"])
	var gun := view.call(&"gun_skeleton") as Skeleton3D
	var root := anim.get_node_or_null(anim.root_node)
	var lib := anim.get_animation_library(&"") if anim.has_animation_library(&"") else null
	if gun == null or root == null or lib == null or not lib.has_animation(fire):
		return
	if lib.has_animation(KICK + fire):
		_kick = StringName(KICK + fire)
		return
	var shot := lib.get_animation(fire)
	var hold := lib.get_animation(String(clips[&"aim_idle"])) if lib.has_animation(String(clips[&"aim_idle"])) else null
	var main := NodePath("%s:Main" % root.get_path_to(gun))
	if hold == null or hold.find_track(main, Animation.TYPE_ROTATION_3D) < 0 or shot.find_track(main, Animation.TYPE_ROTATION_3D) < 0:
		return
	var out := hold.duplicate(true) as Animation
	out.length = shot.length
	out.loop_mode = Animation.LOOP_NONE
	var steps := maxi(2, ceili(shot.length * 60.0))
	var at := gun.global_transform * _pose_in(hold, main, gun.get_bone_rest(gun.find_bone("Main")), 0.0)
	var from := _pose_in(shot, main, gun.get_bone_rest(gun.find_bone("Main")), 0.0)
	for t in range(out.get_track_count() - 1, -1, -1):
		var path := out.track_get_path(t)
		var kind := out.track_get_type(t)
		if path.get_subname_count() == 0 or not kind in [Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D, Animation.TYPE_SCALE_3D]:
			out.remove_track(t)
			continue
		while out.track_get_key_count(t) > 0:
			out.track_remove_key(t, 0)
		var skel := root.get_node_or_null(NodePath(path.get_concatenated_names())) as Skeleton3D
		var bone := skel.find_bone(path.get_concatenated_subnames()) if skel != null else -1
		if bone < 0:
			out.remove_track(t)
			continue
		var still := _pose_in(hold, path, skel.get_bone_rest(bone), 0.0)
		if kind == Animation.TYPE_SCALE_3D:
			out.scale_track_insert_key(t, 0.0, still.basis.get_scale())
			continue
		if skel.get_bone_parent(bone) >= 0:
			if kind == Animation.TYPE_POSITION_3D:
				out.position_track_insert_key(t, 0.0, still.origin)
			else:
				out.rotation_track_insert_key(t, 0.0, still.basis.get_rotation_quaternion())
			continue
		var inv := skel.global_transform.affine_inverse()
		for i in steps + 1:
			var s := shot.length * i / steps
			var by := from.affine_inverse() * _pose_in(shot, main, gun.get_bone_rest(gun.find_bone("Main")), s)
			var now := inv * at * by * at.affine_inverse() * skel.global_transform * still
			if kind == Animation.TYPE_POSITION_3D:
				out.position_track_insert_key(t, s, now.origin)
			else:
				out.rotation_track_insert_key(t, s, now.basis.orthonormalized().get_rotation_quaternion())
	lib.add_animation(KICK + fire, out)
	_kick = StringName(KICK + fire)


static func _pose_in(clip: Animation, path: NodePath, rest: Transform3D, t: float) -> Transform3D:
	var p := clip.find_track(path, Animation.TYPE_POSITION_3D)
	var r := clip.find_track(path, Animation.TYPE_ROTATION_3D)
	return Transform3D(Basis(clip.rotation_track_interpolate(r, t) if r >= 0 else rest.basis.get_rotation_quaternion()),
		clip.position_track_interpolate(p, t) if p >= 0 else rest.origin)


## Right after the view's own play_fire().
func fired(view: Node) -> void:
	if not on or x < 0.5 or _kick == &"":
		return
	var tree := view.get(&"_tree") as AnimationTree
	var root := tree.tree_root as AnimationNodeBlendTree if tree != null else null
	if root == null:
		return
	var links: Variant = root.get(&"node_connections")
	if not links is Array:
		return
	for i in range(0, (links as Array).size() - 2, 3):       # what goes into, at which input, what comes from
		if String(links[i]) == "shot" and int(links[i + 1]) == 1:
			var clip := root.get_node(StringName(links[i + 2])) as AnimationNodeAnimation
			if clip != null and String(clip.animation) == String((view.get(&"_clips") as Dictionary).get(&"fire", "")):
				clip.animation = _kick


static func ease_in_out(t: float) -> float:
	var c := clampf(t, 0.0, 1.0)
	return c * c * (3.0 - 2.0 * c)
