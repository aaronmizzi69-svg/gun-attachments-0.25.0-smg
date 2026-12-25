extends Node
## Headshot Damage v1.1 (part of Gun Attachments from v0.16.0; Gun Attachments starts it)
## Bullets that go through a person's head do extra damage. Works for every gun that fires the
## game's bullets: the game's pistol, rifle and shotgun, and mod guns such as the AR-15 and the
## Colt M4 (they use the game's bullets too).
##
## How a headshot is found
##   A living NPC (or player) is hit on its body capsule, not on its bones: the game only makes
##   bone hitboxes when someone ragdolls. So when a bullet hits a person, this mod takes the
##   bullet's line through the body and checks whether it passes through the head, which is
##   placed on the person's real "head" bone (so it follows crouching, leaning and animations).
##   If the person is ragdolling (knocked over but alive), a hit on the head bone counts directly.
##
## Only the host / single-player needs this mod: the host decides all damage.
##
## Until v1.0 this was its own mod (HOOD\mods\headshots\). It now ships inside Gun Attachments
## (HOOD\mods\gun_attachments\headshots\) and is started by Gun Attachments' main.gd. If the old
## folder is still installed, that copy runs instead and Gun Attachments says so in the log.

# ---- SETTINGS ------------------------------------------------------------------------------------
# Change these, save, restart the game.

const ENABLED := true

# Multiplier used when nothing more specific is set below. 2.0 = double damage, 1.0 = no bonus.
const DEFAULT_MULT := 1.5

# By gun type. The game sorts every gun into one of these: shotgun (fires several pellets),
# rifle (automatic), pistol (everything else). Each shotgun pellet is checked on its own.
const TYPE_MULT := {
	"pistol": 1.5,
	"rifle": 1.5,
	"shotgun": 1.0,     # 1.0 = no headshot bonus
}

# By gun item id: wins over TYPE_MULT. Guns not listed follow their type. "Hits" below are at base
# damage on a 90 health cop, before attachments (body hits -> head hits).
const GUN_MULT := {
	# Gun Attachments' own guns (the AR-15 is a rifle, so it gets x1.5 from TYPE_MULT: 32 -> 48, 3 hits -> 2)
	"sniper_rifle": 1.5,     # DKS-501 130 -> 195: one head shot drops 180 health SWAT
	"machine_pistol": 1.5,   # 20 -> 30: 5 hits -> 3
	"ga_smg": 1.5,           # SMG 19 -> 28.5: 5 hits -> 4
	"lmg": 1.25,             # 36 -> 45: 3 hits -> 2 (smaller bonus: it already fires heavy rounds fast)
	"homemade_pistol": 1.5,  # 30 -> 45: 3 hits -> 2
	"battle_rifle": 1.65,    # 56 -> 92: one head shot drops a cop
	"duty_pistol": 1.5,      # 36 -> 54: 3 hits -> 2
	"pump_shotgun": 1.0,     # per pellet
	"navy_revolver": 1.9,    # 48 -> 91: one head shot drops a cop
	"crossbow": 1.5,         # 120 -> 180: drops SWAT
	"hunting_rifle": 1.9,    # 95 -> 180: drops SWAT
	"typewriter": 1.5,       # 23 -> 34: 4 hits -> 3
	"heavy_mg": 1.25,        # 47 -> 59
	"ak47": 1.5,             # 38 -> 57: 3 hits -> 2
	"magnum": 2.0,           # 92 -> 184: drops SWAT
	"sawn_off": 1.0,         # per pellet, like the game's shotgun: no bonus and no HEADSHOT text
	# Examples (remove the # to use them):
	#"pistol": 2.5,
	#"colt_m4": 2.0,
}

# Who it applies to
const PLAYER_SHOTS := true          # shots fired by players (you, and friends in co-op)
const HITS_ON_PLAYERS := true       # player shots on other players (only when friendly fire is on)
const NPC_SHOTS := false            # shots fired by police / NPCs (true makes cops headshot YOU too)
const NPC_SHOT_MULT := 1.5          # the multiplier for NPC shots, when NPC_SHOTS is true

