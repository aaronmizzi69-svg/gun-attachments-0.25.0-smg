extends RefCounted
## Gun Attachments 0.26.0: a gun's own first-person animations (was in mod_gun.gd for the SMG only).
## Used by mod_gun.gd, the AR-15, the DKS-501 and, for the game's own rifle, main.gd.
##
## THE FILE (json, made and checked by retarget/kit.gd in the workspace, which has the hand fixes):
##   {"clips": {"reload": {"length": seconds (0 = as long as the game's clip), "keys": how many, evenly
##    spaced, "bones": {"arms/<bone>" or "gun/<bone>": {"r": turns, x y z w per key, "p": places, x y z
##    per key}}}, "draw": ...},
##    "fit": where the model sat on the gun bone when they were made (logged if it is elsewhere),
##    "cover": {"part": how the part's name begins, "bone"}: a feed cover that opens (v0.26.1),
##    "bolt": the same for a bolt with its handle, in the reload and the draw (v0.27.0: the SMG's),
##    "layer": a bolt worked after each shot (v0.27.0: the DKS-501's, see bolt_layer below),
##    "bolt" with "always": a slide or bolt that follows the game's own slide bone in every clip, shots too, never
##     further than "most"; "hammer": a part turned down with it (v0.28.0: the pistols'),
##    "cover" with "riders": everything fitted on the part goes with it (v0.28.0: the Sawn-Off's barrels),
##    "shells": the cartridges the hand puts in (v0.28.0: the Sawn-Off's),
##    "spare": {"bone", "rest", "mark", "mark_rest", "mark_by"}: only when the hand brings a second magazine (see below)}
## MORE VERSIONS (v0.28.0): next to x_clips.json, x_clips_2.json, x_clips_3.json ... hold other reloads and draws for the
## same gun; a different one is played each time (clip_picker.gd). One that doesn't fit is left out (logged).
## FOR ONE ATTACHMENT (v0.30.0): x_clips_<attachment>.json (and ..._2.json): played instead while that one is fitted in the
## magazine slot, like the shell holder's, where the hand takes the shells off it. "card" in it: when they go from the
## holder: [0..1 of the reload, how many are left 0..1] pairs.
## Each clip takes the place of the base gun's clip of that name in ONE view's own animation player: the
## other guns keep theirs. One that doesn't fit the game's arms is left out (logged): the game's plays.

const GUN_BONE := "Main"
const OPTIC_META := &"ga_optic"          # main.gd: host -> {"model", "att"}
const OWN_MAG_META := &"ga_own_mag_clip"   # on a view whose own reload clip moves the magazine bone with the hand


## Puts the clips of the file in this view. log and err take one text. model: the gun on the gun bone, or
## null for the game's own gun. Returns the file's data, or {} if none of its clips is in use.
static func install(view: Node3D, path: String, gun_name: String, model: Node3D, note: Callable, err: Callable) -> Dictionary:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if not (data is Dictionary) or not ((data as Dictionary).get("clips") is Dictionary):
		err.call("first person: %s is missing or not readable - the %s uses the game's animations" % [path.get_file(), gun_name])
		return {}
	var anim := view.get(&"_anim") as AnimationPlayer
	var names: Variant = view.get(&"_clips")
	if anim == null or not (names is Dictionary):
		err.call("first person: the game's view has no clip list - the %s uses the game's animations" % gun_name)
		return {}
	var roots := bone_roots(anim)
	var done: Array[String] = []
	var ours: Array[String] = []
	for clip: String in (data as Dictionary).clips:
		var why := install_clip(anim, names as Dictionary, StringName(clip), (data as Dictionary).clips[clip], roots)
		if why == "":
			done.append("%s %.2f s" % [clip, anim.get_animation(String((names as Dictionary)[StringName(clip)])).length])
			ours.append(clip)
			if clip == "reload":
				view.set_meta(OWN_MAG_META, true)
		else:
			err.call("first person: the %s's own %s animation is not used (%s) - the game's plays" % [gun_name, clip, why])
	if done.is_empty():
		return {}
	note.call("first person: the %s's own animations: %s" % [gun_name, ", ".join(done)])
	_more_versions(view, path, gun_name, anim, names as Dictionary, ours, roots, note, err)
	var fit: Variant = (data as Dictionary).get("fit")
	if fit is Array and (fit as Array).size() == 3 and model != null:
		var off := model.position.distance_to(Vector3(fit[0], fit[1], fit[2]))
		if off > 0.01:
			err.call("first person: the %s sits %.1f cm from where its animations were made for: the left hand will be that far off it" % [gun_name, off * 100.0])
	return data


