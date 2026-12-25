extends RefCounted
## Gun Attachments 0.33.0: brings a gun's sight (iron sights, scope, or a fitted optic) onto the middle of the
## screen while you aim in, in one smooth movement. Used by mod_gun.gd, ar15/main.gd, sniper_rifle/main.gd and
## main.gd (fitted optics); each keeps one of these per gun.
##
## Before, the correction was measured once, after 0.2 s of steady aiming, and added in step with the aim button. The
## first aim snapped, and the arms had the gun up before the correction was in: it came up too high and then sank.
## (With an optic on this mod's own guns it was not measured at all: their views have had no "aim" stance since
## 0.17.3.) Now the sight's place is read from the arms every frame, and the view is moved so that the sight goes
## straight from where it was at the hip to the middle, and stays there. A shot's kick is seen as before: the
## correction holds still while the gun fires.

const FREE := 0.12                      # the first part of the aim: the movement takes over from the hip pose
const SETTLE := 0.6                     # seconds fully aimed until the arms have stopped (the game's own clips run on)
const LATE := 50                        # process_priority for what calls this: after the game's views and their arms
const SLOW := 0.12                      # seconds: how gently the arms' own small sway is taken out once aimed in

var fix: Variant = null                 # true once lined up; false: it looked wrong, the game's pose stays
var error := ""                         # why, when it is false
var turn_deg := 0.0
var moved := 0.0
var _hip := Vector2.ZERO                # the sight from the hip: its place on the screen (metres across per metre away)
var _hip_dir := Vector3.FORWARD
var _seen := false
var _now := Transform3D.IDENTITY        # the correction in use
var _tau := 0.0
var _steady := 0.0
var _set: Variant = null                # v0.38.0: the correction once lined up; a shot leaves it as it is
var _rest_t := 9.0                      # seconds since the last shot (the arms glide back for a moment after it)
const AFTER := 0.25


func reset() -> void:
	fix = null
	_tau = 0.0
	_steady = 0.0
	_seen = false
	_set = null
	_now = Transform3D.IDENTITY


## The rest pose for this frame. `space`: the node that `rear` and `front` (points on the sight line) are in; `pos`,
## `rot`: the view's own rest pose; `t`: how far aimed in, 0..1; opts: raise, drop, push (metres), max_deg, max_m.
func pose(view: Node3D, space: Node3D, rear: Vector3, front: Vector3, pos: Vector3, rot: Vector3, t: float, delta: float, opts: Dictionary = {}) -> Transform3D:
	var base := Transform3D(Basis.from_euler(rot), pos)
	if fix is bool and not fix or not view.is_inside_tree() or not space.is_inside_tree():
		return base
	# where the sight would be with the view at rest: from the arms alone, without the view's sway
	_fresh(space)
	var in_view := view.global_transform.affine_inverse() * space.global_transform
	var rest := base * Transform3D(Basis.from_scale(view.scale), Vector3.ZERO)
	var a := rest * (in_view * rear)
	var dir := rest * (in_view * front) - a
	if dir.length() < 0.000001:
		fix = false
		error = "the sight could not be measured"
		return base
	dir = dir.normalized()
	if t <= 0.001 or not _seen:
		var away := maxf(-a.z, 0.05)
		_hip = Vector2(a.x, a.y) / away
		_hip_dir = dir
		_seen = true
	if t <= 0.001:
		_tau = 0.0
		_steady = 0.0
		_now = Transform3D.IDENTITY
		return base
	var full := t >= 0.99
	var busy := bool(view.get(&"_busy"))
	_rest_t = 0.0 if busy else _rest_t + delta
	if full and _set is Transform3D and _rest_t < AFTER:
		_now = _set
		_steady = SETTLE
		return _now * base                      # a shot (or a reload begun while aimed): its movement is seen
	var s := t * t * (3.0 - 2.0 * t)
	var free := clampf(t / FREE, 0.0, 1.0)
	free = free * free * (3.0 - 2.0 * free)
	var push := -float(opts.get("push", 0.0)) * s
	var drop := -(float(opts.get("raise", 0.0)) + float(opts.get("drop", 0.0))) * s
	var way := dir.slerp(_hip_dir.slerp(Vector3.FORWARD, s), free).normalized()
	var turn := Basis.IDENTITY if dir.angle_to(way) < 0.0001 else Basis(Quaternion(dir, way))
	var b := turn * a
	var far := maxf(-(b.z + push), 0.05)        # how far away the sight is then
	var line := _hip * (1.0 - s) * far + Vector2(0.0, drop)
	var want := Vector2(a.x, a.y).lerp(line, free)
	var out := Transform3D(turn, Vector3(want.x - b.x, want.y - b.y, push))
	_tau = move_toward(_tau, SLOW if _steady >= SETTLE else 0.0, delta * 0.5)
	_now = out if _tau <= 0.0 else _now.interpolate_with(out, 1.0 - exp(-delta / _tau))
	_steady = _steady + delta if full else 0.0
	if fix == null and _steady >= SETTLE:
		turn_deg = rad_to_deg(turn.get_rotation_quaternion().get_angle())
		moved = Vector2(out.origin.x, out.origin.y).length()
		fix = turn_deg <= float(opts.get("max_deg", 20.0)) and moved <= float(opts.get("max_m", 0.3))
		if not fix:
			error = "the needed correction looks wrong (%.1f deg, %.3f m)" % [turn_deg, moved]
			return base
	if full and _steady >= SETTLE and _rest_t >= AFTER + 0.3 and out.origin.distance_to(_now.origin) < 0.002:
		_set = _now
	return _now * base


# What hangs on a bone is only moved at the end of the frame: to where the arms are now.
static func _fresh(space: Node) -> void:
	var at := space
	while at != null:
		if at is BoneAttachment3D:
			if at.has_method(&"on_skeleton_update"):
				at.call(&"on_skeleton_update")
			return
		at = at.get_parent()


## Gives the view its rest pose, and moves it there now: the view has placed itself for this frame already, and a
## frame late the sight would trail the arms.
static func put(view: Node3D, rest: Transform3D) -> void:
	var was := Transform3D(Basis.from_euler(view.get(&"_rest_rotation") as Vector3), view.get(&"_rest_position") as Vector3)
	view.set(&"_rest_position", rest.origin)
	view.set(&"_rest_rotation", rest.basis.get_euler())
	if not rest.is_equal_approx(was):
		view.transform = rest * was.affine_inverse() * view.transform


## How far the arms are aimed in: this mod's own views say (ads_smooth.gd), else the hand's value.
static func weight(view: Object, aim_t: float) -> float:
	if view != null and view.has_method(&"ads_weight"):
		var w := float(view.call(&"ads_weight"))
		if w >= 0.0:
			return w
	return aim_t