# The game's body hitbox stops at 1.72 m, but heads go up to 1.86 m, so shots at the top of a
# head fly through it. true = the whole head can be hit (and counts as a headshot).
const HEAD_HITBOX := true

# Head size: 1.0 = the real head. 1.2 = 20% bigger, more forgiving.
const HEAD_SIZE := 1.0

# Feedback
const SHOW_TEXT := true             # "HEADSHOT" under the crosshair (every player's own shots)
const LOG_HEADSHOTS := false        # write every headshot to the log (for testing)

# ---- END OF SETTINGS -----------------------------------------------------------------------------

const VERSION := "1.1.0"
const HS_META := &"headshots_mod"
const PROJECTILE_SCRIPT := "res://scripts/gameplay/projectile.gd"
const SHOT_EXT := "headshot_shot.gd"
const GUN_META := &"hs_gun"

# The head, measured on the game's character rig (same numbers as the game's own Dismember.gd:
# head from 1.61 m to 1.86 m, the "head" bone sits at its bottom). In metres at scale 1.
const HEAD_BONE_Y := 1.61           # fallback height of the head bone when a person has no skeleton
const HEAD_CENTER := 0.13           # head centre, measured up the head bone from the bone
const HEAD_HALF := 0.04             # half the length of the head capsule's middle part
const HEAD_RADIUS := 0.11           # head capsule radius
const LOOK_BACK := 0.4              # the bullet's line is checked from this far before where it hit...
const LOOK_AHEAD := 0.5             # ...to this far past it (the body capsule is 0.64 m wide)
const LOWEST_ENTRY := 0.3           # a bullet entering the body more than this far below the head
                                    # (chest, belly) is never a headshot, whatever its angle

var hood
var _mod: Dictionary = {}
var _mod_id := "headshots"
var _base: Script
var _ext: Script
var _swap_failed := false
var _other_script_noted := false
var _count := 0
var _people_list: Array[Node] = []
var _people_top := PackedVector3Array()
var _people_frame := -1

var _layer: CanvasLayer
var _label: Label
var _tween: Tween


func _mod_init(h, mod: Dictionary) -> void:
	hood = h
	_mod = mod
	_mod_id = str(mod.get("id", _mod_id))
	if not ENABLED:
		_log("Headshot Damage %s is turned off (ENABLED = false in main.gd)" % VERSION)
		return
	_base = load(PROJECTILE_SCRIPT) as Script
	_ext = _load_own(SHOT_EXT)
	if _base == null or _ext == null:
		_err("Headshot Damage did not start: %s" % ("the game's bullet script was not found" if _base == null else SHOT_EXT + " did not load"))
		return
	Engine.set_meta(HS_META, self)
	hood.net.on(_mod_id, "hs_text", func(from_id: int, _data: Variant) -> void:
		if from_id == 1 and SHOW_TEXT:
			_show_text())
	var tree: SceneTree = hood.get_tree()
	if not tree.node_added.is_connected(_on_node_added):
		tree.node_added.connect(_on_node_added)
	_log("Headshot Damage %s ready | default x%s | pistol x%s, rifle x%s, shotgun x%s (per pellet) | NPC shots %s | head size %s" % [
		VERSION, _num(DEFAULT_MULT), _num(_type_mult(&"pistol")), _num(_type_mult(&"rifle")),
		_num(_type_mult(&"shotgun")), ("on x" + _num(NPC_SHOT_MULT)) if NPC_SHOTS else "off", _num(HEAD_SIZE)])
	tree.create_timer(6.0).timeout.connect(_log_guns)


# ---- BULLETS -------------------------------------------------------------------------------------