# v0.28.0: the other versions of this gun's clips, if there are any next to the first file.
static func _more_versions(view: Node3D, path: String, gun_name: String, anim: AnimationPlayer, names: Dictionary, ours: Array[String], roots: Dictionary, note: Callable, err: Callable) -> void:
	var all := {}
	var first: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	var when: Array = [String((first as Dictionary).get("when", "")) if first is Dictionary else ""]      # v0.37.0: for an empty gun, or one with rounds left
	for n in range(2, 10):
		var more := path.get_basename() + "_%d.json" % n
		if not FileAccess.file_exists(more):
			break
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(more))
		if not (data is Dictionary) or not ((data as Dictionary).get("clips") is Dictionary):
			err.call("first person: %s is not readable - left out" % more.get_file())
			continue
		for clip: String in (data as Dictionary).clips:
			if not ours.has(clip):       # our first version isn't in: that animation is the game's, shared with its other guns
				continue
			var live := anim.get_animation(String(names[StringName(clip)]))
			var src: Dictionary = (data as Dictionary).clips[clip]
			# the same length as the first one, whatever the file says: the reload time never depends on luck
			var made: Variant = _make(src, live.length, roots)
			if not (made is Animation):
				err.call("first person: the %s's %s in %s is not used (%s)" % [gun_name, clip, more.get_file(), made])
				continue
			if not all.has(clip):
				all[clip] = [live.duplicate(true)]
			(all[clip] as Array).append(made)
			if clip == "reload":
				when.append(String((data as Dictionary).get("when", "")))
	var only := {}
	if ours.has("reload"):          # v0.30.0: and the ones for one attachment
		var live := anim.get_animation(String(names[&"reload"]))
		var rows: Array = all.get("reload", [live.duplicate(true)])
		only["reload"] = _add_by_mag(view, path, gun_name, anim, names, roots, live, rows, note, err)
		if rows.size() > 1:
			all["reload"] = rows
	if all.is_empty():
		return
	var script := load("res://mods/gun_attachments/guns/clip_picker.gd") as Script
	var picker: Node = script.new() as Node if script != null and script.can_instantiate() else null
	if picker == null:
		err.call("first person: clip_picker.gd did not load - the %s always uses the same animations" % gun_name)
		return
	picker.name = "ClipPicker"
	var said: Array[String] = []
	for clip: String in all:
		picker.call(&"add", StringName(clip), anim.get_animation(String(names[StringName(clip)])), all[clip], only.get(clip, []), when if clip == "reload" else [])
		said.append("%d %ss" % [(all[clip] as Array).size() - (only.get(clip, []) as Array).filter(func(a: String) -> bool: return a != "").size(), clip])
	view.add_child(picker)
	note.call("first person: the %s has %s to choose from" % [gun_name, " and ".join(said)])


# Where the game's clips find the arms' and the gun's skeleton: {"arms": path, "gun": path}.
static func bone_roots(anim: AnimationPlayer) -> Dictionary:
	var out := {}
	for name: StringName in anim.get_animation_list():
		var an := anim.get_animation(name)
		for i in an.get_track_count():
			var p := an.track_get_path(i)
			var bone := String(p.get_concatenated_subnames())
			if bone == "hand_L" and not out.has("arms"):
				out["arms"] = String(p.get_concatenated_names())
			elif bone == GUN_BONE and not out.has("gun"):
				out["gun"] = String(p.get_concatenated_names())
		if out.size() == 2:
			break
	return out


const BY_MAG := ["shell_holder", "drum_mag"]
const BY_MAG_META := &"ga_mag_clips"     # on a view that has reloads for one of those: attachment -> its shell marks
const SHELL_BONE := "BulletInChamber"    # the game's shotgun arms: the loose shell, or a drum in the hand


## The versions for one attachment: {attachment: [the files' data]}.
static func by_mag(path: String) -> Dictionary:
	var out := {}
	for att: String in BY_MAG:
		for n in range(1, 10):
			var file := "%s_%s%s.json" % [path.get_basename(), att, "" if n == 1 else "_%d" % n]
			var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(file)) if FileAccess.file_exists(file) else null
			if not (data is Dictionary) or not ((data as Dictionary).get("clips") is Dictionary) or not (data.clips as Dictionary).has("reload"):
				break
			(out.get_or_add(att, []) as Array).append(data)
	return out


