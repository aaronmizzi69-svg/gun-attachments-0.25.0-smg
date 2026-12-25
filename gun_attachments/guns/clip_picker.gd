extends Node
## Gun Attachments 0.28.0: more than one reload (and draw) for a gun, a different one each time. own_clips.gd puts this
## on a view that has several versions. A version is swapped in only once the last one has played and faded out, so
## nothing changes in the middle of an animation. Every version is as long as the first: reload times stay the same.

const WAIT := 0.35                       # seconds after a clip before the next one goes in (the game fades it out)

var sets := {}                           # clip -> {"live": the animation the view plays, "all": versions, "now", "used", "since"}


## only (v0.30.0): for each version the attachment it is for, or "": played only, and always, while that one is fitted.
## when (v0.37.0): "empty": for a gun shot empty (the bolt is worked), "partly": with rounds left, "": either.
func add(clip: StringName, live: Animation, all: Array, only: Array = [], when: Array = []) -> void:
	sets[clip] = {"live": live, "all": all, "now": 0, "used": false, "since": 0.0, "pairs": range(all.size()).filter(func(i: int) -> bool: return _pair(all[i])),
		"only": only if only.size() == all.size() else all.map(func(_a: Animation) -> String: return ""),
		"when": range(all.size()).map(func(i: int) -> String: return String(when[i]) if i < when.size() else "")}
	_put(sets[clip], _free(sets[clip]).pick_random())


func _process(delta: float) -> void:
	var view := get_parent()
	if view == null:
		return
	var playing := StringName(view.get(&"_oneshot")) if bool(view.get(&"_busy")) else &""
	# a slowed-down reload can still be moving the arms after the view says it is done
	var tree := view.get(&"_tree") as AnimationTree
	var moving := tree != null and bool(tree.get(&"parameters/shot/active"))
	for clip: StringName in sets:
		var s: Dictionary = sets[clip]
		if clip == playing:
			# shot empty and reloaded in the same moment: the right one still goes in, before the arms have moved
			if not bool(s.used) and not _free(s).has(int(s.now)):
				_next(s)
			s.used = true
			s.since = 0.0
		elif moving:
			s.since = 0.0
		elif bool(s.used):
			s.since = float(s.since) + delta
			if float(s.since) >= WAIT and playing == &"":
				s.used = false
				_next(s)
		elif not _free(s).has(int(s.now)):
			_next(s)                    # something was fitted or taken off since this one was chosen


# Never the same twice running, and not two magazines in one hand when they are drums (v0.29.0).
func _next(s: Dictionary) -> void:
	var from := _free(s).filter(func(i: int) -> bool: return i != int(s.now))
	if not from.is_empty():
		_put(s, from.pick_random())


# The versions that go with what is fitted: the ones made for it, or else the ones for no attachment in particular.
func _free(s: Dictionary) -> Array:
	var on := _fitted()
	var every: Array = range((s.all as Array).size())
	var made: Array = every.filter(func(i: int) -> bool: return on != "" and String(s.only[i]) == on)
	if not made.is_empty():
		return made
	var rest: Array = every.filter(func(i: int) -> bool: return String(s.only[i]) == "" and not ((s.pairs as Array).has(i) and on in ["drum_mag", "twin_drum"]))
	var state := _state()
	var fits: Array = rest.filter(func(i: int) -> bool: return state == "" or String(s.when[i]) in ["", state])
	if not fits.is_empty():
		return fits
	return rest if not rest.is_empty() else every.slice(0, 1)


# "empty" or "partly", or "" if it can't be told.
func _state() -> String:
	var mod: Variant = Engine.get_meta(&"gun_attachments_mod") if Engine.has_meta(&"gun_attachments_mod") else null
	var view := get_parent()
	if not is_instance_valid(mod) or view == null or not view.has_method(&"_weapon_id") or not (mod as Object).has_method(&"local_player"):
		return ""
	var me: Variant = view.get_meta(&"ga_range_player") if view.has_meta(&"ga_range_player") else (mod as Object).call(&"local_player")
	if not is_instance_valid(me) or not (me as Object).has_method(&"magazine_rounds"):
		return ""
	return "partly" if int((me as Object).call(&"magazine_rounds", view.call(&"_weapon_id"))) > 0 else "empty"


func _fitted() -> String:
	var view := get_parent()
	var info: Variant = view.get_meta(&"ga_mag") if view != null and view.has_meta(&"ga_mag") else null
	return String((info as Dictionary).get("att", "")) if info is Dictionary else ""


# Does this version have a second magazine in the hand? It rides on the dust cover's bone, which is still otherwise.
static func _pair(an: Animation) -> bool:
	for i in an.get_track_count():
		if an.track_get_type(i) == Animation.TYPE_POSITION_3D and String(an.track_get_path(i)).ends_with(":DustCover"):
			return an.track_get_key_count(i) > 1
	return false


# The view's animation keeps its place in the player: only what is in it changes.
func _put(s: Dictionary, which: int) -> void:
	if which == int(s.now) and (s.live as Animation).get_track_count() > 0 and not bool(s.get("fresh", true)):
		return
	var from := s.all[which] as Animation
	var live := s.live as Animation
	live.clear()
	live.length = from.length
	live.loop_mode = from.loop_mode
	for i in from.get_track_count():
		from.copy_track(i, live)
	s.now = which
	s["fresh"] = false
