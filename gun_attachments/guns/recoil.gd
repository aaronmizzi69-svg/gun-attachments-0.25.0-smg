extends RefCounted
## Gun Attachments 0.18: real recoil for this mod's guns and the game's guns.
##
## - Climb: every shot pushes the aim up (and a little to one side). Aiming takes AIM_KICK off it.
##   When the shots stop, the aim settles RECOVER of the way back over RECOVER_TIME seconds.
##   The attachments' "recoil" stat scales it (a brace or a grip: less; a booster: more).
## - Heat: every shot adds spread that cools off at HEAT_COOL degrees a second. Aiming takes AIM_HEAT
##   of it off. Automatic guns can build more (HEAT_MAX_AUTO). Scaled by the "recoil" stat too.
## - Stance: crouching tightens the spread (CROUCH); moving adds to it (MOVE_ADD), less when aiming.
##
## Guns another mod handles itself (Reshape Arms' guns, which have the same kind of recoil) are left
## to that mod: main.gd asks reshape_handles() before calling anything here.
## A gun's profile can set "kick" (degrees per shot) and "heat" (degrees of spread per shot).

const KICK := {"pistol": 2.2, "rifle": 1.0, "auto": 0.7, "shotgun": 2.6, "heavy": 2.2}
# Guns that kick more or less than their kind (degrees per shot). jo 0.18.0: the SMG kicks a good deal
# more than the automatic rifles; the Machine Pistol is a pistol, so it got its share of the doubling.
const GUN_KICK := {&"ga_smg": 1.15, &"machine_pistol": 1.3, &"deagle": 4.2, &"battle_rifle": 2.3, &"duty_pistol": 1.7, &"pump_shotgun": 3.0,
	&"navy_revolver": 3.6, &"crossbow": 1.2, &"hunting_rifle": 4.0, &"typewriter": 1.35, &"heavy_mg": 1.7, &"ak47": 1.45, &"magnum": 5.2}
const HEAT := {"pistol": 0.45, "rifle": 0.35, "auto": 0.28, "shotgun": 0.0, "heavy": 0.9}
const AIM_KICK := 0.75                  # x the climb when fully aimed
const KICK_IN := 0.06                   # seconds the climb takes to arrive
const RECOVER := 0.6                    # share of the climb the aim settles back
const RECOVER_TIME := 0.32
const AIM_TIME := 0.25                  # how fast the aim weight follows aiming in and out
const HEAT_MAX := 3.0
const HEAT_MAX_AUTO := 5.0
const HEAT_COOL := 2.5                  # degrees a second
const AIM_HEAT := 0.6                   # x the heat when aimed
const SAME_SHOT := 0.02                 # host and shooter both ask for one shot: count it once
# Player.MoveState: IDLE, WALK, RUN, AIR, CROUCH, CROUCH_WALK, SIT -> extra degrees
const MOVE_ADD: Array[float] = [0.0, 0.45, 1.4, 2.2, 0.0, 0.2, 0.0]
const AIM_MOVE := 0.4                   # x the moving spread when aimed
const CROUCH := 0.75                    # x the spread when crouched
const CROUCH_STATES: Array[int] = [4, 5]

var _climb := 0.0                       # degrees still to climb (local player)
var _yaw := 0.0
var _back := 0.0                        # degrees still to settle back
var _ads := 0.0                         # 0 hip .. 1 aimed (local player)
var _heat := {}                         # player instance id -> {"h", "t", "gun"}


## "pistol", "rifle" (single shot), "auto", "shotgun" or "heavy" (slow, hard-kicking single shots).
static func kind_of(item: ItemData, profile: Dictionary) -> String:
	if item == null:
		return "rifle"
	var k := String(profile.get("kind", ""))
	if item.pellet_count > 1 or k == "shotgun":
		return "shotgun"
	if item.automatic:
		return "auto"
	if item.attack_cooldown >= 0.7:
		return "heavy"
	if k == "pistol" or (k == "" and not item.long_gun):
		return "pistol"
	return "rifle"


