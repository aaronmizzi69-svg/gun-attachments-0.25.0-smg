extends "res://scripts/gameplay/combat_controller.gd"
## Gun Attachments: each player's combat (the "Combat" node), with the attachments' stats.
## Installed by main.gd on every player's Combat node, keeping all its values. Everything that has no
## attachment on it goes through the game's own code unchanged.
##
## - Shots: the gun item is swapped for a copy with the attachment's damage, range and spread
##   (main.gd shot_item), on the host (real rounds) and on the shooter's screen (tracers). A laser
##   that is on changes the spread from the hip or aiming (the shooter's machine tells the host).
## - Recoil: the camera kick the game just gave the shooter is scaled (recoil_mult), and from v0.18
##   the aim really climbs and settles back (main.gd recoil_shot, guns/recoil.gd).
## - Fire rate and fire delay: the time before the next shot is divided by fire_rate_mult and
##   fire_delay_add is added.
## - Reload: the reload takes reload_mult x as long (main.gd begin_reload; main.gd plays the arms'
##   animation that much faster, for the game's guns and mod guns alike).
## - Sound and flash: the shot is played quieter or louder, with less or no light (shot_sound).
## - Hearing: NPCs and police hear the shot less or further (main.gd mute_begin / mute_end).
## - Wear: every shot that really went off is counted on the host (main.gd note_shot).
## - Magazines: the gun item's magazine_size is this player's (main.gd mag_capacity) while the game
##   reloads, tops up or takes rounds for this player (_ga_size_push / _ga_size_pop). A reload also
##   plays the magazine's animation (main.gd begin_reload / remote_reload). A home-made magazine can
##   jam a shot (main.gd jam_chance): the gun stops for JAM_TIME and nothing is fired.
## - Spread (v0.21): every gun but shotguns keeps half its spread, much less aimed in with an optic
##   (_round_velocities, main.gd spread_scale).
## - Muzzle (v0.21): aimed in, shots leave the first-person barrel (_muzzle_point, main.gd ads_muzzle).

const GA_META := &"gun_attachments_mod"

var _ga_shots := 0                      # gun shots shown so far (tells the host a shot really went off)


## v0.17.4: marks this Combat node as extended (main.gd _check_combat), whatever it is built on.
func gun_attachments_combat() -> bool:
	return true


func _ga() -> Object:
	if not Engine.has_meta(GA_META):
		return null
	var mod: Variant = Engine.get_meta(GA_META)
	if mod == null or not is_instance_valid(mod):
		return null
	return mod as Object


func handle_use() -> bool:
	if _ga_jammed():
		return true
	var head: Node = null
	if _player != null and _player.is_local and is_instance_valid(_player.head):
		head = _player.head
	var before := _ga_kick(head)
	var used := super.handle_use()
	if used and head != null and not before.is_empty():
		var after := _ga_kick(head)
		if after != before:
			_ga_scale_kick(head, after)
			var ga := _ga()
			if ga != null:
				ga.call(&"recoil_shot", _player)        # v0.18: the aim climbs (guns/recoil.gd)
	return used


# The local player's shot jams (home-made magazine): it only rolls when the game would fire now.
func _ga_jammed() -> bool:
	var ga := _ga()
	if ga == null or _player == null or not _player.is_local or not UIManager.gameplay_has_focus():
		return false
	if _player.is_weapon_holstered():
		return false
	var item := _player.inventory.selected_item()
	if item == null or not item.is_gun() or not item.uses_magazine():
		return false
	if _now() < _ready_at or _player.is_reloading() or _gun_view_drawing() or not _has_shot_ammo(item):
		return false
	var chance := float(ga.call(&"jam_chance", _player, item.id))
	if chance <= 0.0 or randf() >= chance:
		return false
	_ready_at = _now() + float(ga.call(&"on_jam", _player, item))   # the gun stops while it is cleared
	return true


