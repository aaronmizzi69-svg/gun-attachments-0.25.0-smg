extends Node
## Gun Attachments 0.29.0: the moving parts of a gun in another player's hands (third person). When they reload, the
## magazine, feed cover, barrels, shells and bolt of the gun you see move the way they do in the first-person reload
## (the same x_clips.json files, a random version each time); when they shoot, the slide, bolt or striker goes back.
## Only parts of the gun move: the arms are the game's own. Each player's game does this by itself from what the game
## already tells it (that player reloaded, or shot): nothing extra is sent.
##
## The held scene says how, in its "ga_held" meta:
##   {"clips": the first clips file, "mag": how the names of its magazine's parts begin, "secs": the first-person
##    clip's length (the reload's without attachments), "cycle": seconds between shots}
## and the clips file where the model sits on the first-person gun bone ("place": size, x, y, z; barrel along the
## bone's x). A magazine further than HAND_AT from its place is out of sight: that is where the hand would have it.

const META := &"ga_held"
const OPTIC_META := &"ga_optic"          # main.gd's, on the held gun: what is fitted
const NODES_META := &"ga_nodes"
const MAG_META := &"ga_mag"
const HAND_AT := 0.24                    # metres
const SHOT := 0.13                       # seconds the slide takes, there and back (less on a gun that fires faster)

const OwnClips := preload("res://mods/gun_attachments/guns/own_clips.gd")

static var _mag_files := {}              # the same for the versions made for one attachment
static var _files := {}                  # path -> [versions]: read once, for every copy of the gun

var _info: Dictionary = {}
var _run: Dictionary = {}                # the reload that is playing
var _shot: Dictionary = {}


## The player holding this gun reloads, and it takes `secs`. False if this gun has nothing to move (the game's own guns).
static func move(vis: Node3D, secs: float) -> bool:
	var me := _on(vis)
	return me != null and bool(me.call(&"_start", secs))


## The player holding this gun fired it.
static func fired(vis: Node3D) -> void:
	var me := _on(vis)
	if me != null:
		me.call(&"_fire")


## How long this gun's reload is without attachments, or 0.
static func seconds(vis: Node3D) -> float:
	return float((vis.get_meta(META) as Dictionary).get("secs", 0.0)) if vis != null and vis.has_meta(META) else 0.0


## How long the reload that is playing on this gun takes, or 0.
static func running(vis: Node3D) -> float:
	var me := vis.get_node_or_null(^"GAHeldParts")
	return float((me.get(&"_run") as Dictionary).get("secs", 0.0)) if me != null else 0.0


static func _on(vis: Node3D) -> Node:
	if vis == null or not is_instance_valid(vis) or not vis.has_meta(META) or not vis.is_inside_tree():
		return null
	var old := vis.get_node_or_null(^"GAHeldParts")
	if old != null:
		return old
	var script := load("res://mods/gun_attachments/guns/held_parts.gd") as Script
	var me := script.new() as Node
	me.name = "GAHeldParts"
	me.set(&"_info", vis.get_meta(META))
	me.set_process(false)
	vis.add_child(me)
	return me


static func _versions(first: String) -> Array:
	if _files.has(first):
		return _files[first]
	var out: Array = []
	for n in range(1, 10):
		var path := first if n == 1 else first.get_basename() + "_%d.json" % n
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
		if not (data is Dictionary):
			break
		if (data as Dictionary).get("clips") is Dictionary and (data.clips as Dictionary).has("reload"):
			out.append(data)
	_files[first] = out
	return out


static func _by_mag(first: String) -> Dictionary:
	if not _mag_files.has(first):
		_mag_files[first] = OwnClips.by_mag(first)
	return _mag_files[first]


# The model's place on the gun bone, and from there to this gun as it is held.
func _space(data: Dictionary) -> Variant:
	var vis := get_parent() as Node3D
	var model := vis.get_node_or_null(^"Model") as Node3D
	var at: Variant = data.get("place")
	if model == null or not (at is Array) or (at as Array).size() != 4 or float(at[0]) <= 0.0:
		return null
	var place := Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT).scaled(Vector3.ONE * float(at[0])), Vector3(at[1], at[2], at[3]))
	return model.transform * place.affine_inverse()


