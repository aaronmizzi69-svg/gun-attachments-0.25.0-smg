extends RefCounted
## Gun Attachments 0.38.0: the parts of a gun that move by themselves in first person, driven by mod_gun.gd each frame:
##   "spin": {"part", "steps", "secs"}   a revolver's cylinder, one step round for each shot
##   "string": {"steps": names, "bolt"}  a crossbow's bow and string (one mesh per step, let go .. drawn) and the bolt on it
##   "layer" in the clips file           a bolt handle worked by hand after each shot (like the DKS-501's)

const OwnClips := preload("res://mods/gun_attachments/guns/own_clips.gd")
const HAND_START := 0.18                 # seconds after the shot the hand leaves the grip
const HAND_FADE := 0.08

var _cfg := {}
var _spin: Array = []                    # [node, its own transform, the axis' place]
var _with: Array = []                    # what turns with it: [node, its own transform]
var _spin_t := -1.0
var _bows: Array = []
var _bolt: MeshInstance3D = null
var _lever: MeshInstance3D = null
var _lever_own := Basis.IDENTITY
var _drawn := 1.0
var _loaded := true
var _busy := false
var _far := 0.0
var _layer := {}
var _layer_t := -1.0
var _show := 0.0


## Only the drawn bow shows, wherever the model stands still (on the ground, in the shop, in other players' hands).
static func rest(model: Node, cfg: Dictionary) -> void:
	var s: Dictionary = cfg.get("string", {})
	var steps: Array = s.get("steps", [])
	for i in steps.size() - 1:
		var n := model.find_child(String(steps[i]), true, false) as Node3D
		if n != null:
			n.visible = false


func setup(view: Node3D, model: Node3D, data: Dictionary, cfg: Dictionary) -> void:
	_cfg = cfg
	if model == null:
		return
	var spin: Dictionary = cfg.get("spin", {})
	if not spin.is_empty():
		var n := model.find_child(String(spin.part), true, false) as MeshInstance3D
		if n != null:
			_spin = [n, n.transform, n.transform * n.mesh.get_aabb().get_center()]
			for also: String in spin.get("with", []):      # v0.39.0: the rounds in it
				var r := model.find_child(also, true, false) as MeshInstance3D
				if r != null:
					_with.append([r, r.transform])
	var s: Dictionary = cfg.get("string", {})
	for step: String in s.get("steps", []):
		var b := model.find_child(step, true, false) as MeshInstance3D
		if b != null:
			_bows.append(b)
	if not _bows.is_empty():
		_bolt = model.find_child(String(s.bolt), true, false) as MeshInstance3D
		_lever = model.find_child(String(s.lever), true, false) as MeshInstance3D
		if _lever != null:
			_lever_own = _lever.transform.basis.orthonormalized()
	_layer = OwnClips.bolt_layer(view, model, data) if data.has("layer") else {}


func shot() -> void:
	if not _spin.is_empty():
		_spin_t = 0.0
	if not _layer.is_empty():
		_layer_t = 0.0


## Put away: everything where it belongs.
func stop() -> void:
	if _spin_t >= 0.0:
		_spin_t = -1.0
		if is_instance_valid(_spin[0]):
			(_spin[0] as Node3D).transform = _spin[1]
			_turn_with(Transform3D.IDENTITY)
	if _layer_t >= 0.0 or _show > 0.0:
		_layer_t = -1.0
		_show = 0.0
		OwnClips.pose_bolt(_layer, 0.0, 0.0)
	_busy = false


func tick(view: Node3D, rounds: int, aim: float, delta: float) -> void:
	var reloading := bool(view.get(&"_busy")) and StringName(view.get(&"_oneshot")) == &"reload"
	if _spin_t >= 0.0 and is_instance_valid(_spin[0]):
		var spin: Dictionary = _cfg.spin
		_spin_t += delta
		var u := clampf(_spin_t / float(spin.secs), 0.0, 1.0)
		if u >= 1.0 or reloading:           # every chamber looks the same: it starts from its place again
			_spin_t = -1.0
			(_spin[0] as Node3D).transform = _spin[1]
			_turn_with(Transform3D.IDENTITY)
		else:
			var turn := Basis(Vector3.BACK, TAU / float(spin.steps) * u * u * (3.0 - 2.0 * u))
			var at: Vector3 = _spin[2]
			(_spin[0] as Node3D).transform = Transform3D(turn, at - turn * at) * (_spin[1] as Transform3D)
			_turn_with(Transform3D(turn, at - turn * at))
	if not _bows.is_empty():
		_tick_string(reloading, rounds, delta)
	if not _layer.is_empty():
		_tick_layer(reloading, aim, delta)


func _turn_with(by: Transform3D) -> void:
	for row: Array in _with:
		if is_instance_valid(row[0]):
			# the turn is measured beside the cylinder; the rounds may hang from the magazine's own pivot
			var over := _between((row[0] as Node3D).get_parent() as Node3D, (_spin[0] as Node3D).get_parent() as Node3D)
			(row[0] as Node3D).transform = over.affine_inverse() * by * over * (row[1] as Transform3D)


# From one node's space to one above it; nothing between them if it isn't above.
static func _between(low: Node3D, top: Node3D) -> Transform3D:
	var out := Transform3D.IDENTITY
	var n := low
	while n != null and n != top:
		out = n.transform * out
		n = n.get_parent() as Node3D
	return out if n == top else Transform3D.IDENTITY


func _tick_string(reloading: bool, rounds: int, delta: float) -> void:
	if reloading:
		if not _busy:
			_busy = true
			_drawn = 0.0
			_loaded = false
			_far = 0.0
		if _lever != null and is_instance_valid(_lever):      # the string comes back with the lever, and catches
			_drawn = maxf(_drawn, clampf(rad_to_deg(_lever_own.get_rotation_quaternion().angle_to(_lever.transform.basis.get_rotation_quaternion())) / 70.0, 0.0, 1.0))
		if _bolt != null and is_instance_valid(_bolt):        # the hand brings the bolt from below: it shows from its furthest point on
			var d := _bolt.global_position.distance_to(_lever.global_position) if _lever != null else 0.0
			if not _loaded:
				_loaded = _far > 0.15 and d < _far - 0.002
				_far = maxf(_far, d)
	else:
		_busy = false
		_drawn = 1.0 if rounds > 0 else move_toward(_drawn, 0.0, delta / 0.035)      # it lets go
		_loaded = rounds > 0
	var k := clampi(roundi(_drawn * (_bows.size() - 1)), 0, _bows.size() - 1)
	for i in _bows.size():
		if is_instance_valid(_bows[i]):
			(_bows[i] as Node3D).visible = i == k
	if _bolt != null and is_instance_valid(_bolt):
		_bolt.visible = _loaded


func _tick_layer(reloading: bool, aim: float, delta: float) -> void:
	if _layer_t >= 0.0:
		_layer_t += delta
		if reloading or _layer_t > HAND_START + float(_layer.length):
			_layer_t = -1.0
	var was := _show
	_show = move_toward(_show, 1.0 if _layer_t >= HAND_START else 0.0, delta / HAND_FADE)
	if _show > 0.0 or was > 0.0:
		OwnClips.pose_bolt(_layer, (_layer_t - HAND_START) / float(_layer.length) if _layer_t >= 0.0 else 1.0, _show * clampf(1.0 - aim, 0.0, 1.0))