## When the shells go from the holder in this gun's reload, as main.gd's animations have it, or [].
static func shell_marks(host: Node3D, att: String) -> Array:
	var all: Variant = host.get_meta(BY_MAG_META) if host.has_meta(BY_MAG_META) else null
	var out: Array = []
	for m: Variant in (all as Dictionary).get(att, []) if all is Dictionary else []:
		out.append(Vector2(float(m[0]), float(m[1])))
	return out


## The game's own gun, with reloads of ours only for some attachments: its own reload stays for the rest.
static func install_by_mag(view: Node3D, path: String, gun_name: String, note: Callable, err: Callable) -> void:
	var anim := view.get(&"_anim") as AnimationPlayer
	var names: Variant = view.get(&"_clips")
	if anim == null or not (names is Dictionary) or not (names as Dictionary).has(&"reload"):
		err.call("first person: the game's view has no clip list - the %s uses the game's animations" % gun_name)
		return
	_add_by_mag(view, path, gun_name, anim, names as Dictionary, bone_roots(anim), null, [], note, err)


# all: the versions there are already, live: the animation the picker changes (null: none yet, the game's is copied).
static func _add_by_mag(view: Node3D, path: String, gun_name: String, anim: AnimationPlayer, names: Dictionary, roots: Dictionary, live: Animation, all: Array, note: Callable, err: Callable) -> Array:
	var only: Array = []
	for i in all.size():
		only.append("")
	var found := by_mag(path)
	var full := String(names.get(&"reload", ""))
	if found.is_empty() or not anim.has_animation(full):
		return only
	var game := anim.get_animation(full)
	var made: Array = []
	var marks := {}
	for att: String in found:
		for data: Dictionary in found[att]:
			var got: Variant = _make(data.clips.reload, game.length, roots) if roots.size() == 2 else "the game's clips have no hand_L or %s bone" % GUN_BONE
			if not (got is Animation):
				err.call("first person: the %s's reload for the %s is not used (%s)" % [gun_name, att, got])
				continue
			made.append([att, got])
			marks[att] = data.get("card", [])
	if made.is_empty():
		return only
	if live == null:
		var lib_name := StringName(full.get_slice("/", 0) if full.contains("/") else "")
		var short := StringName(full.get_slice("/", 1) if full.contains("/") else full)
		all.append(game.duplicate(true))
		only.append("")
		_swap_in(anim, lib_name, short, game.duplicate(true))
	for row: Array in made:
		all.append(row[1])
		only.append(row[0])
	view.set_meta(BY_MAG_META, marks)
	note.call("first person: the %s has its own reload with: %s" % [gun_name, ", ".join(marks.keys())])
	if live == null:
		var script := load("res://mods/gun_attachments/guns/clip_picker.gd") as Script
		var picker := script.new() as Node
		picker.name = "ClipPicker"
		picker.call(&"add", &"reload", anim.get_animation(full), all, only)
		view.add_child(picker)
	return only


# Puts one clip in place of the game's. Returns why not, or "".
static func install_clip(anim: AnimationPlayer, names: Dictionary, clip: StringName, src: Dictionary, roots: Dictionary) -> String:
	if not names.has(clip):
		return "the game has no such clip"
	if roots.size() < 2:
		return "the game's clips have no hand_L or %s bone" % GUN_BONE
	var full := String(names[clip])
	for other: Variant in names:
		if StringName(other) != clip and String(names[other]) == full:
			return "the game uses that clip for %s too" % other
	if clip == &"draw" and not names.has(&"holster"):
		return "the game has no holster clip, so it may play this one backwards"
	var old := anim.get_animation(full) if anim.has_animation(full) else null
	var n := int(src.get("keys", 0))
	if old == null or n < 2:
		return "nothing to replace" if old == null else "no keys in it"
	var got: Variant = _make(src, float(src.get("length", 0.0)) if float(src.get("length", 0.0)) > 0.0 else old.length, roots)
	if not (got is Animation):
		return String(got)
	var made := got as Animation
	_swap_in(anim, StringName(full.get_slice("/", 0) if full.contains("/") else ""), StringName(full.get_slice("/", 1) if full.contains("/") else full), made)
	return ""


