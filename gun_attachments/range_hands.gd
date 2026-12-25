extends Node3D
## Gun Attachments 0.37.0: you, on the gun range (gun_range.gd): your arms and your gun as you see them in the game, in the range's own
## small world. Nothing of the real player is touched: this stands in for one, so the gun's own script (guns/*/main.gd) drives a second
## copy of its first-person view here, with the same shots, reloads, bolt and sights. No ammo, no network, nobody sees or hears it.
## If the view can't be made, setup() says false and the range shows the gun without arms, as it would in the shop.

const OwnClips := preload("res://mods/gun_attachments/guns/own_clips.gd")
const SightLine := preload("res://mods/gun_attachments/guns/sight_line.gd")
const ScopeLook := preload("res://mods/gun_attachments/guns/scope_look.gd")
const FP := {"rifle": "res://scenes/weapons/rifle_fp.tscn", "pistol": "res://scenes/weapons/pistol_fp.tscn", "shotgun": "res://scenes/weapons/shotgun_fp.tscn"}
const ROW_META := &"ga_range_row"        # main.gd _row_for: what is fitted on the gun of whoever has this
const VIEW_META := &"ga_range_view"      # main.gd _mag_hosts: whose view the magazine moves on
const SCOPE_FROM := 0.86
const SHARED := ["hood", "_mod_id", "_cfg", "_gun_id", "_item", "_template", "_view_script", "_held_script", "_retro_cache"]


# What the gun scripts ask the player's hand for.
class Hand extends RefCounted:
	var _aiming := false
	var _aim_t := 0.0
	var current_id := &""
	var _visual: Node3D = null

	func aim_blend() -> float:
		return _aim_t


# Where the game's own gun views would be: the gun scripts take the place and the skin tone from it.
class Stand extends Node3D:
	var _rest_position := Vector3.ZERO
	var _rest_rotation := Vector3.ZERO
	var tone: Variant = null

	func skin_tone() -> Variant:
		return tone


var is_local := true
var peer_id := -1
var held_item_id := &""
var velocity := Vector3.ZERO
var rifle_view: Node3D = null
var pistol_view: Node3D = null
var shotgun_view: Node3D = null
var hand := Hand.new()
var view: Node3D = null
var rounds := 0
var aim_speed := 1.0

var _mod: Object
var _gun: Node = null                    # a second instance of the gun's script, never in the tree (null: one of the game's own guns)
var _item: ItemData
var _row := {}
var _cam: Camera3D
var _reload_left := 0.0
var _boost := 0.0
var _flips := 0
var _line: SightLine = null
var _rest: Array = []
var _over: MeshInstance3D = null
var _look: Node = null
var _over_mat: ShaderMaterial = null


func is_reloading() -> bool:
	return _reload_left > 0.0


func magazine_rounds(_id: Variant) -> int:
	return rounds


func setup(mod: Object, item: ItemData, row: Dictionary, cam: Camera3D, me: Node) -> bool:
	if me == null or not is_instance_valid(me):
		return false
	_mod = mod
	_item = item
	_row = row.duplicate()
	_cam = cam
	hand.current_id = item.id
	set_meta(ROW_META, _row)
	for which: String in FP:
		var real: Variant = me.get(which + "_view")
		var stand := Stand.new()
		if is_instance_valid(real) and real is Node3D:
			var at: Variant = ((real as Node).get_meta(&"ga_rest") if (real as Node).has_meta(&"ga_rest") else null)         # main.gd REST_META: before an optic moved it
			var pos: Variant = at[0] if at is Array else (real as Node).get(&"_rest_position")
			var rot: Variant = at[1] if at is Array else (real as Node).get(&"_rest_rotation")
			stand._rest_position = pos if pos is Vector3 else (real as Node3D).position
			stand._rest_rotation = rot if rot is Vector3 else (real as Node3D).rotation
			if (real as Node).has_method(&"skin_tone"):
				stand.tone = (real as Node).call(&"skin_tone")
		stand.position = stand._rest_position
		stand.rotation = stand._rest_rotation
		cam.add_child(stand)
		set(which + "_view", stand)
	var src: Variant = _mod.call(&"gun_node_of", item.id)
	if src != null:
		_gun = ((src as Node).get_script() as Script).new() as Node
		for key: String in SHARED:
			if key in src and key in _gun:
				_gun.set(key, (src as Node).get(key))
		if not _gun.has_method(&"_create_view") or _gun.get(&"_view_script") == null:
			return false
		view = _gun.call(&"_create_view", self) as Node3D
		_gun.set(&"_view", view)
		_gun.set(&"_view_player", self)
	else:
		view = _own_view(me, String(item.id))
	if view == null or not (view.get(&"_model") is Node3D) or not (view.get(&"_tree") is AnimationTree):
		return false
	set_meta(VIEW_META, view)
	_mod.call(&"dress_range", self, view, item, _row)
	_rest = [view.get(&"_rest_position"), view.get(&"_rest_rotation")]
	if String(_row.get("optic", "")) != "":
		_line = SightLine.new()
	return true