# A part, and what is above it up to the held gun.
func _part(node: Node3D) -> Dictionary:
	var up := Transform3D.IDENTITY
	var n := node.get_parent()
	while n != null and n != get_parent():
		if n is Node3D:
			up = (n as Node3D).transform * up
		n = n.get_parent()
	return {"node": node, "own": node.transform, "up": up, "shown": node.visible}


func _parts(words: Array) -> Array:
	var out: Array = []
	var model := get_parent().get_node_or_null(^"Model")
	for node: Node in model.find_children("*", "MeshInstance3D", true, false) if model != null else []:
		for word: Variant in words:
			if String(node.name).to_lower().begins_with(String(word)):
				out.append(_part(node as Node3D))
				break
	return out


func _start(secs: float) -> bool:
	_stop()
	_shot_over()
	var all := _versions(String(_info.get("clips", "")))
	if all.is_empty():
		return false
	var first: Dictionary = all[0]
	var space: Variant = _space(first)
	if space == null:
		return false
	var pick: Array = all.filter(func(d: Dictionary) -> bool: return not d.has("spare"))    # one with two magazines at once looks wrong without the hand
	var vis := get_parent() as Node3D
	var on: Variant = vis.get_meta(MAG_META) if vis.has_meta(MAG_META) else null
	var att := String((on as Dictionary).get("att", "")) if on is Dictionary else ""
	var for_it: Array = _by_mag(String(_info.clips)).get(att, [])      # v0.30.0: made for what is fitted (the shell holder)
	if not for_it.is_empty():
		pick = for_it
	var data: Dictionary = (pick if not pick.is_empty() else all).pick_random()
	vis.set_meta(OwnClips.BY_MAG_META, {att: data.get("card", [])})
	var bones: Dictionary = (data.clips.reload as Dictionary).bones
	var moves: Array = []
	var mags := _parts(_info.get("mag", []))
	var fitted: Variant = vis.get_meta(MAG_META) if vis.has_meta(MAG_META) else null
	if fitted is Dictionary and is_instance_valid((fitted as Dictionary).get("model")) and String((fitted as Dictionary).get("kind", "")) != "shotgun":
		mags.append(_part((fitted as Dictionary).model as Node3D))
	_add(moves, "Magazine", mags, true)
	for key: String in ["bolt", "cover", "shells"]:
		var spec: Variant = first.get(key)
		if not (spec is Dictionary) or bool((spec as Dictionary).get("still", false)):
			continue
		var nodes := _parts([String(spec.part)])
		if key == "cover" and not nodes.is_empty():
			nodes.append_array(_riders(nodes[0], bool((spec as Dictionary).get("riders", false)), space as Transform3D))
		_add(moves, String(spec.bone), nodes, key == "shells")
		if key == "shells" and not nodes.is_empty() and (spec as Dictionary).has("spent") and OwnClips.marks_home(data) != Vector3.INF:
			# v0.30.1: the spent shells, a copy that falls out by itself
			var copy := (nodes[0].node as Node3D).duplicate() as MeshInstance3D
			copy.name = "SpentShells"
			(nodes[0].node as Node).get_parent().add_child(copy)
			_add(moves, String(spec.spent), [_part(copy)], false)
			moves[-1]["old"] = true
			moves[-2]["mark"] = [data.shells, OwnClips.marks_home(data), 0]
			moves[-1]["mark"] = [data.shells, OwnClips.marks_home(data), 1]
	moves = moves.filter(func(m: Dictionary) -> bool: return bones.has("gun/" + String(m.bone)))
	if moves.is_empty():
		return false
	_run = {"t": 0.0, "secs": maxf(secs, 0.1), "keys": int(data.clips.reload.keys), "bones": bones, "moves": moves, "space": space}
	set_process(true)
	return true


func _add(moves: Array, bone: String, nodes: Array, hand: bool) -> void:
	if not nodes.is_empty():
		moves.append({"bone": bone, "parts": nodes, "hand": hand})