func _on_node_added(node: Node) -> void:
	if not (node is Projectile):
		return
	_speed_up(node)
	var s: Variant = node.get_script()
	if s != _base:
		if s != _ext and not _other_script_noted:
			_other_script_noted = true
			var what := (s as Script).resource_path if s is Script else "?"
			_err("another mod changed the game's bullets (%s) - headshots don't work on those bullets" % what)
		return
	if not NetUtil.is_server(node) or bool(node.get(&"predicted")):
		return                          # only the host's real bullets do damage
	var source := StringName(node.get(&"source"))
	if source == &"player" and not PLAYER_SHOTS:
		return
	if source != &"player" and not NPC_SHOTS:
		return
	var gun := _gun_of(node) if source == &"player" else &""
	if not _swap_script(node, _ext):
		if not _swap_failed:
			_swap_failed = true
			_err("could not extend the game's bullets - no headshot damage")
		return
	if gun != &"":
		node.set_meta(GUN_META, gun)


# The gun the shooter has out right now: the game makes the bullets in the same frame as the shot.
func _gun_of(shot: Node) -> StringName:
	var player := NetUtil.player_for_peer(int(shot.get(&"shooter_peer")))
	if player == null or not is_instance_valid(player):
		return &""
	var item: ItemData = null
	if player.has_method(&"drawn_weapon"):
		item = player.drawn_weapon()
	if item == null and player.inventory != null:
		item = player.inventory.selected_item()
	if item == null or not item.is_gun():
		return &""
	return item.id


