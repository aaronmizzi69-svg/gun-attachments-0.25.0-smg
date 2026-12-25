extends Node
## Gun Attachments 0.37.0: a look at the gun in your hands, a different one for each gun (inspect/<gun>.json, made with
## retarget/kit_inspect.gd in the workspace). Laid over the game's own animations with pose_layer.gd, on this player's
## first-person view only, so nothing of the game's is replaced. Shooting, aiming, reloading, putting the gun away or
## opening a menu ends it at once.
## The key: the first of KEYS that nothing in the game's input list uses.

const OwnClips := preload("res://mods/gun_attachments/guns/own_clips.gd")
const PoseLayer := preload("res://mods/gun_attachments/guns/pose_layer.gd")
const KEYS: Array[Key] = [KEY_N, KEY_J, KEY_K, KEY_H, KEY_O, KEY_Y, KEY_P]
const DIR := "res://mods/gun_attachments/guns/inspect/"
const IN := 0.10                         # seconds to come in, and to be gone when something ends it
const OUT := 0.12

var mod: Node
var key: Key = KEY_NONE
var _view: Node3D
var _gun: StringName = &""
var _mods: Array = []
var _parts: Array = []                   # [part rows, numbers]
var _layer := {}
var _t := -1.0
var _w := 0.0
var _ending := false
var _rounds := 0
var _files := {}


func _init() -> void:
	name = "Inspect"
	process_priority = 50                # after the gun views and the mod's own parts


func _ready() -> void:
	key = _free_key()


static func _free_key() -> Key:
	var used := {}
	for action: StringName in InputMap.get_actions():
		if String(action).begins_with("ui_") or String(action).begins_with("spatial_editor"):
			continue
		for e: InputEvent in InputMap.action_get_events(action):
			if e is InputEventKey:
				for code: int in [(e as InputEventKey).keycode, (e as InputEventKey).physical_keycode]:
					used[code & ~KEY_MODIFIER_MASK] = true
	for k: Key in KEYS:
		if not used.has(int(k)):
			return k
	return KEY_NONE


## Is there one for this gun?
func has(gun: StringName) -> bool:
	return key != KEY_NONE and not _file(gun).is_empty()


func _file(gun: StringName) -> Dictionary:
	if not _files.has(gun):
		_files[gun] = {}
		var path := DIR + String(gun) + ".json"
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
		if data is Dictionary and (data as Dictionary).get("layer") is Dictionary:
			_files[gun] = (data as Dictionary).layer
	return _files[gun]


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo or key == KEY_NONE or k.shift_pressed or k.ctrl_pressed or k.alt_pressed:
		return
	if (k.keycode if k.keycode != KEY_NONE else k.physical_keycode) != key or not UIManager.gameplay_has_focus():
		return
	var me: Node = mod.call(&"local_player")
	var gun: ItemData = mod.call(&"_drawn_gun", me)
	if gun != null and start(me, gun.id):
		get_viewport().set_input_as_handled()


func playing() -> bool:
	return _t >= 0.0


func start(me: Node, gun: StringName) -> bool:
	if playing() or not has(gun):
		return playing()
	var view: Node3D = null
	for v: Variant in mod.call(&"views_of", me):
		if is_instance_valid(v) and (v as Node3D).is_visible_in_tree() and StringName((v as Object).call(&"_weapon_id")) == gun:
			view = v
	if view == null or _busy(me, view) or not _attach(view, gun):
		return false
	_t = 0.0
	_w = 0.0
	_ending = false
	_rounds = _in_mag(me)
	Sfx.play_ui(&"holster", -16.0)
	return true


func _in_mag(me: Node) -> int:
	return int(me.call(&"magazine_rounds", _gun)) if me.has_method(&"magazine_rounds") else 0


func _busy(me: Node, view: Node3D) -> bool:
	var hand: Variant = me.get(&"hand")
	return bool(view.get(&"_busy")) or (me.has_method(&"is_reloading") and bool(me.call(&"is_reloading"))) \
		or (is_instance_valid(hand) and hand is Object and bool((hand as Object).get(&"_aiming")))