# What is fitted on the part that opens: the optic on the feed cover, or everything ahead of the breech on the barrels.
func _riders(part: Dictionary, all: bool, space: Transform3D) -> Array:
	var vis := get_parent() as Node3D
	var out: Array = []
	if not all:
		var info: Variant = vis.get_meta(OPTIC_META) if vis.has_meta(OPTIC_META) else null
		if info is Dictionary and is_instance_valid((info as Dictionary).get("model")):
			var holder := ((info as Dictionary).model as Node).get_parent() as Node3D
			if holder != null and vis.is_ancestor_of(holder):
				out.append(_part(holder))
		return out
	var back := (space.affine_inverse() * (part.up as Transform3D) * (part.own as Transform3D) * (part.node as MeshInstance3D).mesh.get_aabb()).position.x
	for n: Variant in vis.get_meta(NODES_META, []) if vis.has_meta(NODES_META) else []:
		if not is_instance_valid(n) or not (n is Node3D) or not vis.is_ancestor_of(n):
			continue
		var row := _part(n as Node3D)
		var up := (n as Node).get_parent()
		while up != null and up != vis and not up.has_meta(&"ga_part"):
			up = up.get_parent()
		if up == vis and (space.affine_inverse() * (row.up as Transform3D) * (row.own as Transform3D)).origin.x > back + 0.01:
			out.append(row)
	return out


# v0.30.2: that player switched to another gun: everything home at once, so it is whole when they take this one again.
func _exit_tree() -> void:
	_stop()
	_shot_over()
	set_process(false)


func _process(delta: float) -> void:
	if not (get_parent() as Node3D).is_visible_in_tree():
		_stop()
		_shot_over()
	if not _run.is_empty():
		_run.t = float(_run.t) + delta / float(_run.secs)
		if float(_run.t) >= 1.0:
			_stop()
		else:
			_pose(float(_run.t))
	if not _shot.is_empty():
		_shot.t = float(_shot.t) + delta
		if float(_shot.t) >= float(_shot.secs):
			_shot_over()
		else:
			_shot_pose(float(_shot.t))
	if _run.is_empty() and _shot.is_empty():
		set_process(false)


func _pose(t: float) -> void:
	var space := _run.space as Transform3D
	for m: Dictionary in _run.moves:
		var row: Dictionary = _run.bones["gun/" + String(m.bone)]
		var move := _at(row, t) * _at(row, 0.0).affine_inverse()
		var here := space * move * space.affine_inverse()
		for part: Dictionary in m.parts:
			if not is_instance_valid(part.node):
				continue
			var node := part.node as Node3D
			var at := (part.up as Transform3D) * (part.own as Transform3D)
			node.transform = (part.up as Transform3D).affine_inverse() * here * at
			if m.has("mark"):
				var mark: Array = m.mark
				var at_mark := _at(_run.bones["gun/" + String(mark[0].mark)], t).origin
				node.visible = bool(part.shown) and bool(OwnClips.shells_shown(at_mark, mark[1], float(mark[0].mark_by))[int(mark[2])])
				if not node.visible or bool(m.get("old", false)):
					continue
			if bool(m.hand) and bool(part.shown):
				var mid := at.origin
				if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
					mid = at * (node as MeshInstance3D).mesh.get_aabb().get_center()
				node.visible = (here * mid).distance_to(mid) < HAND_AT


func _at(row: Dictionary, t: float) -> Transform3D:
	var r: Array = row.r
	var p: Array = row.p
	var x := clampf(t, 0.0, 1.0) * (int(_run.keys) - 1)
	var k := mini(int(x), int(_run.keys) - 2)
	var u := x - k
	var q := _quat(r, 0)
	if r.size() > 4:
		q = _quat(r, k).slerp(_quat(r, k + 1), u)
	var o := Vector3(p[0], p[1], p[2])
	if p.size() > 3:
		o = Vector3(p[k * 3], p[k * 3 + 1], p[k * 3 + 2]).lerp(Vector3(p[k * 3 + 3], p[k * 3 + 4], p[k * 3 + 5]), u)
	return Transform3D(Basis(q), o)


func _quat(r: Array, k: int) -> Quaternion:
	return Quaternion(r[k * 4], r[k * 4 + 1], r[k * 4 + 2], r[k * 4 + 3]).normalized()