# The library is shared with the game's own gun: this view gets a copy of it with the one clip changed.
static func _swap_in(anim: AnimationPlayer, lib_name: StringName, short: StringName, made: Animation) -> void:
	var lib := anim.get_animation_library(lib_name)
	var copy := AnimationLibrary.new()
	for other: StringName in lib.get_animation_list():
		copy.add_animation(other, made if other == short else lib.get_animation(other))
	anim.remove_animation_library(lib_name)
	anim.add_animation_library(lib_name, copy)


# The animation for one clip of the file, or why it can't be made.
static func _make(src: Dictionary, length: float, roots: Dictionary) -> Variant:
	var n := int(src.get("keys", 0))
	if n < 2 or not (src.get("bones") is Dictionary):
		return "no keys in it"
	var made := Animation.new()
	made.length = length
	made.loop_mode = Animation.LOOP_NONE
	for key: String in src.bones:
		var at := key.split("/")
		if at.size() != 2 or not roots.has(at[0]):
			return "unknown bone " + key
		var row: Dictionary = src.bones[key]
		var bone := NodePath("%s:%s" % [roots[at[0]], at[1]])
		var r: Array = row.r
		var p: Array = row.p
		if (r.size() != 4 and r.size() != 4 * n) or (p.size() != 3 and p.size() != 3 * n):
			return "wrong number of keys for " + key
		var tr := made.add_track(Animation.TYPE_ROTATION_3D)
		made.track_set_path(tr, bone)
		for k in r.size() / 4:
			made.rotation_track_insert_key(tr, made.length * k / (n - 1),
				Quaternion(r[k * 4], r[k * 4 + 1], r[k * 4 + 2], r[k * 4 + 3]).normalized())
		var tp := made.add_track(Animation.TYPE_POSITION_3D)
		made.track_set_path(tp, bone)
		for k in p.size() / 3:
			made.position_track_insert_key(tp, made.length * k / (n - 1), Vector3(p[k * 3], p[k * 3 + 1], p[k * 3 + 2]))
	return made


# ---- THE GUN'S OWN MAGAZINE (for guns whose model has it as a still part: the AR-15, the DKS-501) ------
# The parts follow the game's magazine bone, which the reload moves with the hand. Nothing is moved to
# another parent, so everything that finds these parts by their place in the model still does.
# A second magazine ("spare"): while one is in the gun and the other in the hand, a copy of the parts
# rides on a gun bone this gun doesn't show. Another unused bone ("mark") is held off its place all
# through the clip: it is all the way there only while the reload is fully in charge, so the copy is
# never seen gliding along while the reload blends in or out.

## words: how the names of the magazine's parts begin. Returns {} if there is nothing to move.
static func follow(view: Node3D, model: Node3D, words: Array, data: Dictionary, bone: String = "Magazine") -> Dictionary:
	if data.is_empty() or not view.has_meta(OWN_MAG_META) or model == null:
		return {}
	var skel := view.call(&"gun_skeleton") as Skeleton3D
	if skel == null or skel.find_bone(GUN_BONE) < 0 or skel.find_bone(bone) < 0:
		return {}
	var mount := model.get_parent() as Node3D
	var parts: Array = []
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var n := String(node.name).to_lower()
		for word: String in words:
			if n.begins_with(word):
				parts.append(_part(node as MeshInstance3D, mount))
				break
	if parts.is_empty():
		return {}
	var out := {"skel": skel, "main": skel.find_bone(GUN_BONE), "mag": skel.find_bone(bone), "parts": parts, "on": false}
	var sp: Variant = data.get("spare") if bone == "Magazine" else null
	if sp is Dictionary and skel.find_bone(String(sp.bone)) >= 0 and skel.find_bone(String(sp.mark)) >= 0:
		var copies: Array = []
		for part: Dictionary in parts:
			var mi := part.node as MeshInstance3D
			var copy := MeshInstance3D.new()
			copy.name = "InHand"               # no "mag" in it: it isn't one of the gun's magazine parts
			copy.mesh = mi.mesh
			copy.visible = false
			mount.add_child(copy)
			copies.append(copy)
		out["copies"] = copies
		out["spare"] = skel.find_bone(String(sp.bone))
		out["spare_rest"] = _pose(sp.rest)
		out["mark"] = skel.find_bone(String(sp.mark))
		out["mark_rest"] = _pose(sp.mark_rest).origin
		out["mark_by"] = float(sp.mark_by)
	return out