## Degrees the aim climbs for one shot, before aiming.
static func kick_of(item: ItemData, profile: Dictionary, st: Dictionary) -> float:
	var base := float(profile.get("kick", GUN_KICK.get(item.id, KICK[kind_of(item, profile)])))
	return base * clampf(float(st.get("recoil", 1.0)), 0.2, 3.0)


## The local player fired one shot.
func on_shot(item: ItemData, profile: Dictionary, st: Dictionary) -> void:
	var k := kick_of(item, profile, st) * lerpf(1.0, AIM_KICK, _ads)
	_climb += k
	_yaw += randf_range(-0.3, 0.3) * k


## Every frame for the local player: moves the aim.
func tick(player: Node, delta: float, aiming: bool) -> void:
	_ads = move_toward(_ads, 1.0 if aiming else 0.0, delta / AIM_TIME)
	if _climb <= 0.0001 and _back <= 0.0001 and absf(_yaw) <= 0.0001:
		return
	if player == null or not is_instance_valid(player) or not player.has_method(&"set_look_angles") \
			or bool(player.call(&"is_in_vehicle")) or bool(player.call(&"is_sitting")):
		reset()
		return
	var up := 0.0
	var side := 0.0
	var f := clampf(delta / KICK_IN, 0.0, 1.0)
	if _climb > 0.0:
		var step := minf(_climb, _climb * f + 0.01)
		_climb -= step
		up += step
		_back += step * RECOVER
	if absf(_yaw) > 0.0001:
		side = _yaw * f
		_yaw -= side
	if _back > 0.0 and _climb < 0.05:
		var back := minf(_back, maxf(_back * clampf(delta * 3.0 / RECOVER_TIME, 0.0, 1.0), delta * 1.5))
		_back -= back
		up -= back
	var look: Variant = player.call(&"look_angles")
	if look is Vector2:
		player.call(&"set_look_angles", (look as Vector2).x + deg_to_rad(side), (look as Vector2).y + deg_to_rad(up))


func reset() -> void:
	_climb = 0.0
	_yaw = 0.0
	_back = 0.0


## Extra degrees of spread for this shot: heat (counted here, once per shot) plus moving.
## Shotguns keep their own pellet spread.
func spread_add(player: Node, item: ItemData, profile: Dictionary, st: Dictionary, aimed: bool) -> float:
	if player == null or item == null:
		return 0.0
	var kind := kind_of(item, profile)
	if kind == "shotgun":
		return 0.0
	var key := player.get_instance_id()
	var now := Time.get_ticks_msec() / 1000.0
	var h: Dictionary = _heat.get(key, {"h": 0.0, "t": now, "gun": item.id})
	var heat := float(h.h)
	var gap := now - float(h.t)
	if StringName(h.gun) != item.id:
		heat = 0.0
	if gap >= SAME_SHOT or StringName(h.gun) != item.id or float(h.h) == 0.0:
		heat = maxf(0.0, heat - HEAT_COOL * gap)
		var add := float(profile.get("heat", HEAT[kind])) * clampf(float(st.get("recoil", 1.0)), 0.2, 3.0)
		var cap := HEAT_MAX_AUTO if item.automatic else HEAT_MAX
		var shown := heat                    # this shot gets the heat built before it
		heat = minf(heat + add, cap)
		_heat[key] = {"h": heat, "t": now, "gun": item.id, "shown": shown}
		if _heat.size() > 64:
			_heat.clear()
		h = _heat[key]
	var state := int(player.get(&"net_state")) if "net_state" in player else 0
	var moving := float(MOVE_ADD[state]) if state >= 0 and state < MOVE_ADD.size() else 0.0
	return float(h.get("shown", 0.0)) * (AIM_HEAT if aimed else 1.0) + moving * (AIM_MOVE if aimed else 1.0)


## x the spread for the stance (crouched: tighter).
static func spread_mult(player: Node) -> float:
	if player == null or not ("net_state" in player):
		return 1.0
	return CROUCH if CROUCH_STATES.has(int(player.get(&"net_state"))) else 1.0


## For the stat bars: the gun's handling with these stats, 0..1 (1 = no climb).
static func control_of(item: ItemData, profile: Dictionary, st: Dictionary) -> float:
	return clampf(1.0 - kick_of(item, profile, st) / 4.0, 0.05, 1.0)