func _stop() -> void:
	for m: Dictionary in _run.get("moves", []):
		if bool(m.get("old", false)):
			for part: Dictionary in m.parts:
				if is_instance_valid(part.node):
					(part.node as Node3D).visible = false
					(part.node as Node).queue_free()
			continue
		_home(m.parts)
	_run = {}


func _home(parts: Array) -> void:
	for part: Dictionary in parts:
		if is_instance_valid(part.node):
			(part.node as Node3D).transform = part.own
			if bool(part.shown) and not (part.node as Node3D).visible:
				(part.node as Node3D).visible = true


# ---- A SHOT -----------------------------------------------------------------------------------------
# The slide, bolt or striker straight back and home ("bolt" with "always"), its hammer down with it; or, on the DKS-501,
# the bolt worked as in first person ("layer").

func _fire() -> void:
	if not _run.is_empty():
		return
	var all := _versions(String(_info.get("clips", "")))
	if all.is_empty():
		return
	var data: Dictionary = all[0]
	var space: Variant = _space(data)
	if space == null:
		return
	_shot_over()
	var layer: Variant = data.get("layer")
	var bolt: Variant = data.get("bolt")
	if layer is Dictionary:
		_shot = {"t": 0.0, "wait": float(_info.get("bolt_at", 0.0)), "secs": float(_info.get("bolt_at", 0.0)) + float(layer.length),
			"moves": layer.moves, "keys": int(layer.keys), "parts": _parts([String(layer.part)]), "space": space}
	elif bolt is Dictionary and bool((bolt as Dictionary).get("always", false)):
		_shot = {"t": 0.0, "secs": minf(SHOT, float(_info.get("cycle", 1.0)) * 0.9), "most": float(bolt.most),
			"parts": _parts([String(bolt.part)]), "space": space}
		if bool((bolt as Dictionary).get("still", false)):
			_shot["parts"] = []
		if (bolt as Dictionary).get("hammer") is Dictionary:
			_shot["hammer"] = bolt.hammer
			_shot["hammers"] = _parts([String(bolt.hammer.part)])
	else:
		return
	_shot_pose(0.0)
	set_process(true)


func _shot_pose(t: float) -> void:
	var space := _shot.space as Transform3D
	var off := Vector3.ZERO
	if _shot.has("moves"):
		var x := clampf((t - float(_shot.wait)) / maxf(float(_shot.secs) - float(_shot.wait), 0.01), 0.0, 1.0) * (int(_shot.keys) - 1)
		var k := mini(int(x), int(_shot.keys) - 2)
		var v: Array = _shot.moves
		off = Vector3(v[k * 3], v[k * 3 + 1], v[k * 3 + 2]).lerp(Vector3(v[k * 3 + 3], v[k * 3 + 4], v[k * 3 + 5]), x - k)
	else:
		var u := t / float(_shot.secs)       # back by the first quarter, then home
		off = Vector3.LEFT * float(_shot.most) * (1.0 if u < 0.25 else 1.0 - (u - 0.25) / 0.75)
	var here := space * Transform3D(Basis.IDENTITY, off) * space.affine_inverse()
	for part: Dictionary in _shot.parts:
		if is_instance_valid(part.node):
			(part.node as Node3D).transform = (part.up as Transform3D).affine_inverse() * here * (part.up as Transform3D) * (part.own as Transform3D)
	if _shot.has("hammer"):
		var h: Dictionary = _shot.hammer
		var place := (get_parent().get_node(^"Model") as Node3D).transform
		var turn := Basis(Vector3.RIGHT, deg_to_rad(float(h.turn)) * minf(1.0, off.length() / float(h.by)))
		var pivot := Vector3(h.pivot[0], h.pivot[1], h.pivot[2])
		var by := place * Transform3D(turn, pivot - turn * pivot) * place.affine_inverse()
		for part: Dictionary in _shot.hammers:
			if is_instance_valid(part.node):
				(part.node as Node3D).transform = (part.up as Transform3D).affine_inverse() * by * (part.up as Transform3D) * (part.own as Transform3D)


func _shot_over() -> void:
	_home(_shot.get("parts", []))
	_home(_shot.get("hammers", []))
	_shot = {}