## v0.26.1: a feed cover that opens in the reload (the LMG's). It turns with a gun bone this gun doesn't show,
## and an optic fitted on it goes along (its sight line is only ever measured with the cover shut).
static func follow_cover(view: Node3D, model: Node3D, data: Dictionary) -> Dictionary:
	var c: Variant = data.get("cover")
	if not (c is Dictionary):
		return {}
	var out := follow(view, model, [String(c.part)], data, String(c.bone))
	if not out.is_empty():
		out["optic" if not bool(c.get("riders", false)) else "all"] = true
	return out


## v0.28.0: the cartridges the hand puts in (the Sawn-Off's), on a gun bone this gun doesn't show.
static func follow_shells(view: Node3D, model: Node3D, data: Dictionary) -> Dictionary:
	var s: Variant = data.get("shells")
	var out := follow(view, model, [String(s.part)], data, String(s.bone)) if s is Dictionary else {}
	if out.is_empty() or not (s as Dictionary).has("spent"):
		return out
	# v0.30.1: the spent ones are a copy that falls out on a bone of its own, while the new ones are still out of sight
	var skel := out.skel as Skeleton3D
	var home := marks_home(data)
	if skel.find_bone(String(s.spent)) < 0 or skel.find_bone(String(s.mark)) < 0 or home == Vector3.INF:
		return out
	var first: Dictionary = out.parts[0]
	var copy := MeshInstance3D.new()
	copy.name = "SpentShells"
	copy.mesh = (first.node as MeshInstance3D).mesh
	copy.visible = false
	(model.get_parent() as Node3D).add_child(copy)
	out["old"] = copy
	out["old_bone"] = skel.find_bone(String(s.spent))
	out["old_mark"] = skel.find_bone(String(s.mark))
	out["old_home"] = home
	out["old_by"] = float(s.mark_by)
	return out


## Where the bone that says which shells show is when it says nothing: its place at the end of the reload.
static func marks_home(data: Dictionary) -> Vector3:
	var row: Variant = (data.clips.reload.bones as Dictionary).get("gun/" + String(data.shells.mark))
	var p: Array = (row as Dictionary).p if row is Dictionary else []
	return Vector3(p[-3], p[-2], p[-1]) if p.size() >= 3 else Vector3.INF


## [the new shells show, the spent ones show]: the mark is off to the side while the new ones don't, and up while the spent ones do.
static func shells_shown(mark: Vector3, home: Vector3, by: float) -> Array:
	return [mark.z - home.z < by * 0.5, mark.y - home.y > by * 0.5]


static func _tick_spent(fl: Dictionary) -> void:
	var copy := fl.old as MeshInstance3D
	var part: Dictionary = fl.parts[0]
	if not is_instance_valid(part.node):
		copy.visible = false
		return
	var mi := part.node as MeshInstance3D
	var shown := shells_shown((fl.skel as Skeleton3D).get_bone_pose_position(int(fl.old_mark)), fl.old_home, float(fl.old_by))
	mi.visible = shown[0]
	copy.visible = shown[1]
	copy.transform = _in_gun(fl, int(fl.old_bone)) * (fl.old_rest as Transform3D).affine_inverse() * (part.at as Transform3D)
	copy.layers = mi.layers
	copy.cast_shadow = mi.cast_shadow
	copy.material_override = mi.material_override
	for k in mini(copy.get_surface_override_material_count(), mi.get_surface_override_material_count()):
		copy.set_surface_override_material(k, mi.get_surface_override_material(k))


## v0.27.0: a bolt the hand pulls back in the reload and the draw (the SMG's), on a gun bone this gun doesn't show.
static func follow_bolt(view: Node3D, model: Node3D, data: Dictionary) -> Dictionary:
	var b: Variant = data.get("bolt")
	if not (b is Dictionary):
		return {}
	var out := follow(view, model, [String(b.part)], data, String(b.bone))
	if not out.is_empty():
		out["during"] = [&"reload", &"draw"] if (data.get("clips", {}) as Dictionary).has("draw") and not bool(b.get("not_draw", false)) else [&"reload"]   # 0.37.0: the game's own draw doesn't pull it
	if not out.is_empty() and bool(b.get("always", false)):
		out["most"] = float(b.most)
		out["bone_rest"] = (out.skel as Skeleton3D).get_bone_rest(int(out.mag))     # a child of the gun bone
		if bool(b.get("still", false)):        # v0.38.0: a revolver: only its hammer moves with that bone
			out["parts"] = []
		var h: Variant = b.get("hammer")
		if h is Dictionary:
			for node: Node in model.find_children("*", "MeshInstance3D", true, false):
				if String(node.name).to_lower().begins_with(String(h.part)):
					out["hammer"] = _part(node as MeshInstance3D, model.get_parent() as Node3D)
					out["hammer_by"] = [model.transform, Vector3(h.pivot[0], h.pivot[1], h.pivot[2]), deg_to_rad(float(h.turn)), float(h.by)]
	return out