func _attach(view: Node3D, gun: StringName) -> bool:
	_detach()
	_layer = _file(gun)
	if view.find_child("GAStock", true, false) != null and not _file(StringName(String(gun) + "_stock")).is_empty():
		_layer = _file(StringName(String(gun) + "_stock"))      # no twirl with a stock on: it would swing through your face
	var anim := view.get(&"_anim") as AnimationPlayer
	var base := anim.get_node_or_null(anim.root_node) if anim != null else null
	if base == null:
		return false
	var roots := OwnClips.bone_roots(anim)
	if roots.size() < 2:
		return false
	for which: String in ["arms", "gun"]:
		var skel := base.get_node_or_null(NodePath(roots[which])) as Skeleton3D
		var m := PoseLayer.new()
		if skel == null or not m.setup(_layer, which, skel):
			m.free()
			_detach()
			return false
		m.name = "InspectPose"
		skel.add_child(m)
		_mods.append(m)
	_view = view
	_gun = gun
	var gun_skel := (_mods[1] as Node).get_parent()
	for word: String in _layer.get("moves", {}):
		for mount: Node in gun_skel.get_children():
			if not (mount is BoneAttachment3D) or String((mount as BoneAttachment3D).bone_name) != OwnClips.GUN_BONE:
				continue
			for n: Node in mount.find_children("*", "MeshInstance3D", true, false):
				if String(n.name).to_lower().begins_with(word):
					var row := OwnClips._part(n as Node3D, mount as Node3D)
					_parts.append([row, _layer.moves[word]])
					if bool(_layer.get("riders", false)) and word == "barrels":      # what is fitted on the barrels opens with them
						for ride: Dictionary in OwnClips._riders({"parts": [row]}, view):
							_parts.append([ride, _layer.moves[word]])
	for p: Array in _parts:
		(p[0].node as Node).set_meta(OwnClips.HOME_META, p[0].own)
	return true


func _detach() -> void:
	for p: Array in _parts:
		if is_instance_valid(p[0].node):
			(p[0].node as Node).remove_meta(OwnClips.HOME_META)
			(p[0].node as Node3D).transform = p[0].own
	_parts.clear()
	for m: Variant in _mods:
		if is_instance_valid(m):
			(m as Node).queue_free()
	_mods.clear()
	_view = null
	_t = -1.0


## v0.38.0: on the gun range: the stand-in's own (range_hands.gd), with a menu open.
var on_range := false


func _process(delta: float) -> void:
	if _t < 0.0:
		return
	if not is_instance_valid(_view):
		_detach()
		return
	var me: Node = mod.call(&"local_player")
	var held: ItemData = mod.call(&"_drawn_gun", me) if me != null else null
	if held == null or held.id != _gun or not _view.is_visible_in_tree():
		_detach()                       # the gun is gone: nothing to fade
		return
	if _busy(me, _view) or _in_mag(me) != _rounds or not (on_range or UIManager.gameplay_has_focus()):
		_ending = true
	var length := float(_layer.length)
	_t += delta
	_w = _w - delta / OUT if _ending else minf(1.0, _w + delta / IN)
	if _w <= 0.0 or _t >= length:
		_detach()
		return
	var at := _t / length
	var amount := smoothstep(0.0, 1.0, _w)
	for m: Variant in _mods:
		if is_instance_valid(m):
			m.set(&"at", at)
			m.set(&"amount", amount)
	var keys := int(_layer.keys)
	var k := mini(int(at * (keys - 1)), keys - 2)
	var x := at * (keys - 1) - k
	for p: Array in _parts:
		var part: Dictionary = p[0]
		if not is_instance_valid(part.node):
			continue
		var by := Transform3D.IDENTITY.interpolate_with(_key(p[1], k).interpolate_with(_key(p[1], k + 1), x), amount)
		(part.node as Node3D).transform = (part.up as Transform3D).affine_inverse() * by * (part.at as Transform3D)


static func _key(v: Array, k: int) -> Transform3D:
	var i := k * 7
	return Transform3D(Basis(Quaternion(v[i], v[i + 1], v[i + 2], v[i + 3]).normalized()), Vector3(v[i + 4], v[i + 5], v[i + 6]))
