extends SceneTree
const Recoil := preload("res://mods/gun_attachments/guns/recoil.gd")
var pass_n := 0
var fail_n := 0
func ok(c: bool, w: String) -> void:
	if c: pass_n += 1
	else:
		fail_n += 1
		print("FAIL: ", w)
class FakePlayer extends Node:
	var yaw := 0.0
	var pitch := 0.0
	var net_state := 0
	var car := false
	func look_angles() -> Vector2: return Vector2(yaw, pitch)
	func set_look_angles(y: float, p: float) -> void:
		yaw = y
		pitch = p
	func is_in_vehicle() -> bool: return car
	func is_sitting() -> bool: return false
func gun(auto: bool, long: bool, cd: float, pellets: int = 1) -> ItemData:
	var it := ItemData.new()
	it.id = &"g%d%d%d" % [int(auto), int(long), pellets]
	it.automatic = auto
	it.long_gun = long
	it.attack_cooldown = cd
	it.pellet_count = pellets
	return it
func _initialize() -> void:
	var r = Recoil.new()
	var p := FakePlayer.new()
	var pistol := gun(false, false, 0.15)
	var rifle := gun(true, true, 0.09)
	var shotgun := gun(false, true, 0.95, 8)
	ok(Recoil.kind_of(pistol, {}) == "pistol" and Recoil.kind_of(rifle, {}) == "auto" and Recoil.kind_of(shotgun, {}) == "shotgun", "kinds")
	ok(Recoil.kind_of(gun(false, true, 1.2), {}) == "heavy", "slow single shots are heavy")
	ok(is_equal_approx(Recoil.kick_of(pistol, {}, {"recoil": 0.8}), 2.2 * 0.8), "recoil stat scales the kick")
	ok(is_equal_approx(Recoil.kick_of(pistol, {"kick": 2.0}, {}), 2.0), "a profile can set its kick")
	var smg := gun(true, true, 0.08)
	smg.id = &"ga_smg"
	ok(is_equal_approx(Recoil.kick_of(smg, {}, {}), 1.15) and is_equal_approx(Recoil.kick_of(rifle, {}, {}), 0.7), "SMG kicks more than the auto rifles")
	# climb then settle: one hip shot
	r.on_shot(pistol, {}, {})
	var peak := 0.0
	for i in 120:
		r.tick(p, 1.0 / 60.0, false)
		peak = maxf(peak, rad_to_deg(p.pitch))
	ok(absf(peak - 2.2) < 0.2, "hip shot climbs about 2.2 deg (%.3f)" % peak)
	ok(absf(rad_to_deg(p.pitch) - 2.2 * 0.4) < 0.1, "then settles back 60%% (%.3f)" % rad_to_deg(p.pitch))
	# aimed shot kicks less
	p.pitch = 0.0
	for i in 30:
		r.tick(p, 1.0 / 60.0, true)
	r.on_shot(pistol, {}, {})
	var peak2 := 0.0
	for i in 120:
		r.tick(p, 1.0 / 60.0, true)
		peak2 = maxf(peak2, rad_to_deg(p.pitch))
	ok(absf(peak2 - 2.2 * 0.75) < 0.15, "aimed shot climbs 25%% less (%.3f)" % peak2)
	# in a car: no movement, state cleared
	p.pitch = 0.0
	r.on_shot(pistol, {}, {})
	p.car = true
	r.tick(p, 1.0 / 60.0, false)
	ok(p.pitch == 0.0, "no climb in a vehicle")
	p.car = false
	r.tick(p, 1.0 / 60.0, false)
	ok(p.pitch == 0.0, "nothing left over after a vehicle")
	# heat: first shot clean, then builds, host+shooter asking for one shot count once, cools off
	var first: float = r.spread_add(p, rifle, {}, {}, false)
	ok(first == 0.0, "first shot has no heat (%.3f)" % first)
	var again: float = r.spread_add(p, rifle, {}, {}, false)
	ok(again == 0.0, "the same shot asked twice counts once")
	OS.delay_msec(30)
	var second: float = r.spread_add(p, rifle, {}, {}, false)
	ok(second > 0.2 and second < 0.29, "second shot has the first shot's heat (%.3f)" % second)
	var many := 0.0
	for i in 40:
		OS.delay_msec(25)
		many = r.spread_add(p, rifle, {}, {}, false)
	ok(many <= 5.0 and many > 2.0, "automatic heat builds and is capped (%.3f)" % many)
	OS.delay_msec(30)
	var aimed: float = r.spread_add(p, rifle, {}, {}, true)
	ok(aimed < many, "aiming takes some heat off (%.3f)" % aimed)
	OS.delay_msec(2100)
	var cooled: float = r.spread_add(p, rifle, {}, {}, false)
	ok(cooled < 0.3, "heat cools off after a pause (%.3f)" % cooled)
	ok(r.spread_add(p, shotgun, {}, {}, false) == 0.0, "shotguns keep their own spread")
	OS.delay_msec(500)
	p.net_state = 2
	ok(absf(r.spread_add(p, pistol, {}, {}, false) - 1.4) < 0.01, "running adds 1.4 deg")
	OS.delay_msec(500)
	ok(absf(r.spread_add(p, pistol, {}, {}, true) - 1.4 * 0.4 - 0.45 * 0.6 * 0.0) < 0.5, "aimed running adds less")
	p.net_state = 4
	ok(Recoil.spread_mult(p) == 0.75, "crouching tightens spread")
	p.net_state = 1
	ok(Recoil.spread_mult(p) == 1.0, "walking: no crouch bonus")
	print("RESULT %d passed, %d failed" % [pass_n, fail_n])
	quit(1 if fail_n else 0)