# The game's gun item gets this player's magazine size for a moment. Returns the size it had.
func _ga_size_push(item: ItemData) -> int:
	var ga := _ga()
	if ga == null or item == null or _player == null:
		return -1
	var real := ItemDB.get_item(item.id)
	if real == null or real.magazine_size <= 0:
		return -1
	var prev := real.magazine_size
	var cap := int(ga.call(&"mag_capacity", _player, real.id))
	if cap > 0:
		real.magazine_size = cap
	return prev


func _ga_size_pop(item: ItemData, prev: int) -> void:
	if prev < 0 or item == null:
		return
	var real := ItemDB.get_item(item.id)
	if real != null:
		real.magazine_size = prev


func _can_reload(item: ItemData) -> bool:
	var prev := _ga_size_push(item)
	var ok := super._can_reload(item)
	_ga_size_pop(item, prev)
	return ok


func _apply_reload(item: ItemData) -> bool:
	var prev := _ga_size_push(item)
	var ok := super._apply_reload(item)
	_ga_size_pop(item, prev)
	return ok


func _predict_reload(item: ItemData) -> void:
	var prev := _ga_size_push(item)
	super._predict_reload(item)
	_ga_size_pop(item, prev)


# The camera kick the game set: [_kick, _kick_rot, _trauma], or [] if there is no head.
func _ga_kick(head: Node) -> Array:
	if head == null or not is_instance_valid(head):
		return []
	return [head.get(&"_kick"), head.get(&"_kick_rot"), head.get(&"_trauma")]


func _ga_scale_kick(head: Node, kick: Array) -> void:
	var ga := _ga()
	if ga == null:
		return
	var f := float(ga.call(&"recoil_mult", _player))
	if is_equal_approx(f, 1.0) or f < 0.0:
		return
	if kick[0] is Vector3:
		head.set(&"_kick", (kick[0] as Vector3) * f)
	if kick[1] is Vector3:
		head.set(&"_kick_rot", (kick[1] as Vector3) * f)
	if kick[2] is float:
		head.set(&"_trauma", clampf(float(kick[2]) * f, 0.0, 1.0))


func _next_ready(now: float, cooldown: float) -> float:
	var ga := _ga()
	if ga != null and _player != null:
		cooldown = cooldown / maxf(float(ga.call(&"fire_rate_mult", _player)), 0.25)
		cooldown += float(ga.call(&"fire_delay_add", _player))
	return super._next_ready(now, cooldown)


# The game's reload (local player only), then a shorter or longer wait and a faster or slower
# animation if the attachments say so, and the magazine's own animation.
func _play_reload(item: ItemData) -> void:
	super._play_reload(item)
	var ga := _ga()
	if ga == null or _player == null or not _player.is_local or item == null:
		return
	var now := _now()
	var f := float(ga.call(&"begin_reload", _player, item, maxf(0.08, _ready_at - now)))
	if is_equal_approx(f, 1.0) or f <= 0.0:
		return
	var wait := maxf(0.08, (_ready_at - now) * f)
	_player.begin_reload(wait)
	_ready_at = now + wait


# Other players' reloads (on the host, and on every other player's screen): the magazine animation.
func _play_reload_sound(item: ItemData) -> void:
	super._play_reload_sound(item)
	var ga := _ga()
	if ga != null and _player != null and not _player.is_local and item != null:
		ga.call(&"remote_reload", _player, item)


func _server_gun(item: ItemData, muzzle: Vector3 = Vector3.INF) -> void:
	var prev := _ga_size_push(item)
	_ga_server_gun(item, muzzle)
	_ga_size_pop(item, prev)


func _ga_server_gun(item: ItemData, muzzle: Vector3) -> void:
	var ga := _ga()
	if ga == null or item == null or _player == null:
		super._server_gun(item, muzzle)
		return
	var shot := ga.call(&"shot_item", _player, item) as ItemData
	if shot == null:
		shot = item
	var hearing: Dictionary = ga.call(&"shot_hearing", _player, item)
	var shots_before := _ga_shots
	if hearing.is_empty():
		super._server_gun(shot, muzzle)
	else:
		# the same spot the game reports the shot from
		var origin := _muzzle_point(_player.aim_direction())
		if muzzle.is_finite() and muzzle.distance_to(_player.aim_origin()) <= MUZZLE_HINT_RANGE:
			origin = muzzle
		var kind := &"shotgun" if item.pellet_count > 1 else &"gun"
		var muted: Array = ga.call(&"mute_begin", origin, kind, hearing)
		super._server_gun(shot, muzzle)
		ga.call(&"mute_end", muted, origin, kind, hearing, _ga_shots != shots_before)
	if _ga_shots != shots_before:
		ga.call(&"note_shot", _player, item)   # wears down a bottle suppressor