# One of the game's own guns: its scene, as the player has it.
func _own_view(me: Node, id: String) -> Node3D:
	if not FP.has(id) or not ResourceLoader.exists(FP[id]):
		return null
	var packed := load(FP[id]) as PackedScene
	var v := packed.instantiate() as Node3D if packed != null else null
	if v == null or not v.has_method(&"play_fire"):
		if v != null:
			v.free()
		return null
	var stand := get(id + "_view") as Stand
	var real: Variant = me.get(id + "_view")
	if is_instance_valid(real):
		for key: String in ["flash_scale", "sway_amount", "sway_return"]:
			if key in real and key in v:
				v.set(key, (real as Node).get(key))
	v.position = stand._rest_position
	v.rotation = stand._rest_rotation
	_cam.add_child(v)
	if stand.tone != null and v.has_method(&"set_skin_tone"):
		v.call(&"set_skin_tone", stand.tone)
	return v


func draw_gun() -> void:
	if view == null:
		return
	held_item_id = _item.id
	if _gun == null and not bool(view.call(&"is_equipped")):
		view.call(&"set_equipped", true)


## v0.38.0: N on the range: the same look at the gun as in the game.
func inspect() -> void:
	if view == null or not is_instance_valid(view):
		return
	if _look == null:
		_look = (load("res://mods/gun_attachments/guns/inspect.gd") as Script).new() as Node
		_look.set(&"on_range", true)
		_look.set(&"mod", self)
		_look.set_process_unhandled_key_input(false)
		add_child(_look)
	_look.call(&"start", self, _item.id)


# What inspect.gd asks main.gd for: here it is this stand-in.
func local_player() -> Node:
	return self


func _drawn_gun(_me: Variant) -> ItemData:
	return _item if held_item_id != &"" else null


func views_of(_me: Variant) -> Array:
	return [view]


func put_away() -> void:
	held_item_id = &""
	hand._aiming = false
	_reload_left = 0.0
	if _gun != null and is_instance_valid(view):
		_gun.call(&"_drive_view", 0.0)
	elif is_instance_valid(view) and bool(view.call(&"is_equipped")):
		view.call(&"set_equipped", false)


func fired(left: int) -> void:
	rounds = left
	if _gun != null and "_last_rounds" in _gun:      # v0.38.0: seen even in the frame a reload ends
		_gun.set(&"_last_rounds", left + 1)
	if _gun == null and is_instance_valid(view):
		view.call(&"play_fire")


## secs: how long the reload takes with what is fitted. Returns it, or less for the quick flip of a jungle magazine.
func reload(secs: float) -> float:
	var mag := String(_row.get("magazine", ""))
	var flip := float(_mod.call(&"_flip_of", mag))
	var key := "anim"
	if flip > 0.0:
		_flips += 1
		if _flips % 2 == 0:
			secs = maxf(0.1, secs * flip)
			key = "flip_anim"
	_reload_left = secs
	if _gun != null and "_was_reloading" in _gun:    # one reload straight after another: a new one for the arms too
		_gun.set(&"_was_reloading", false)
	_boost = clampf(float(view.call(&"clip_length", &"reload")) / maxf(secs, 0.08) - 1.0, -0.6, 12.0) if view.has_method(&"clip_length") else 0.0
	if _gun == null:
		view.call(&"play_reload")
	_mod.call(&"_play_mag", self, _item.id, key, secs)
	return secs