# The slide goes where the game's slide goes, in whatever clip is playing, straight along the barrel.
static func _tick_slide(fl: Dictionary, view: Node3D) -> void:
	var off := (_in_gun(fl, int(fl.mag)).origin - (fl.bone_rest as Transform3D).origin).limit_length(float(fl.most)) if view.visible else Vector3.ZERO
	if off.length() < 0.0005:
		off = Vector3.ZERO
	if off == fl.get("off", Vector3.ZERO):
		return
	fl["off"] = off
	for part: Dictionary in fl.parts:
		if is_instance_valid(part.node):
			(part.node as Node3D).transform = (part.up as Transform3D).affine_inverse() * Transform3D(Basis.IDENTITY, off) * (part.at as Transform3D) if off != Vector3.ZERO else part.own
	if fl.has("hammer") and is_instance_valid(fl.hammer.node):
		var h: Dictionary = fl.hammer
		var by: Array = fl.hammer_by
		var place := by[0] as Transform3D
		var turn := Basis(Vector3.RIGHT, float(by[2]) * minf(1.0, off.length() / float(by[3])))
		var pivot := by[1] as Vector3
		(h.node as Node3D).transform = (h.up as Transform3D).affine_inverse() * place * Transform3D(turn, pivot - turn * pivot) * place.affine_inverse() * (h.at as Transform3D) if off != Vector3.ZERO else h.own


# v0.28.0: everything fitted on a part that moves (the Sawn-Off's barrels), but for what sits behind them.
const HOME_META := &"ga_home"            # where a part belongs, while inspect.gd moves it
const NODES_META := &"ga_nodes"          # main.gd: what it has fitted on this view

static func _riders(fl: Dictionary, view: Node3D) -> Array:
	var out: Array = []
	var part: Dictionary = fl.parts[0]
	var mesh := (part.node as MeshInstance3D).mesh
	var box := (part.at as Transform3D) * mesh.get_aabb()
	for n: Variant in view.get_meta(NODES_META, []) if view.has_meta(NODES_META) else []:
		if not is_instance_valid(n) or not (n is Node3D):
			continue
		var mount: Node = (n as Node).get_parent()
		var inside := false
		while mount != null and not (mount is BoneAttachment3D):
			inside = inside or mount.has_meta(&"ga_part")      # in something that goes along already
			mount = mount.get_parent()
		if inside or mount == null or String((mount as BoneAttachment3D).bone_name) != GUN_BONE:
			continue
		var row := _part(n as Node3D, mount as Node3D)
		if (row.at as Transform3D).origin.x > box.position.x + 0.01:      # the gun bone's x runs to the muzzle
			out.append(row)
	return out


# ---- A BOLT WORKED AFTER THE SHOT (the DKS-501) ----------------------------------------------------------
# Two pose layers (pose_layer.gd), on the arms and on the gun, and the bolt's own part moved with them.

## Returns {} if anything it needs isn't there (then the caller keeps what it did before).
static func bolt_layer(view: Node3D, model: Node3D, data: Dictionary) -> Dictionary:
	var layer: Variant = data.get("layer")
	var anim := view.get(&"_anim") as AnimationPlayer
	if not (layer is Dictionary) or anim == null or model == null:
		return {}
	var moves: Array = layer.get("moves", [])
	if moves.size() != 3 * int(layer.get("keys", 0)):
		return {}
	var roots := bone_roots(anim)
	var base := anim.get_node_or_null(anim.root_node)
	var part: MeshInstance3D = null
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		if String(node.name).to_lower().begins_with(String(layer.part)):
			part = node as MeshInstance3D
	if roots.size() < 2 or base == null or part == null:
		return {}
	var mods: Array = []
	var script := load("res://mods/gun_attachments/guns/pose_layer.gd") as Script
	for which: String in ["arms", "gun"]:
		var skel := base.get_node_or_null(NodePath(roots[which])) as Skeleton3D
		var mod: Variant = script.new() if script != null and skel != null else null
		if mod == null or not bool(mod.call(&"setup", layer, which, skel)):
			for m: Node in mods:
				m.queue_free()
			if mod is Node:
				(mod as Node).free()
			return {}
		(mod as Node).name = "BoltPose"
		skel.add_child(mod)
		mods.append(mod)
	return {"mods": mods, "part": _part(part, model.get_parent() as Node3D), "moves": moves, "keys": int(layer.keys),
		"length": float(layer.length)}