func _predict_gun(item: ItemData, origin: Vector3) -> void:
	var shot := item
	var ga := _ga()
	if ga != null and _player != null and item != null:
		var copy := ga.call(&"shot_item", _player, item) as ItemData
		if copy != null:
			shot = copy
	super._predict_gun(shot, origin)


## v0.21 (jo): the rounds' spread, scaled round the shot's axis after every other rule (main.gd
## spread_scale: half for every gun but shotguns, much less aimed in with an optic). Reshape Arms' guns
## too: their own spread is worked out in the script under this one.
func _round_velocities(item: ItemData, origin: Vector3, forward: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = super._round_velocities(item, origin, forward)
	var ga := _ga()
	if ga == null or item == null or _player == null or item.pellet_count > 1 or out.is_empty():
		return out
	var k := float(ga.call(&"spread_scale", _player, item))
	if is_equal_approx(k, 1.0):
		return out
	var axis := _shot_axis(origin, forward, item.attack_range)
	for i in out.size():
		var v := out[i]
		var speed := v.length()
		if speed <= 0.0:
			continue
		var dir := v / speed
		var along := dir.dot(axis)
		if along <= 0.1:
			continue
		var side := dir / along - axis          # the round's offset from the axis, one metre out
		out[i] = (axis + side * k).normalized() * speed
	return out


## v0.21 (jo): aimed in, shots leave the barrel the shooter sees (main.gd ads_muzzle); otherwise the
## game's own point. The point is also what the shooter's machine sends the host for its shot.
func _muzzle_point(forward: Vector3) -> Vector3:
	var ga := _ga()
	if ga != null and _player != null and _player.is_local:
		var p: Variant = ga.call(&"ads_muzzle", _player, forward)
		if p is Vector3 and (p as Vector3).is_finite():
			return p
	return super._muzzle_point(forward)


# Same annotation as the game's, so every player's game agrees on it.
@rpc("any_peer", "call_local", "reliable")
func _fx(kind: StringName, hit: bool, item_id: String) -> void:
	if not NetUtil.from_server(self) or _player == null:
		return
	var gun_shot := kind == &"pistol" or kind == &"rifle" or kind == &"shotgun"
	if gun_shot:
		_ga_shots += 1
	var sound: Dictionary = {}
	var ga: Object = _ga() if gun_shot else null
	if ga != null:
		sound = ga.call(&"shot_sound", _player, StringName(item_id))
	if sound.is_empty():
		super._fx(kind, hit, item_id)
		return
	var loud := clampf(float(sound.get("loudness", 1.0)), 0.01, 4.0)
	var flash := maxf(0.0, float(sound.get("flash", 1.0)))
	var db := linear_to_db(loud)                    # 25% volume = -12 dB, 125% = +1.9 dB
	var reach := 25.0 * clampf(loud, 0.25, 2.0)     # how far away it can be heard at all
	match kind:
		&"rifle":
			Sfx.play_at(&"rifle", _player, RIFLE_DB + db, randf_range(RIFLE_PITCH.x, RIFLE_PITCH.y), reach, 4.0,
				RIFLE_MAX_DB + db)
		&"pistol":
			Sfx.play_at(&"gunshot", _player, -12.0 + db, randf_range(0.9, 1.1), reach, 4.0, 3.0 + db)
		_:
			Sfx.play_at(&"shotgun", _player, -8.0 + db, randf_range(0.9, 1.02), reach, 4.0, 3.0 + db)
	if flash > 0.01:
		_flash((1.6 if kind == &"shotgun" else 0.9) * flash)
	if _player.character != null:
		_player.character.play_weapon_fire()
		_player.character.puff_held_muzzle()