## Every frame, after the view's own _process. aiming: the button; returns how far the gun is up (0..1).
func tick(delta: float, aiming: bool, moving: bool, scope_zoomed: bool) -> float:
	if view == null or not is_instance_valid(view):
		return 0.0
	velocity = Vector3(1.0, 0.0, 0.0) if moving else Vector3.ZERO
	var ads: Variant = view.get(&"ads")
	if ads is Object and "aim_speed" in ads:
		ads.set(&"aim_speed", aim_speed)
	hand._aiming = aiming and not is_reloading()
	hand._aim_t = move_toward(hand._aim_t, 1.0 if hand._aiming else 0.0, delta * (5.0 if hand._aiming else 6.0) * aim_speed)
	if _gun != null:
		_gun.call(&"_drive_view", delta)
	else:
		view.call(&"set_moving", moving)
		view.call(&"set_aiming", hand._aiming)
	var t := SightLine.weight(view, hand._aim_t)
	var optic: Variant = (view.get_meta(OwnClips.OPTIC_META) if view.has_meta(OwnClips.OPTIC_META) else null)
	var def: Dictionary = {}
	if _line != null and optic is Dictionary and is_instance_valid((optic as Dictionary).get("model")):
		def = _mod.call(&"optic_def", String(_row.optic))
		var eye := float(def.get("eye", 0.03))
		SightLine.put(view, _line.pose(view, optic.model as Node3D, Vector3(0.0, eye, -0.03), Vector3(0.0, eye, 0.03),
			_rest[0], _rest[1], t, delta, {"max_deg": 40.0, "max_m": 0.5}))
	_scope(def, t, optic)
	if _reload_left > 0.0:
		_reload_left = maxf(0.0, _reload_left - delta)
		var tree := view.get(&"_tree") as AnimationTree
		if tree != null and tree.active and bool(view.get(&"_busy")) and StringName(view.get(&"_oneshot")) == &"reload" and not is_zero_approx(_boost):
			if _reload_left > 0.0:
				tree.advance(delta * _boost)
			elif _boost > 0.0:
				tree.set("parameters/shot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
	return t


# A scope's picture over the whole screen, the gun hidden behind it (main.gd and the DKS-501 do the same in the game).
func _scope(def: Dictionary, t: float, optic: Variant) -> void:
	var size := _cam.get_viewport().get_visible_rect().size
	var aspect := size.x / maxf(size.y, 1.0)
	var h := 2.0 * 0.1 * tan(deg_to_rad(_cam.fov) * 0.5)
	var its_own: Variant = _gun.get(&"_overlay") if _gun != null and "_overlay" in _gun else null
	if is_instance_valid(its_own) and (its_own as Node3D).visible:            # the DKS-501's
		(its_own as Node3D).position = Vector3(0.0, 0.0, -0.1)
		((its_own as MeshInstance3D).mesh as QuadMesh).size = Vector2(h * aspect * 1.02, h * 1.02)
		((its_own as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter(&"aspect", aspect)
	var radius := float(def.get("scope", 0.0))
	if radius <= 0.0:
		return
	var on := t >= SCOPE_FROM
	(view.get(&"_model") as Node3D).visible = not on
	if optic is Dictionary and is_instance_valid((optic as Dictionary).get("model")):
		(optic.model as Node3D).visible = not on
	if _over == null:
		_over_mat = ScopeLook.scope()
		_over = MeshInstance3D.new()
		_over.mesh = QuadMesh.new()
		_over.material_override = _over_mat
		_over.extra_cull_margin = 16.0
		_over.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_over.position = Vector3(0.0, 0.0, -0.1)
		_cam.add_child(_over)
	_over.visible = on
	(_over.mesh as QuadMesh).size = Vector2(h * aspect * 1.02, h * 1.02)
	_over_mat.set_shader_parameter(&"style", int(ScopeLook.STYLES.get(String(def.get("reticle", "cross")), 3)))
	_over_mat.set_shader_parameter(&"radius", radius)
	_over_mat.set_shader_parameter(&"lit_color", def.get("tint", ScopeLook.RED))
	_over_mat.set_shader_parameter(&"aspect", aspect)
	_over_mat.set_shader_parameter(&"settle", clampf((t - SCOPE_FROM) / (1.0 - SCOPE_FROM), 0.0, 1.0))


## Everything this made, gone.
func clear() -> void:
	if _gun != null and is_instance_valid(_gun):
		for key: String in ["_template", "_ammo_template"]:
			if key in _gun:
				_gun.set(key, null)              # the real gun's: not ours to free
		var its_own: Variant = _gun.get(&"_overlay") if "_overlay" in _gun else null
		if is_instance_valid(its_own):
			(its_own as Node).queue_free()
		_gun.free()
	_gun = null
	for n: Variant in [view, _over, rifle_view, pistol_view, shotgun_view]:
		if is_instance_valid(n):
			(n as Node).queue_free()
	view = null
	queue_free()