## at: 0..1 through the pull; amount: how much of it shows.
static func pose_bolt(bl: Dictionary, at: float, amount: float) -> void:
	if bl.is_empty():
		return
	for m: Variant in bl.mods:
		if is_instance_valid(m):
			m.set(&"at", at)
			m.set(&"amount", amount)
	var part: Dictionary = bl.part
	if not is_instance_valid(part.node):
		return
	if amount <= 0.0:
		(part.node as Node3D).transform = part.own
		return
	var x := clampf(at, 0.0, 1.0) * (int(bl.keys) - 1)
	var k := mini(int(x), int(bl.keys) - 2)
	var v: Array = bl.moves
	var by := Vector3(v[k * 3], v[k * 3 + 1], v[k * 3 + 2]).lerp(Vector3(v[k * 3 + 3], v[k * 3 + 4], v[k * 3 + 5]), x - k) * amount
	(part.node as Node3D).transform = (part.up as Transform3D).affine_inverse() * Transform3D(Basis.IDENTITY, by) * (part.at as Transform3D)


# The optic on the cover: {"node", "own", "up", "at"} as _part gives, on the gun bone; {} if there is none.
static func _optic(view: Node3D, main_name: String) -> Dictionary:
	var info: Variant = view.get_meta(OPTIC_META) if view.has_meta(OPTIC_META) else null
	if not (info is Dictionary) or not is_instance_valid((info as Dictionary).get("model")):
		return {}
	var holder := ((info as Dictionary).model as Node).get_parent() as Node3D
	var mount: Node = holder.get_parent() if holder != null else null
	while mount != null and not (mount is BoneAttachment3D):
		mount = mount.get_parent()
	if mount == null or String((mount as BoneAttachment3D).bone_name) != main_name:
		return {}
	return _part(holder, mount as Node3D)


# A copy of the magazine main.gd has fitted on this view, on the gun bone, or null.
static func _fitted_copy(fl: Dictionary, view: Node3D) -> Variant:
	var info: Variant = view.get_meta(&"ga_mag") if view.has_meta(&"ga_mag") else null
	if not (info is Dictionary) or not is_instance_valid((info as Dictionary).get("model")):
		return null
	var model := (info as Dictionary).model as Node3D
	var mount: Node = model.get_parent()
	while mount != null and not (mount is BoneAttachment3D):
		mount = mount.get_parent()
	if mount == null:
		return null
	var at := (info as Dictionary).base as Transform3D       # where it is while it is in the gun
	var up := model.get_parent()
	while up != mount:
		at = (up as Node3D).transform * at
		up = up.get_parent()
	fl["fitted_at"] = at
	var copy := model.duplicate() as Node3D
	copy.name = "InHand"
	mount.add_child(copy)
	return copy