func _swap_script(node: Object, script: Script) -> bool:
	var keep := {}
	for prop: Dictionary in node.get_property_list():
		if int(prop.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			keep[prop.name] = node.get(prop.name)
	node.set_script(script)
	if node.get_script() != script:
		return false
	for key: String in keep:
		node.set(key, keep[key])
	return true


# ---- HEADSHOT CHECK (called by headshot_shot.gd right before the bullet does damage) -------------

## The damage multiplier for this bullet hitting this spot: 1.0 when it isn't a headshot.
func headshot_mult(shot: Node3D, hit: Dictionary) -> float:
	if shot == null or hit.is_empty():
		return 1.0
	var source := StringName(shot.get(&"source"))
	var by_player := source == &"player"
	var victim := Damage.victim_of(hit.get("collider"))
	if not _can_hurt(shot, victim):
		return 1.0
	var at: Vector3 = hit.get("position", shot.global_position)
	var vel: Vector3 = shot.get(&"velocity")
	if not _is_head_hit(victim, hit.get("collider"), at, vel):
		return 1.0
	var style := StringName(shot.get(&"style"))
	var gun := StringName(shot.get_meta(GUN_META, &""))
	var mult := _mult_for(gun, style) if by_player else NPC_SHOT_MULT
	if is_equal_approx(mult, 1.0):
		return 1.0                      # no bonus for this gun: no "HEADSHOT" text either
	_count += 1
	if LOG_HEADSHOTS:
		_log("headshot #%d: %s -> %s, x%s (%s damage -> %s)" % [_count,
			String(gun) if gun != &"" else String(style) + " (" + String(source) + ")",
			_who(victim), _num(mult), _num(float(shot.get(&"damage"))), _num(float(shot.get(&"damage")) * mult)])
	if by_player and SHOW_TEXT:
		var shooter := int(shot.get(&"shooter_peer"))
		if shooter == _my_peer():
			_show_text()
		elif hood.net.is_host() and hood.net.is_online():
			# 0.24.1 (user, 20 Dec): a crewmate's headshot shows on their own screen too.
			hood.net.send_to(shooter, _mod_id, "hs_text", 1)
	return mult


# Every NPC and player, and roughly where their head is, listed once per physics frame (bullets
# ask for it on every step).
func _people() -> Array[Node]:
	var frame := Engine.get_physics_frames()
	if frame != _people_frame:
		_people_frame = frame
		var tree := hood.get_tree() as SceneTree
		_people_list = tree.get_nodes_in_group(Npc.GROUP)
		_people_list.append_array(tree.get_nodes_in_group(&"player"))
		_people_top.resize(_people_list.size())
		for i in _people_list.size():
			var body := _people_list[i] as Node3D
			_people_top[i] = body.global_position + Vector3.UP * 1.7 if body != null and body.is_inside_tree() else Vector3(1e9, 1e9, 1e9)
	return _people_list


## True when this bullet can hurt this person (alive, not shrugging it off): only those get headshots.
func _can_hurt(shot: Node3D, victim: Node3D) -> bool:
	if victim == null or not is_instance_valid(victim):
		return false
	var by_player := StringName(shot.get(&"source")) == &"player"
	if victim is Npc:
		var npc := victim as Npc
		if npc.is_dead() or npc.is_protected_npc():
			return false
		if by_player and npc is GangNpc and npc.has_method(&"is_family_crew") and bool(npc.call(&"is_family_crew")):
			return false                # your own crew shrugs off your bullets anyway
		return true
	if victim is Player:
		var target := victim as Player
		if target.is_dead() or target.peer_id == int(shot.get(&"shooter_peer")):
			return false
		if by_player and (not HITS_ON_PLAYERS or not Net.friendly_fire):
			return false
		return true
	return false


## Called by headshot_shot.gd on every step of a bullet. The game's hit test only knows the body
## capsule, which stops at 1.72 m while the head goes up to 1.86 m. This finds a head the bullet
## goes through on this step before anything the game's test hit, and returns it as the hit.
## Empty = keep the game's hit.
func head_trace(shot: Node3D, from: Vector3, to: Vector3, game_hit: Dictionary) -> Dictionary:
	if not HEAD_HITBOX or shot == null:
		return {}
	var step := to - from
	var length := step.length()
	if length < 0.0001:
		return {}
	var dir := step / length
	var limit := length
	if not game_hit.is_empty():
		limit = from.distance_to(game_hit.get("position", to))
	var skip: Variant = shot.get(&"_exclude")
	var best := {}
	var best_d := limit - 0.001
	var people := _people()
	for i in people.size():
		# cheap test first: is this person anywhere near this step of the bullet?
		var top := _people_top[i]
		if Geometry3D.get_closest_point_to_segment(top, from, to).distance_squared_to(top) > 2.25:
			continue
		var node: Variant = people[i]
		if not is_instance_valid(node):
			continue
		var person := node as CharacterBody3D
		if person == null or not person.is_inside_tree():
			continue
		if person.collision_layer == 0 or not person.is_visible_in_tree():
			continue                    # not hittable right now (in a car, hidden, ...)
		var col := person.get(&"collider") as CollisionShape3D
		if col == null or col.disabled:
			continue
		if skip is Array and (skip as Array).has(person.get_rid()):
			continue
		var visual := person.get(&"character") as CharacterVisual
		if visual != null and visual.has_method(&"is_ragdolling") and visual.is_ragdolling():
			continue                    # ragdolls have real bone hitboxes
		if not _can_hurt(shot, person):
			continue
		var head := _head_capsule(person)
		var pts := Geometry3D.get_closest_points_between_segments(from, to, head[0], head[1])
		if pts.size() < 2:
			continue
		var r := float(head[2])
		var gap := pts[0].distance_to(pts[1])
		if gap > r:
			continue
		# where the bullet enters the head (close enough: the head is small)
		var at: Vector3 = pts[0] - dir * sqrt(maxf(r * r - gap * gap, 0.0))
		var d := from.distance_to(at)
		if (at - from).dot(dir) < 0.0:
			at = from
			d = 0.0
		if d >= best_d:
			continue
		var normal := at - pts[1]
		normal = normal.normalized() if normal.length_squared() > 0.000001 else -dir
		best_d = d
		best = {"collider": person, "position": at, "normal": normal,
			"collider_id": person.get_instance_id(), "rid": person.get_rid(), "shape": 0}
	return best


## Gun Attachments 0.37.0: the living person this bullet is about to hit, or null.
func alive_npc(hit: Dictionary) -> Variant:
	var victim: Variant = Damage.victim_of(hit.get("collider")) if not hit.is_empty() else null
	return victim if victim is Npc and not (victim as Npc).is_dead() and not (victim as Npc).is_protected_npc() else null


func count_kill(victim: Variant, gun: StringName, shooter: int) -> void:
	if gun == &"" or not is_instance_valid(victim) or not (victim as Npc).is_dead() or not Engine.has_meta(&"ga_extras"):
		return
	var extras: Variant = Engine.get_meta(&"ga_extras")
	if is_instance_valid(extras):
		(extras as Object).call(&"killed", gun, shooter)


func _mult_for(gun: StringName, style: StringName) -> float:
	if gun != &"" and GUN_MULT.has(String(gun)):
		return float(GUN_MULT[String(gun)])
	return _type_mult(style)


func _type_mult(style: StringName) -> float:
	return float(TYPE_MULT.get(String(style), DEFAULT_MULT))


func _is_head_hit(victim: Node3D, collider: Variant, at: Vector3, vel: Vector3) -> bool:
	# Ragdolling (knocked over, still alive): the game's bone hitboxes are there, use them.
	if collider is PhysicalBone3D:
		return Dismember.bone_region(victim, collider) == Dismember.HEAD
	if vel.length_squared() < 0.0001 or not at.is_finite():
		return false
	var dir := vel.normalized()
	var head := _head_capsule(victim)     # [bottom, top, radius, scale]
	var axis: Vector3 = (head[1] - head[0]).normalized()
	if (at - (head[0] as Vector3)).dot(axis) < -LOWEST_ENTRY * float(head[3]):
		return false
	var from := at - dir * LOOK_BACK
	var to := at + dir * LOOK_AHEAD
	var pts := Geometry3D.get_closest_points_between_segments(from, to, head[0], head[1])
	if pts.size() < 2:
		return false
	return pts[0].distance_to(pts[1]) <= float(head[2])


## The head as a capsule in world space: [bottom point, top point, radius, person's scale].
func _head_capsule(victim: Node3D) -> Array:
	var visual := victim.get(&"character") as CharacterVisual
	var s := 1.0
	var base := Vector3.INF
	var up := Vector3.UP
	if visual != null and is_instance_valid(visual) and visual.is_inside_tree():
		s = absf(visual.global_basis.get_scale().y)
		if not is_finite(s) or s < 0.3 or s > 3.0:
			s = 1.0
		var xf := visual.head_global_transform()
		base = xf.origin
		var bone_up := xf.basis.y.normalized()
		if bone_up.is_finite() and bone_up.dot(Vector3.UP) > 0.25:
			up = bone_up
	# no skeleton, or a head bone that isn't where a head can be: use the standard height
	var feet := victim.global_position
	if not base.is_finite() or base.y < feet.y + 0.6 * s or base.y > feet.y + 2.6 * s \
			or Vector2(base.x - feet.x, base.z - feet.z).length() > 0.8 * s:
		base = feet + Vector3.UP * HEAD_BONE_Y * s
		up = Vector3.UP
	var size := clampf(HEAD_SIZE, 0.5, 3.0)
	var center := base + up * (HEAD_CENTER * s)
	var half := up * (HEAD_HALF * s * size)
	return [center - half, center + half, HEAD_RADIUS * s * size, s]


# ---- FEEDBACK ------------------------------------------------------------------------------------

func _my_peer() -> int:
	var tree := hood.get_tree() as SceneTree
	if tree == null or tree.get_multiplayer() == null:
		return 1
	return tree.get_multiplayer().get_unique_id()


func _show_text() -> void:
	if _label == null or not is_instance_valid(_label):
		_layer = CanvasLayer.new()
		_layer.name = "HeadshotText"
		_layer.layer = 60
		_label = Label.new()
		_label.text = "HEADSHOT"
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_label.set_anchors_preset(Control.PRESET_CENTER)
		_label.custom_minimum_size = Vector2(240.0, 32.0)
		_label.offset_left = -120.0
		_label.offset_right = 120.0
		_label.offset_top = 34.0
		_label.offset_bottom = 66.0
		_label.add_theme_font_size_override(&"font_size", 22)
		_label.add_theme_color_override(&"font_color", Color(1.0, 0.32, 0.25))
		_label.add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
		_label.add_theme_constant_override(&"outline_size", 6)
		_layer.add_child(_label)
		hood.add_child(_layer)
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_label.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_label.visible = true
	_tween = _label.create_tween()
	_tween.tween_interval(0.45)
	_tween.tween_property(_label, "modulate:a", 0.0, 0.35)


# ---- LOG -----------------------------------------------------------------------------------------

# Every gun in the game (mod guns included) and the headshot multiplier it gets.
func _log_guns() -> void:
	var rows: Array[String] = []
	var items: Variant = ItemDB.get(&"items")
	if items is Dictionary:
		for key: Variant in (items as Dictionary):
			var item := (items as Dictionary)[key] as ItemData
			if item == null or not item.is_gun():
				continue
			var style := &"shotgun" if item.pellet_count > 1 else (&"rifle" if item.automatic else &"pistol")
			var from := "own" if GUN_MULT.has(String(item.id)) else String(style)
			rows.append("%s x%s (%s)" % [String(item.id), _num(_mult_for(item.id, style)), from])
	if rows.is_empty():
		_log("guns: none found in ItemDB yet - they still get the multiplier of their type")
	else:
		_log("headshot multipliers: " + ", ".join(rows))


func _who(victim: Node) -> String:
	var hp: Variant = victim.get(&"health")
	return "%s (%s hp)" % [victim.name, _num(float(hp)) if hp != null else "?"]


func _num(v: float) -> String:
	return str(snappedf(v, 0.01))


func _load_own(file: String) -> Script:
	for dir: String in _mod_dirs():
		var path := dir.path_join(file)
		if not FileAccess.file_exists(path) and not ResourceLoader.exists(path):
			continue
		var script := load(path) as Script
		if script == null or not script.can_instantiate():
			_err("%s did not load (see the game's log for the script error)" % path)
			return null
		return script
	_err("%s not found next to main.gd" % file)
	return null


func _mod_dirs() -> Array[String]:
	var dirs: Array[String] = []
	var own := String(get_script().resource_path).get_base_dir()
	if own != "":
		dirs.append(own)
	for key: String in ["_dir", "dir", "path", "folder", "root", "source_path"]:
		var at := str(_mod.get(key, ""))
		if at != "" and not dirs.has(at):
			dirs.append(at)
	return dirs


func _log(msg: String) -> void:
	if hood != null and hood.has_method(&"log_info"):
		hood.log_info(msg, _mod_id)
	else:
		print("[headshots] ", msg)


func _err(msg: String) -> void:
	if hood != null and hood.has_method(&"log_error"):
		hood.log_error(msg, _mod_id)
	else:
		push_warning("[headshots] " + msg)


# ---- BULLET SPEED (0.24.1) -----------------------------------------------------------------------

## User, 20 Dec: "make the bullet projectiles 5 times faster". Every round in the game (players',
## gangs', police's, SWAT's, mod guns') flies BULLET_SPEED x as fast, on every player's screen, and
## lives 1/BULLET_SPEED as long so it reaches no further than before.
const BULLET_SPEED := 5.0


func _speed_up(node: Node) -> void:
	if node.has_meta(&"ga_fast"):
		return
	node.set_meta(&"ga_fast", true)
	node.set(&"velocity", (node.get(&"velocity") as Vector3) * BULLET_SPEED)
	node.set(&"lifetime", float(node.get(&"lifetime")) / BULLET_SPEED)