## Every frame.
static func tick(fl: Dictionary, view: Node3D) -> void:
	if fl.is_empty() or not is_instance_valid(fl.skel):
		return
	if fl.has("bone_rest"):
		_tick_slide(fl, view)
		return
	var playing := (view as Node3D).visible and bool(view.get(&"_busy")) and StringName(view.get(&"_oneshot")) in (fl.get("during", [&"reload"]) as Array)
	if not playing:
		if bool(fl.on):
			fl.on = false
			for part: Dictionary in fl.parts:
				if is_instance_valid(part.node):
					(part.node as Node3D).transform = part.own
			for copy: Variant in fl.get("copies", []):
				if is_instance_valid(copy):
					(copy as Node3D).visible = false
			if is_instance_valid(fl.get("old")):
				(fl.old as Node3D).visible = false
				if is_instance_valid(fl.parts[0].node):
					(fl.parts[0].node as Node3D).visible = true
			if is_instance_valid(fl.get("fitted")):
				(fl.fitted as Node).queue_free()
			fl.erase("fitted")
			if fl.has("rider") and is_instance_valid(fl.rider.node):
				(fl.rider.node as Node3D).transform = fl.rider.own
			fl.erase("rider")
			for ride: Dictionary in fl.get("riders", []):
				if is_instance_valid(ride.node):
					(ride.node as Node3D).transform = ride.own
			fl.erase("riders")
		return
	if not bool(fl.on):
		fl.on = true
		fl["rest"] = _in_gun(fl, int(fl.mag))
		if fl.has("old"):
			fl["old_rest"] = _in_gun(fl, int(fl.old_bone))
	var move := _in_gun(fl, int(fl.mag)) * (fl.rest as Transform3D).affine_inverse()
	for part: Dictionary in fl.parts:
		if is_instance_valid(part.node):
			(part.node as Node3D).transform = (part.up as Transform3D).affine_inverse() * move * (part.at as Transform3D)
	if is_instance_valid(fl.get("old")):
		_tick_spent(fl)
	if bool(fl.get("all", false)):
		if not fl.has("riders"):
			fl["riders"] = _riders(fl, view)
		for ride: Dictionary in fl.riders:
			if is_instance_valid(ride.node):
				(ride.node as Node3D).transform = (ride.up as Transform3D).affine_inverse() * move * (ride.at as Transform3D)
	if bool(fl.get("optic", false)):
		if fl.has("rider") and not is_instance_valid(fl.rider.node):
			fl.erase("rider")              # taken off, or changed for another one
		if not fl.has("rider"):
			var found := _optic(view, GUN_BONE)
			if not found.is_empty():
				fl["rider"] = found
		if fl.has("rider"):
			var ride: Dictionary = fl.rider
			(ride.node as Node3D).transform = (ride.up as Transform3D).affine_inverse() * move * (ride.at as Transform3D)
	if not fl.has("copies"):
		return
	var skel := fl.skel as Skeleton3D
	var full := skel.get_bone_pose_position(int(fl.mark)).distance_to(fl.mark_rest) >= float(fl.mark_by) * 0.98
	var by := _in_gun(fl, int(fl.spare)) * (fl.spare_rest as Transform3D).affine_inverse()
	# v0.29.0: with another magazine fitted, the one in the hand is that kind too
	if not fl.has("fitted"):
		fl["fitted"] = _fitted_copy(fl, view)
	if is_instance_valid(fl.fitted):
		(fl.fitted as Node3D).visible = full
		(fl.fitted as Node3D).transform = by * (fl.fitted_at as Transform3D)
	for i in (fl.parts as Array).size():
		var part: Dictionary = fl.parts[i]
		var copy: Variant = fl.copies[i]
		if not is_instance_valid(copy) or not is_instance_valid(part.node):
			continue
		var mi := part.node as MeshInstance3D
		var c := copy as MeshInstance3D
		c.visible = full and mi.visible        # hidden with the gun's own magazine (another one fitted)
		c.transform = by * (part.at as Transform3D)
		if c.visible:
			c.layers = mi.layers
			c.cast_shadow = mi.cast_shadow
			c.material_override = mi.material_override
			for k in mini(c.get_surface_override_material_count(), mi.get_surface_override_material_count()):
				c.set_surface_override_material(k, mi.get_surface_override_material(k))


# "at": the part's place on the gun bone; "up": its parent's; "own": its place in its parent.
static func _part(mi: Node3D, mount: Node3D) -> Dictionary:
	var up := Transform3D.IDENTITY
	var node: Node = mi.get_parent()
	while node != null and node != mount:
		if node is Node3D:
			up = (node as Node3D).transform * up
		node = node.get_parent()
	var own: Transform3D = mi.get_meta(HOME_META, mi.transform)      # v0.37.0: inspect.gd may be moving it just now
	return {"node": mi, "own": own, "up": up, "at": up * own}


static func _in_gun(fl: Dictionary, bone: int) -> Transform3D:
	var skel := fl.skel as Skeleton3D
	return skel.get_bone_global_pose(int(fl.main)).affine_inverse() * skel.get_bone_global_pose(bone)


static func _pose(v: Array) -> Transform3D:
	return Transform3D(Basis(Quaternion(v[0], v[1], v[2], v[3]).normalized()), Vector3(v[4], v[5], v[6]))
