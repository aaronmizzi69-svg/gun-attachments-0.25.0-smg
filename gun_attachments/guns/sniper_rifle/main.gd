extends Node
## DKS-501 Sniper Rifle (v1.4) - a bolt-action player gun with its own .338 Lapua Magnum rounds, sold by the black
## market dealer. Built like the AR-15 mod (same parts, same shared unlocks add-ons).
## - Models (Sketchfab, CC-BY-4.0, see CREDITS.txt): sniper_rifle.glb, "DKS-501 Sniper Rifle" by
##   TrevorLaws (only turned so the barrel points -Z, like ar15.glb). ammo_338.glb (v1.2), "Lapua Magnum
##   Ammo cal. .338" by Yevhen Avramenko, stood up, its colour texture only, at 256 px.
## - Adds the item "sniper_rifle" to ItemDB as a copy of the game's rifle (res://resources/items/rifle.tres)
##   made bolt-action: one shot per click, BOLT_TIME between shots, MAG_SIZE rounds, DAMAGE per hit,
##   no spread, a fast round with a long reach. It fires "ammo_308" (the .338 Lapua Magnum since v1.2;
##   the id is kept so saved rounds stay), a copy of the rifle's rounds.
##   The game's rifle and rifle rounds are not changed.
## - DAMAGE 130: one body shot drops a police officer (90 health); with the Headshot Damage mod (x1.5
##   for guns that aren't full-auto) one head shot drops a SWAT officer (180 health = 2x a cop).
## - Unlock "DKS-501" in the planner's UPGRADES tab (the MILITARY gun path, last, after the Rifle;
##   PERK_PRICE from the family bank). Until then the dealer shows the DKS-501 and its
##   rounds as LOCKED.
## - First person: the game's rifle arms and animations, holding the DKS-501. After each shot the gun
##   is rolled and pulled back while the bolt is worked (two clicks). Aiming looks through the scope:
##   once aimed in, the scope picture fills the screen (the gun is hidden), 4x; V switches 4x / 8x.
##   Turning is slowed while zoomed, so the cross-hair doesn't fly about.
## - Other players (and third person) see the DKS-501 in the hand with the rifle's long-gun pose,
##   with a muzzle flash, a deep boom and the bolt clicks.
## v1.4 (gun_attachments v0.27.0): after a shot the right hand works the bolt (first person). The handle is a
##   part of its own in sniper_rifle.glb, "sniper_bolt_low"; the pose is laid over the game's animations.
## v1.3 (gun_attachments v0.26.0): its own first-person reload and draw (sniper_clips.json); the
## magazine moves with the hand (it used to stay in the gun).
## Works next to the AR-15, colt_m4 and gun_attachments mods (own item ids, the shared
## unlocks add-ons are the same files they ship).

const GUN_ID := &"sniper_rifle"
const AMMO_ID := &"ammo_308"
const RIFLE_ID := &"rifle"
const DEALER := &"blackmarket_vendor"
const MODEL_GLB := "sniper_rifle.glb"
const AMMO_GLB := "ammo_338.glb"           # v1.2: the .338 Lapua Magnum round (item id kept: saves keep their rounds)
const HELD_SCRIPT := "sniper_held.gd"
const VIEW_SCRIPT := "sniper_view.gd"
const DEALER_SCRIPT := "unlocks_dealer.gd"   # shared add-ons ("hood_mod_unlocks"), same files in other mods
const HEISTS_SCRIPT := "unlocks_heists.gd"
const PERK_VIEW_SCRIPT := "unlocks_tree.gd"
const HMU_META := &"hood_mod_unlocks"
const MOD_META := &"sniper_rifle_mod"
const GAME_HEISTS := "res://scripts/autoload/heists.gd"
const NPC_SCRIPT := "res://scripts/npc/npc.gd"
const GAME_PERK_VIEW := "res://scripts/ui/perk_tree_view.gd"
const RIFLE_FP_SCENE := "res://scenes/weapons/rifle_fp.tscn"

# ---- STATS (compared with the game's rifle) -------------------------------
const DAMAGE := 130.0                   # per hit (rifle 24). Cop 90 health, SWAT 180 (head x1.5 = 195)
const BOLT_TIME := 1.35                 # seconds between shots (rifle 0.09, full-auto)
const MAG_SIZE := 5                     # rifle 30
const RANGE := 300.0                    # metres (rifle 60). The game keeps a round alive 1.6 s at most
const ROUND_SPEED := 320.0              # m/s (rifle 70): little drop (about 12 cm at 100 m)
const SPREAD := 0.0                     # degrees (rifle 2.2). The game shoots dead straight under 0.5
const KNOCKBACK := 6.0                  # rifle 2.5
const DISMEMBER := 0.8                  # rifle 0.35
const BUY_PRICE := 3150                 # black market price. A buy_price is charged as is (no markup)
const SELL_VALUE := 1200                # what it is worth when sold on (rifle 420)
const DISPLAY_NAME := "DKS-501"
const DESCRIPTION := "Bolt-action sniper rifle with a toggleable scope. One shot at a time, five-round magazine, hits very hard. Uses .338 Lapua Magnum rounds."

# ---- AMMO (compared with the game's rifle rounds) ---------------------------
const AMMO_PRICE_MULT := 3.0            # rifle rounds are $2 each (2.6 at the dealer) -> $8 a round
const AMMO_SELL_MULT := 2.0             # rifle rounds sell for $3 -> $6 (kept under the $8 price)
const AMMO_STACK := 40                  # rifle rounds 90
const AMMO_NAME := ".338 Lapua Magnum"
const AMMO_DESCRIPTION := ".338 Lapua Magnum rounds for the DKS-501."
const AMMO_WORLD_SCALE := 2.0           # the real round is 9.3 cm: shown at 2x when dropped, like the 5.56

# ---- UPGRADES TAB -----------------------------------------------------------
const PERK_ID := &"weapon_dks501"
const PERK_NAME := "DKS-501"
const PERK_PRICE := 45000               # v0.17: MILITARY path, last (family bank)
const PERK_AFTER := &"weapon_rifle"     # v0.17: after (and needs) the Rifle
const PERK_COLUMN := &"military"       # v0.17: Gun Attachments' MILITARY column
const PERK_NEEDS := &""                 # v0.17: the one before it in its column (the Rifle)
const PERK_BLURB := "Bolt-action DKS-501 sniper rifle and .338 Lapua Magnum rounds at the black market."

# ---- MODEL ------------------------------------------------------------------
# sniper_rifle.glb as loaded: barrel along -Z, up +Y, right side +X, 87 units long.
const RAW_BORE_Y := 0.038               # height of the barrel's centre line
const RAW_BUTT_Z := 12.371              # back of the rubber butt pad
const RAW_BODY_MUZZLE_Z := -50.0        # the point matched to the rifle's muzzle (the rest sticks out)
const RAW_MUZZLE_Z := -74.605           # front of the muzzle
const RAW_MIN := Vector3(-2.163, -10.065, -74.605)   # the model's bounds (for the icon)
const RAW_MAX := Vector3(2.163, 8.153, 12.371)
# Sized like the AR-15 mod: butt to RAW_BODY_MUZZLE_Z is made the rifle's length, so the DKS-501 is
# about 1.15 m long overall and the grip sits about where the rifle's does.
# In the hand (other players, third person, on the ground): the game's rifle (scenes/weapons/rifle.tscn)
# points +Z with its bore at y 0.088 and its muzzle at z +0.5, about 0.8 m long.
const HELD_BODY_LENGTH := 0.8
const HELD_MUZZLE := Vector3(0.0, 0.088, 0.5)
const HELD_EXTRA_OFFSET := Vector3.ZERO  # metres, x right, y up, z forward
# First person: fitted to the stock rifle on the arms' gun bone when the view is built. Nudge here:
const FP_SCALE_MULT := 1.0
const FP_OFFSET := Vector3.ZERO         # in rifle lengths (0.05 = 5%), x right, y up, z forward
const GUN_BONE := "Main"                # PistolViewmodel.GUN_BONE

const VIEW_META := &"sniper_rifle_view"

# ---- BOLT (first person) --------------------------------------------------------
const BOLT_START := 0.3                 # seconds after the shot the bolt is worked
const BOLT_LENGTH := 0.65               # seconds it takes
# v1.4: worked by hand ("layer" in sniper_clips.json). It has to be over before the next shot (BOLT_TIME).
const HAND_START := 0.15                # seconds after the shot the hand leaves the grip
const HAND_FADE := 0.08                 # seconds the hand's pose blends in or out
const HAND_OPEN := 0.46                 # where in it the bolt goes back, and is home again (its clicks), 0..1
const HAND_CLOSE := 0.73
# without that (a part missing), the gun is only rolled, as before:
const BOLT_ROLL_DEG := 14.0             # the gun rolls right
const BOLT_PULL := Vector3(0.015, -0.02, 0.05)   # and comes back and down a little (camera space, metres)
const HEAVY_KICK := true                # the game's heavier camera kick (the shotgun's) on each shot

# ---- SCOPE (first person) ---------------------------------------------------
const AIM_ZOOMS := [4.0, 8.0]           # magnifications while aimed in; ZOOM_KEY cycles through them
const ZOOM_KEY := KEY_V                 # works only with the DKS-501 in hand (the AR-15 uses V for its own)
const ZOOM_HINT := true                 # key hint "[V] Zoom in / Zoom out" just above the game's Shoot hint
const SHOOT_HINT_WORDS := ["shoot", "fire", "use / fire"]
const ZOOM_HINT_FALLBACK_POS := Vector2(24.0, 130.0)
const SCOPE_FROM := 0.9                 # the scope picture shows from this much aimed in
const SCOPE_LOOK := "res://mods/gun_attachments/guns/scope_look.gd"   # the scope picture (0.35.0: shared with the optics)
const SCOPE_RADIUS := 0.46              # the picture's radius, share of the screen's height
const SLOW_TURN := true                 # turning slowed by the zoom while scoped
const OVERLAY_DIST := 0.12              # metres in front of the camera (well past its near plane)
const ALIGN_SIGHT := true               # line the scope up with your eye while aiming in
const SIGHT_REAR := Vector3(0.0, 5.614, -7.0)     # scope eyepiece and objective, sniper_rifle.glb units
const SIGHT_FRONT := Vector3(0.0, 5.614, -28.2)
const SIGHT_RAISE := 0.0
const MAX_SIGHT_FIX_DEG := 20.0
const MAX_SIGHT_FIX_M := 0.25

# ---- SHOP / INVENTORY ICON --------------------------------------------------
const ICON_PX := 128
const ICON_ANGLE_DEG := 12.0            # v0.17: tilt, muzzle LEFT and a little down (the game's guns)
const ICON_MARGIN := 1.04
const ICON_LIGHT := 1.3
const AMMO_ICON_ROUNDS := 3
const AMMO_ICON_GAP := 0.0195           # metres between them (a round is 14.6 mm wide)
const AMMO_ICON_ANGLE_DEG := -30.0
const ROUND_LENGTH := 0.0934            # ammo_338.glb: 93.4 mm long, 14.6 mm wide, base at y 0
const ROUND_DIAMETER := 0.0146

var hood
var _mod_id := ""
var _item: Resource = null
var _ammo: Resource = null
var _template: Node3D = null
var _scene: PackedScene = null
var _ammo_scene: PackedScene = null
var _held_script: Script = null
var _view_script: Script = null
var _dealer_script: Script = null
var _heists_script: Script = null
var _perk_view_script: Script = null
var _npc_script: Script = null
var _game_perk_view: Script = null
var _game_heists: Script = null
var _hmu_ok := {}
var _view: Node3D = null
var _view_player: Node = null
var _last_rounds := -1
var _was_reloading := false
var _was_empty := false
var _check_t := 0.0
var _icon: Texture2D = null
var _fp_model: Node3D = null
var _line: Variant = null               # guns/sight_line.gd (Gun Attachments 0.33.0): brings the sight to the middle of the screen
var _rest_pos0 := Vector3.ZERO
var _rest_rot0 := Vector3.ZERO
var _aim_t := 0.0
var _zoom_index := 0
var _bolt_t := -1.0                     # seconds since the last shot (-1: no bolt to work)
var _hidden_model: Node3D = null        # the view model hidden behind the scope picture
var _overlay: MeshInstance3D = null
var _overlay_mat: ShaderMaterial = null
var _look_last := Vector2.INF
var _hint_row: Control = null
var _hint_label: Label = null
var _hint_layer: CanvasLayer = null
var _shoot_label: Label = null
var _hint_scan_t := 0.0
var _hint_misses := 0                   # UI looks in a row that found no Shoot hint (backs off)
var _hint_missing_t := 0.0
var _hint_warned := false
var _ammo_icon: Texture2D = null
var _ammo_template: Node3D = null


func _mod_init(h, mod: Dictionary) -> void:
	hood = h
	_mod_id = str(mod.id)
	Engine.set_meta(MOD_META, self)
	add_to_group(MOD_META)
	_template = _load_model(mod, MODEL_GLB)
	_held_script = _load_own(HELD_SCRIPT)
	_scene = _build_held_scene()
	_ammo_template = _load_model(mod, AMMO_GLB)
	_ammo_scene = _build_ammo_scene()
	_view_script = _load_own(VIEW_SCRIPT)
	_dealer_script = _load_own(DEALER_SCRIPT)
	_heists_script = _load_own(HEISTS_SCRIPT)
	_perk_view_script = _load_own(PERK_VIEW_SCRIPT)
	_npc_script = load(NPC_SCRIPT) as Script
	_game_perk_view = load(GAME_PERK_VIEW) as Script
	_game_heists = load(GAME_HEISTS) as Script
	_register_items()
	if not ItemDB.database_loaded.is_connected(_register_items):
		ItemDB.database_loaded.connect(_register_items)   # ItemDB.reload() would drop the DKS-501
	_register_unlocks()
	_hook_heists()
	_hook_tree()
	_render_icons.call_deferred()
	if not RenderingServer.frame_pre_draw.is_connected(_late_frame):
		RenderingServer.frame_pre_draw.connect(_late_frame)
	_log("DKS-501 ready | damage %.0f, %.2f s between shots, %d rounds, %.0f m | $%d | .338 rounds $%d | unlock $%d, needs %s | models %s/%s" % [
		DAMAGE, BOLT_TIME, MAG_SIZE, RANGE, BUY_PRICE,
		int(_ammo.get("buy_price")) if _ammo != null else 0, PERK_PRICE, PERK_NEEDS,
		"ok" if _template != null else "MISSING", "ok" if _ammo_scene != null else "MISSING"])


func _ready() -> void:
	_hook_tree()


func _exit_tree() -> void:
	_drop_zoom_hint()
	_show_model(true)
	_hide_overlay()
	if RenderingServer.frame_pre_draw.is_connected(_late_frame):
		RenderingServer.frame_pre_draw.disconnect(_late_frame)
	if Engine.has_meta(MOD_META) and Engine.get_meta(MOD_META) == self:
		Engine.remove_meta(MOD_META)
	if _template != null and is_instance_valid(_template):
		_template.free()
		_template = null
	if _ammo_template != null and is_instance_valid(_ammo_template):
		_ammo_template.free()
		_ammo_template = null


func _input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	var key: Key = k.keycode if k.keycode != KEY_NONE else k.physical_keycode
	if key == ZOOM_KEY:
		_toggle_zoom()


func _process(delta: float) -> void:
	_check_t -= delta
	if _check_t <= 0.0:
		_check_t = 1.0
		_ensure_view()
	var on := false
	if _view != null and is_instance_valid(_view) and _view_player != null and is_instance_valid(_view_player):
		on = _drive_view(delta)
	if not on:
		_show_model(true)
		_hide_overlay()
		_look_last = Vector2.INF
	_tick_zoom_hint(delta)


# ---- PUBLIC API ---------------------------------------------------------------------

func item() -> Resource:
	return _item


func ammo() -> Resource:
	return _ammo


func dealer_items() -> Array[StringName]:
	return [GUN_ID, AMMO_ID]


func is_mod_item(id: StringName) -> bool:
	return id == GUN_ID or id == AMMO_ID


## True while the local player looks through the DKS-501's scope (other mods can ask).
func is_scoped() -> bool:
	return _hidden_model != null


# ---- ITEMS ------------------------------------------------------------------------

func _register_items() -> void:
	var rifle = ItemDB.get_item(RIFLE_ID)
	var rounds = ItemDB.get_item(&"rifle_ammo")
	if rifle == null or rounds == null:
		_err("the game's rifle or rifle_ammo item was not found - no DKS-501")
		return
	var shells = rounds.duplicate()
	shells.id = AMMO_ID
	shells.resource_name = AMMO_NAME
	shells.display_name = AMMO_NAME
	shells.description = AMMO_DESCRIPTION
	shells.max_stack = AMMO_STACK
	shells.buy_price = maxi(1, roundi(Npc.vendor_price(rounds, DEALER) * AMMO_PRICE_MULT))
	shells.sell_value = maxi(1, roundi(float(rounds.sell_value) * AMMO_SELL_MULT))
	if _ammo_scene != null:
		shells.world_scene = _ammo_scene
	if _ammo_icon != null:
		shells.icon = _ammo_icon
	_add_item(shells)
	_ammo = shells

	var gun = rifle.duplicate()
	gun.id = GUN_ID
	gun.resource_name = DISPLAY_NAME
	gun.display_name = DISPLAY_NAME
	gun.description = DESCRIPTION
	gun.damage = DAMAGE
	gun.attack_cooldown = BOLT_TIME
	gun.automatic = false               # one shot per click
	gun.magazine_size = MAG_SIZE
	gun.attack_range = RANGE
	gun.projectile_speed = ROUND_SPEED
	gun.spread_degrees = SPREAD
	gun.knockback = KNOCKBACK
	gun.dismember = DISMEMBER
	gun.ammo_item_id = AMMO_ID
	gun.ammo_per_shot = 1
	gun.pellet_count = 1
	gun.sell_value = SELL_VALUE
	gun.buy_price = BUY_PRICE
	if _icon != null:
		gun.icon = _icon
	if _scene != null:
		gun.world_scene = _scene
		gun.hand_scene = _scene
	_add_item(gun)
	_item = gun


func _add_item(it: Resource) -> void:
	var id := StringName(it.get("id"))
	ItemDB.items[String(id)] = it
	var by_cat = ItemDB.get("_by_category")
	if by_cat is Dictionary:
		var cat = it.get("category")
		var bucket: Array = (by_cat as Dictionary).get(cat, [])
		for old in bucket.duplicate():
			if old != null and StringName(old.get("id")) == id:
				bucket.erase(old)
		bucket.append(it)
		(by_cat as Dictionary)[cat] = bucket


# ---- ADD-ON SCRIPTS (same as the AR-15 mod) ------------------------------------------

func _swap_script(node: Object, script: Script) -> bool:
	var keep := {}
	for prop: Dictionary in node.get_property_list():
		if int(prop.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			keep[prop.name] = node.get(prop.name)
	var links: Array[Dictionary] = []
	for sig: Dictionary in node.get_signal_list():
		for c: Dictionary in node.get_signal_connection_list(StringName(sig.name)):
			links.append(c)
	node.set_script(script)
	if node.get_script() != script:
		return false
	for key: String in keep:
		node.set(key, keep[key])
	for c: Dictionary in links:
		var sig := StringName(c.signal.get_name()) if c.signal is Signal else StringName(c.get("signal_name", ""))
		var target: Callable = c.callable
		if sig != &"" and target.is_valid() and not node.is_connected(sig, target):
			node.connect(sig, target, int(c.get("flags", 0)))
	return true


func _hmu_reg() -> Dictionary:
	if not Engine.has_meta(HMU_META) or not (Engine.get_meta(HMU_META) is Dictionary):
		Engine.set_meta(HMU_META, {"version": 1, "serial": 0, "columns": [], "perks": [], "stock": []})
	return Engine.get_meta(HMU_META)


func _hmu_put(list_name: String, row: Dictionary, key: String) -> void:
	var reg := _hmu_reg()
	var list: Array = reg.get(list_name, [])
	for i in list.size():
		if list[i] is Dictionary and str((list[i] as Dictionary).get(key, "")) == str(row.get(key, "")) \
				and (key != "item" or str((list[i] as Dictionary).get("vendor", "")) == str(row.get("vendor", ""))):
			list.remove_at(i)
			break
	list.append(row)
	reg[list_name] = list
	reg["serial"] = int(reg.get("serial", 0)) + 1


func _register_unlocks() -> void:
	_hmu_put("perks", {
		"id": PERK_ID,
		"name": PERK_NAME,
		"item": GUN_ID,
		"items": [GUN_ID, AMMO_ID],
		"price": PERK_PRICE,
		"blurb": PERK_BLURB,
		"column": PERK_COLUMN,
		"after": PERK_AFTER,
		"requires": PERK_NEEDS,
		"path": PERK_COLUMN,            # v0.17: the MILITARY gun path (Gun Attachments sets the order and prices)
	}, "id")
	var after := &"rifle_ammo"
	for id: StringName in dealer_items():
		_hmu_put("stock", {"vendor": String(DEALER), "item": id, "after": after}, "item")
		after = id                      # the gun first, then its rounds


func _install_hmu(node: Object, base: Script, addon: Script, what: String) -> void:
	if node == null or addon == null or node.has_method(&"hood_mod_unlocks"):
		return
	if node.get_script() != base:
		_err("%s already has another mod's script - the DKS-501 can't be added there" % what)
		return
	if _swap_script(node, addon):
		if node.has_method(&"hmu_attach") and node is Node and (node as Node).is_node_ready():
			node.call(&"hmu_attach")
		if not _hmu_ok.has(what):
			_hmu_ok[what] = true
			_log("%s: shared unlocks add-on installed" % what)
	else:
		_err("could not extend %s - the DKS-501 is missing there" % what)


func _hook_heists() -> void:
	var heists := get_node_or_null(^"/root/Heists")
	if heists == null or _heists_script == null:
		_err("UPGRADES: Heists not found or unlocks_heists.gd missing - no DKS-501 unlock")
		return
	_install_hmu(heists, _game_heists, _heists_script, "UPGRADES")
	if heists.has_method(&"hood_mod_unlocks"):
		_log("UPGRADES: DKS-501 unlock listed (MILITARY, after the Rifle, $%d)" % PERK_PRICE)


func _hook_tree() -> void:
	if not is_inside_tree():
		return
	if not get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.connect(_on_node_added)
		for npc in get_tree().get_nodes_in_group(Npc.GROUP):
			_on_node_added(npc)
		for tree_view in get_tree().root.find_children("*", "Control", true, false):
			_on_node_added(tree_view)


func _on_node_added(node: Node) -> void:
	var s = node.get_script()
	if s == null:
		return
	if s == _npc_script and _dealer_script != null:
		if StringName(node.get("archetype")) == DEALER:
			_install_hmu(node, _npc_script, _dealer_script, "black market dealer")
	elif s == _game_perk_view and _perk_view_script != null:
		_install_hmu(node, _game_perk_view, _perk_view_script, "planner's UPGRADES tree")
		if node.has_method(&"refresh") and node.is_node_ready():
			node.call(&"refresh")


# ---- ICONS ------------------------------------------------------------------------

func _render_icons() -> void:
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	if _template != null:
		# raw model: barrel along -Z, up +Y. v0.17: turned so the barrel points -X (left, like the game's
		# guns) and the left side of the gun faces the camera, centred on the gun, then tilted muzzle down.
		var turn := Basis(Vector3.UP, deg_to_rad(90.0))
		var gun := _template.duplicate() as Node3D
		gun.transform = Transform3D(turn, -(turn * ((RAW_MIN + RAW_MAX) * 0.5)))
		var pivot := Node3D.new()
		pivot.rotation_degrees = Vector3(0.0, 0.0, ICON_ANGLE_DEG)
		pivot.add_child(gun)
		var size := RAW_MAX - RAW_MIN
		var tex := await _shoot(pivot, _span(size.z, size.y, ICON_ANGLE_DEG), size.z)
		if tex != null:
			_icon = _styled(tex, false)
			if _item != null:
				_item.set("icon", _icon)
			_log("icon: rendered the DKS-501 (%d px)" % ICON_PX)
		else:
			_err("icon: the DKS-501 did not render - keeping the rifle's icon")
	if _ammo_template != null:
		var group := Node3D.new()
		for i in AMMO_ICON_ROUNDS:
			var round_node := _ammo_template.duplicate() as Node3D
			var x := (float(i) - float(AMMO_ICON_ROUNDS - 1) * 0.5) * AMMO_ICON_GAP
			round_node.position = Vector3(x, -ROUND_LENGTH * 0.5, 0.0)
			group.add_child(round_node)
		var pivot := Node3D.new()
		pivot.rotation_degrees = Vector3(0.0, 0.0, AMMO_ICON_ANGLE_DEG)
		pivot.add_child(group)
		var width := float(AMMO_ICON_ROUNDS - 1) * AMMO_ICON_GAP + ROUND_DIAMETER
		var tex := await _shoot(pivot, _span(ROUND_LENGTH, width, -AMMO_ICON_ANGLE_DEG), ROUND_LENGTH)
		if tex != null:
			_ammo_icon = _styled(tex, true)
			if _ammo != null:
				_ammo.set("icon", _ammo_icon)
			_log("icon: rendered the .338 rounds (%d px)" % ICON_PX)
		else:
			_err("icon: the .338 rounds did not render - keeping the rifle rounds' icon")


func _span(length: float, height: float, deg: float) -> float:
	var a := absf(deg_to_rad(deg))
	return maxf(length * cos(a) + height * sin(a), length * sin(a) + height * cos(a))

# v0.17: the icons are drawn like the game's own (guns/icon_style.gd, shared with the other guns).
func _styled(tex: Texture2D, ammo: bool) -> Texture2D:
	if tex == null:
		return tex
	var path := String(get_script().resource_path).get_base_dir().get_base_dir().path_join("icon_style.gd")
	if not FileAccess.file_exists(path) and not ResourceLoader.exists(path):
		return tex
	var style := load(path) as Script
	if style == null:
		return tex
	var out: Variant = style.call(&"styled", tex, ammo)
	return out as Texture2D if out is Texture2D else tex


func _shoot(subject: Node3D, span: float, depth: float) -> Texture2D:
	var vp := SubViewport.new()
	vp.name = "SniperIconStudio"
	vp.size = Vector2i(ICON_PX, ICON_PX)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.57, 0.6)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.8, 0.82)
	env.ambient_light_energy = 0.9 * ICON_LIGHT
	env.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	vp.add_child(world_env)
	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-40.0, -25.0, 0.0)
	key_light.light_energy = 1.4 * ICON_LIGHT
	vp.add_child(key_light)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-10.0, 150.0, 0.0)
	fill.light_energy = 0.5 * ICON_LIGHT
	vp.add_child(fill)
	vp.add_child(subject)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = span * ICON_MARGIN
	cam.near = depth * 0.05
	cam.far = depth * 6.0
	cam.position = Vector3(0.0, 0.0, depth * 2.0)
	vp.add_child(cam)
	cam.current = true
	add_child(vp)
	for i in 3:
		await RenderingServer.frame_post_draw
	if not is_instance_valid(vp):
		return null
	var img := vp.get_texture().get_image()
	vp.queue_free()
	if img == null or img.is_empty() or not _has_pixels(img):
		return null
	return ImageTexture.create_from_image(img)


func _has_pixels(img: Image) -> bool:
	for y in range(0, img.get_height(), 4):
		for x in range(0, img.get_width(), 4):
			if img.get_pixel(x, y).a > 0.5:
				return true
	return false


# ---- MODEL --------------------------------------------------------------------------

func _load_model(mod: Dictionary, glb: String) -> Node3D:
	for dir in _mod_dirs(mod):
		var file := dir.path_join(glb)
		if not FileAccess.file_exists(file):
			continue
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		var err := doc.append_from_buffer(FileAccess.get_file_as_bytes(file), dir, state)
		if err != OK:
			_err("glb parse failed (%d) at %s" % [err, file])
			continue
		var scene := doc.generate_scene(state) as Node3D
		if scene == null:
			_err("glb produced no scene: " + file)
			continue
		for mi in scene.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		scene.name = glb.get_basename()
		_log("model loaded from: " + file)
		return scene
	_err("%s not found next to main.gd - the game's look is used instead" % glb)
	return null


func _build_ammo_scene() -> PackedScene:
	if _ammo_template == null:
		return null
	var model := _ammo_template.duplicate() as Node3D
	var root := Node3D.new()
	root.name = "Ammo308"
	model.name = "Model"
	model.scale = Vector3.ONE * AMMO_WORLD_SCALE
	root.add_child(model)
	_own_all(root, root)
	var packed := PackedScene.new()
	var err := packed.pack(root)
	root.free()
	if err != OK:
		_err(".338 scene pack failed (%d)" % err)
		return null
	return packed


func _build_held_scene() -> PackedScene:
	if _template == null:
		return null
	var root := Node3D.new()
	root.name = "DKS501"
	root.set_meta(&"ga_held", {"clips": String(get_script().resource_path).get_base_dir().path_join("sniper_clips.json"), "mag": ["sniper_magazine", "sniper_bullet"], "secs": 2.1, "bolt_at": HAND_START})   # v0.29.0
	if _held_script != null:
		root.set_script(_held_script)
	var model := _template.duplicate() as Node3D
	model.name = "Model"
	var s := HELD_BODY_LENGTH / (RAW_BUTT_Z - RAW_BODY_MUZZLE_Z)
	var basis := Basis(Vector3.UP, PI).scaled(Vector3.ONE * s)       # turn around: barrel to +Z
	var origin := HELD_MUZZLE - basis * Vector3(0.0, RAW_BORE_Y, RAW_BODY_MUZZLE_Z) + HELD_EXTRA_OFFSET
	model.transform = Transform3D(basis, origin)
	root.add_child(model)
	var muzzle := Marker3D.new()
	muzzle.name = "Muzzle"
	muzzle.position = model.transform * Vector3(0.0, RAW_BORE_Y, RAW_MUZZLE_Z)
	root.add_child(muzzle)
	_own_all(root, root)
	var packed := PackedScene.new()
	var err := packed.pack(root)
	root.free()
	if err != OK:
		_err("DKS-501 scene pack failed (%d)" % err)
		return null
	return packed


func _own_all(node: Node, owner_node: Node) -> void:
	for c in node.get_children():
		c.owner = owner_node
		_own_all(c, owner_node)


# ---- FIRST PERSON ---------------------------------------------------------------------
# The player only animates its own three gun views, so this mod shows and animates the DKS-501 view:
# it is equipped while the DKS-501 is drawn, fires when its magazine goes down and reloads when the
# player starts a reload.

func _ensure_view() -> void:
	if _view_script == null or _item == null:
		return
	var p := _local_player()
	if p == null:
		return
	if _view_player == p and _view != null and is_instance_valid(_view):
		return
	var old = p.get_meta(VIEW_META) if p.has_meta(VIEW_META) else null
	if old != null and is_instance_valid(old):
		_view = old
		_view_player = p
		return
	_view = _create_view(p)
	_view_player = p if _view != null else null


# Its own first-person reload and draw (Gun Attachments 0.26.0, guns/own_clips.gd): the left hand changes
# the magazine, which goes with it. Without them (a copy outside Gun Attachments) the game's play.
var _own: Script = null
var _mag_follow := {}
var _hand := {}                         # v1.4: the bolt worked by hand, see own_clips.gd bolt_layer
var _hand_at := 0.0
var _hand_show := 0.0

func _own_clips(view: Node3D) -> void:
	var dir := String(get_script().resource_path).get_base_dir()
	var shared := dir.get_base_dir().path_join("own_clips.gd")
	if _own == null and (FileAccess.file_exists(shared) or ResourceLoader.exists(shared)):
		_own = load(shared) as Script
	if _own == null:
		return
	var data: Dictionary = _own.call(&"install", view, dir.path_join("sniper_clips.json"), "DKS-501", _fp_model, _log, _err)
	_mag_follow = _own.call(&"follow", view, _fp_model, ["sniper_magazine", "sniper_bullet"], data)
	_hand = _own.call(&"bolt_layer", view, _fp_model, data)
	_log("first person: the bolt is worked by hand after a shot" if not _hand.is_empty() else "first person: the bolt can't be worked by hand here - the gun is rolled instead")


func _create_view(p: Node) -> Node3D:
	var rifle_view := p.get("rifle_view") as Node3D
	if rifle_view == null or not is_instance_valid(rifle_view) or rifle_view.get_parent() == null:
		return null
	var packed := load(RIFLE_FP_SCENE) as PackedScene
	if packed == null:
		_err("first person: %s not found" % RIFLE_FP_SCENE)
		return null
	var view := packed.instantiate() as Node3D
	view.set_script(_view_script)
	if not view.has_method(&"play_fire"):
		_err("first person: %s did not load" % VIEW_SCRIPT)
		view.free()
		return null
	view.name = "SniperRifleView"
	view.set("flash_scale", 1.6)
	view.set("sway_amount", 0.1)
	view.set("sway_return", 15.0)
	var rest_pos = rifle_view.get("_rest_position")
	var rest_rot = rifle_view.get("_rest_rotation")
	view.position = rest_pos if rest_pos is Vector3 else rifle_view.position
	view.rotation = rest_rot if rest_rot is Vector3 else rifle_view.rotation
	_rest_pos0 = view.position
	_rest_rot0 = view.rotation
	if _line == null:
		var sl := String(get_script().resource_path).get_base_dir().get_base_dir().path_join("sight_line.gd")
		if ResourceLoader.exists(sl):
			_line = (load(sl) as Script).new()
			process_priority = 50                   # after the game's views and their arms
	if _line != null:
		_line.call(&"reset")
	_fp_model = null
	_bolt_t = -1.0
	rifle_view.get_parent().add_child(view)
	_mag_follow = {}
	_hand = {}
	if _template != null and _fit_fp(view):
		_own_clips(view)
	p.set_meta(VIEW_META, view)
	_last_rounds = _rounds_in(p)
	_was_reloading = false
	return view


# Returns true while the DKS-501 is drawn.
func _drive_view(delta: float) -> bool:
	var p := _view_player
	var view := _view
	var id := StringName(p.get("held_item_id"))
	var on := id == GUN_ID and not (p.has_method(&"is_playing_billiards") and bool(p.call(&"is_playing_billiards")))
	var equipped := bool(view.call(&"is_equipped"))
	if on and not equipped:
		var rifle_view = p.get("rifle_view")
		if rifle_view != null and is_instance_valid(rifle_view) and rifle_view.has_method(&"skin_tone"):
			view.call(&"set_skin_tone", rifle_view.call(&"skin_tone"))
		view.call(&"set_equipped", true)
		_last_rounds = _rounds_in(p)
		_bolt_t = -1.0
	elif not on and equipped:
		view.call(&"set_equipped", false)
	if not on:
		_was_reloading = false
		_aim_t = 0.0
		_bolt_t = -1.0
		_work_bolt(0.0, 0.0)
		if _own != null:
			_own.call(&"tick", _mag_follow, view)      # put away halfway through a reload: the magazine goes home
		return false
	var vel = p.get("velocity")
	view.call(&"set_moving", vel is Vector3 and Vector2(vel.x, vel.z).length() > 0.45)
	var hand = p.get("hand")
	var aiming: bool = hand != null and is_instance_valid(hand) and bool(hand.get("_aiming"))
	view.call(&"set_aiming", aiming)
	var aim_t := float(hand.call(&"aim_blend")) if hand != null and is_instance_valid(hand) and hand.has_method(&"aim_blend") else (1.0 if aiming else 0.0)
	if _line != null:
		aim_t = float(_line.call(&"weight", view, aim_t))      # how far the arms are
	_aim_t = aim_t
	var rounds := _rounds_in(p)
	if rounds < _last_rounds:
		view.call(&"play_fire")
		_on_fired(p)
	_last_rounds = rounds
	if _bolt_t >= 0.0:
		_bolt_t += delta
		if _bolt_t > (BOLT_START + BOLT_LENGTH if _hand.is_empty() else HAND_START + float(_hand.length)):
			_bolt_t = -1.0
	_tick_sight(view, aim_t, delta)
	_tick_scope(p, view, aiming, aim_t)
	var reloading := p.has_method(&"is_reloading") and bool(p.call(&"is_reloading"))
	if reloading and not _was_reloading:
		_bolt_t = -1.0
		if not (bool(view.call(&"is_busy")) and StringName(view.get("_oneshot")) == &"reload"):
			view.call(&"play_reload")
		_was_empty = rounds <= 0
	elif _was_reloading and not reloading and _was_empty and rounds > 0 and not _hand.is_empty() and aim_t < 0.5:
		_was_empty = false              # v0.37.0: shot empty: the first round still has to go in, so the bolt is worked once more
		_bolt_t = 0.0
		if _held_script != null and not _body_holds_it(p) and p is Node3D:
			_held_script.call(&"bolt_sounds", p as Node3D, HAND_START + HAND_OPEN * float(_hand.length), HAND_START + HAND_CLOSE * float(_hand.length))
	_was_reloading = reloading
	if _own != null:
		_own.call(&"tick", _mag_follow, view)
	_work_bolt(delta, 1.0 - aim_t)
	return true


# A shot of ours: the heavier camera kick, the boom and the bolt's clicks (unless our body in the
# world plays them: third person), and the bolt to work.
func _on_fired(p: Node) -> void:
	_bolt_t = 0.0
	var head = p.get("head")
	if HEAVY_KICK and head != null and is_instance_valid(head) and head.has_method(&"add_attack_kick"):
		head.call(&"add_attack_kick", true, true)
	if _held_script != null and not _body_holds_it(p) and p is Node3D:
		if _hand.is_empty():
			_held_script.call(&"shot_sounds", p as Node3D)
		else:
			_held_script.call(&"shot_sounds", p as Node3D, HAND_START + HAND_OPEN * float(_hand.length), HAND_START + HAND_CLOSE * float(_hand.length))


func _body_holds_it(p: Node) -> bool:
	var character = p.get("character")
	if character == null or not is_instance_valid(character):
		return false
	var anchor = character.get("hand_anchor")
	if anchor == null or not is_instance_valid(anchor):
		return false
	for c: Node in (anchor as Node).get_children():
		if c.has_method(&"is_sniper_held"):
			return true
	return false


func _rounds_in(p: Node) -> int:
	if p == null or not p.has_method(&"magazine_rounds"):
		return 0
	return int(p.call(&"magazine_rounds", GUN_ID))


# ---- SIGHT AND BOLT ---------------------------------------------------------------------
# The view's rest pose: lined up with the scope as you aim in (measured once, like the AR-15's EOTech),
# plus the bolt being worked after a shot.

func _tick_sight(view: Node3D, aim_t: float, delta: float) -> void:
	var xf := Transform3D(Basis.from_euler(_rest_rot0), _rest_pos0)
	if ALIGN_SIGHT and _fp_model != null and is_instance_valid(_fp_model) and _line != null:
		var known: bool = _line.fix != null
		xf = _line.call(&"pose", view, _fp_model, SIGHT_REAR, SIGHT_FRONT, _rest_pos0, _rest_rot0, aim_t, delta,
			{"raise": SIGHT_RAISE, "max_deg": MAX_SIGHT_FIX_DEG, "max_m": MAX_SIGHT_FIX_M})
		if not known and _line.fix != null:
			if not _line.fix:
				_err("sight: %s - keeping the rifle's aim pose" % _line.error)
			else:
				_log("sight: lined up the scope (turned %.2f deg, moved %.3f m)" % [_line.turn_deg, _line.moved])
	var pos := xf.origin
	var rot := xf.basis.get_euler()
	var b := _bolt_amount()
	if b > 0.0:
		pos += BOLT_PULL * b
		rot.z -= deg_to_rad(BOLT_ROLL_DEG) * b       # roll right
	if _line != null:
		_line.call(&"put", view, Transform3D(Basis.from_euler(rot), pos))


# v1.4: the right hand on the bolt. free: 1 from the hip, 0 aimed in (the gun is hidden behind the scope picture
# there, and the arms are the game's again on the way). delta 0: put away, all back at once.
func _work_bolt(delta: float, free: float) -> void:
	if _hand.is_empty():
		return
	var on := _bolt_t >= HAND_START
	if on:
		_hand_at = (_bolt_t - HAND_START) / float(_hand.length)
	var was := _hand_show
	_hand_show = move_toward(_hand_show, 1.0 if on else 0.0, delta / HAND_FADE) if delta > 0.0 else 0.0
	if _hand_show > 0.0 or was > 0.0:
		_own.call(&"pose_bolt", _hand, _hand_at, _hand_show * clampf(free, 0.0, 1.0))


# 0..1..0 while the bolt is worked: out, a short hold, back in.
func _bolt_amount() -> float:
	if _bolt_t < BOLT_START or not _hand.is_empty():
		return 0.0
	var t := clampf((_bolt_t - BOLT_START) / BOLT_LENGTH, 0.0, 1.0)
	if t < 0.3:
		return smoothstep(0.0, 1.0, t / 0.3)
	if t < 0.6:
		return 1.0
	return 1.0 - smoothstep(0.0, 1.0, (t - 0.6) / 0.4)


# ---- SCOPE --------------------------------------------------------------------------------
# Aimed in (SCOPE_FROM), first person: the gun and arms are hidden and the scope picture (black round
# it, a cross-hair with dots) is drawn on the camera; the camera zooms to _aim_zoom() x and turning
# is slowed by as much.

func _tick_scope(p: Node, view: Node3D, aiming: bool, aim_t: float) -> void:
	var cam := view.get_parent() as Camera3D
	var scoped := aim_t >= SCOPE_FROM and cam != null and cam.current
	_show_model(not scoped)
	if scoped:
		_show_overlay(cam, clampf((aim_t - SCOPE_FROM) / (1.0 - SCOPE_FROM), 0.0, 1.0))
	else:
		_hide_overlay()
	var slow := 1.0
	if SLOW_TURN and scoped and aiming and _gameplay_focus() \
			and not (p.has_method(&"is_in_vehicle") and bool(p.call(&"is_in_vehicle"))):
		slow = clampf(1.0 / _aim_zoom(), 0.1, 1.0)
	_slow_look(p as Node3D, slow)


func _show_model(on: bool) -> void:
	if on:
		if _hidden_model != null and is_instance_valid(_hidden_model):
			_hidden_model.visible = true
		_hidden_model = null
		return
	if _hidden_model != null or _view == null or not is_instance_valid(_view):
		return
	var m: Variant = _view.get(&"_model")
	if m is Node3D and is_instance_valid(m):
		_hidden_model = m as Node3D
		_hidden_model.visible = false


func _show_overlay(cam: Camera3D, settle := 1.0) -> void:
	if _overlay == null or not is_instance_valid(_overlay) or _overlay.get_parent() != cam:
		_hide_overlay(true)
		_overlay = MeshInstance3D.new()
		_overlay.name = "SniperScope"
		_overlay.mesh = QuadMesh.new()
		_overlay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_overlay.extra_cull_margin = 16.0
		if _overlay_mat == null:
			_overlay_mat = (load(SCOPE_LOOK) as GDScript).call(&"scope")
		_overlay.material_override = _overlay_mat
		_overlay.position = Vector3(0.0, 0.0, -OVERLAY_DIST)
		cam.add_child(_overlay)
	_overlay_mat.set_shader_parameter(&"radius", SCOPE_RADIUS)
	_overlay_mat.set_shader_parameter(&"settle", settle)
	_overlay.visible = true


func _hide_overlay(free_it := false) -> void:
	if _overlay != null and is_instance_valid(_overlay):
		if free_it:
			_overlay.queue_free()
			_overlay = null
		else:
			_overlay.visible = false
	elif free_it:
		_overlay = null


# Turning while scoped: what the mouse (or pad) turned since last frame, x slow (as gun_attachments does).
func _slow_look(me: Node3D, slow: float) -> void:
	if me == null or not ("_pitch" in me):
		_look_last = Vector2.INF
		return
	var now := Vector2(me.rotation.y, float(me.get(&"_pitch")))
	if slow < 0.999 and _look_last.is_finite():
		var yaw := _look_last.x + angle_difference(_look_last.x, now.x) * slow
		var pitch := _look_last.y + (now.y - _look_last.y) * slow
		me.rotation.y = yaw
		me.set(&"_pitch", pitch)
		if me.has_method(&"_apply_look_pivot"):
			me.call(&"_apply_look_pivot")
		now = Vector2(yaw, pitch)
	_look_last = now


func _gameplay_focus() -> bool:
	if not is_inside_tree():
		return false                    # the one on the gun range (range_hands.gd)
	var ui := get_tree().root.get_node_or_null(^"UIManager")
	return ui == null or not ui.has_method(&"gameplay_has_focus") or bool(ui.call(&"gameplay_has_focus"))


# Just before the frame is drawn (the hand sets the camera's fov every frame): the zoom while aimed,
# and the scope picture sized to fill the screen.
func _late_frame() -> void:
	if _view == null or not is_instance_valid(_view) or not bool(_view.call(&"is_equipped")):
		return
	var cam := _view.get_parent() as Camera3D
	if cam == null or not cam.current or _aim_t <= 0.001:
		return
	var hip := cam.fov
	var cfg := get_tree().root.get_node_or_null(^"GameConfig")
	if cfg != null and "field_of_view" in cfg:
		hip = float(cfg.get(&"field_of_view")) * ViewFocus.fov_scale
	var zoom := lerpf(1.0, _aim_zoom(), clampf(_aim_t, 0.0, 1.0))
	cam.fov = clampf(rad_to_deg(2.0 * atan(tan(deg_to_rad(hip) * 0.5) / zoom)), 2.0, 170.0)
	if _overlay != null and is_instance_valid(_overlay) and _overlay.visible:
		var size := cam.get_viewport().get_visible_rect().size
		var aspect := size.x / maxf(size.y, 1.0)
		var dist := clampf(maxf(OVERLAY_DIST, cam.near * 4.0), 0.05, cam.far * 0.5)
		_overlay.position = Vector3(0.0, 0.0, -dist)
		var h := 2.0 * dist * tan(deg_to_rad(cam.fov) * 0.5)
		(_overlay.mesh as QuadMesh).size = Vector2(h * aspect * 1.02, h * 1.02)
		_overlay_mat.set_shader_parameter(&"aspect", aspect)


func _toggle_zoom() -> void:
	if AIM_ZOOMS.is_empty():
		return
	if _view == null or not is_instance_valid(_view) or not bool(_view.call(&"is_equipped")):
		return
	if not _gameplay_focus():
		return
	_zoom_index = (_zoom_index + 1) % AIM_ZOOMS.size()
	var text := "DKS-501 scope: %sx" % str(_aim_zoom())
	var ui := get_tree().root.get_node_or_null(^"UIManager")
	if ui != null and ui.has_method(&"toast"):
		ui.call(&"toast", text)
	else:
		_log(text)


func _aim_zoom() -> float:
	if AIM_ZOOMS.is_empty():
		return 1.0
	return float(AIM_ZOOMS[clampi(_zoom_index, 0, AIM_ZOOMS.size() - 1)])

# Fits the DKS-501 onto the rifle arms' gun bone, like the AR-15 mod: butt to RAW_BODY_MUZZLE_Z the same
# length as the stock rifle, same bore line and stock end; the long barrel sticks out in front. Works in
# the bone's own space, so it follows every animation. Leaves the stock rifle showing if anything is missing.
func _fit_fp(view: Node3D) -> bool:
	var skel := view.call(&"gun_skeleton") as Skeleton3D
	var model_root := view.get("_model") as Node3D
	if skel == null or model_root == null:
		_err("first person: no gun bone in the rifle arms - showing the stock rifle")
		return false
	var bone := skel.find_bone(GUN_BONE)
	if bone < 0:
		_err("first person: no %s bone in the rifle arms - showing the stock rifle" % GUN_BONE)
		return false
	var bone_inv := (skel.global_transform * skel.get_bone_global_pose(bone)).affine_inverse()
	var box := AABB()
	var have := false
	var stock_parts: Array[MeshInstance3D] = []
	for node in model_root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null or String(mi.name).to_lower().contains("arm"):
			continue
		stock_parts.append(mi)
		var to_bone: Transform3D
		var found := false
		if mi.skin != null:
			for i in mi.skin.get_bind_count():
				if mi.skin.get_bind_bone(i) == bone or String(mi.skin.get_bind_name(i)) == GUN_BONE:
					to_bone = mi.skin.get_bind_pose(i)
					found = true
					break
		else:
			to_bone = bone_inv * mi.global_transform
			found = true
		if not found:
			continue
		var a := mi.mesh.get_aabb()
		for i in 8:
			var pt := to_bone * a.get_endpoint(i)
			if have:
				box = box.expand(pt)
			else:
				box = AABB(pt, Vector3.ZERO)
				have = true
	var marker := view.call(&"_muzzle") as Node3D
	if not have or marker == null:
		_err("first person: could not measure the stock rifle - showing it instead")
		return false
	var muzzle: Vector3 = marker.position if marker.get_parent() is BoneAttachment3D else bone_inv * marker.global_position
	var size := box.size
	var center := box.get_center()
	var long_i := box.get_longest_axis_index()
	var rifle_len := size[long_i]
	if rifle_len < 0.0001:
		_err("first person: the stock rifle has no size - showing it instead")
		return false
	var others: Array[int] = []
	for i in 3:
		if i != long_i:
			others.append(i)
	var up_i: int = others[0] if size[others[0]] >= size[others[1]] else others[1]
	var fwd_sign := 1.0 if muzzle[long_i] >= center[long_i] else -1.0
	var up_sign := 1.0 if muzzle[up_i] >= center[up_i] else -1.0
	var fwd := Vector3.ZERO
	fwd[long_i] = fwd_sign
	var up := Vector3.ZERO
	up[up_i] = up_sign
	var right := up.cross(-fwd)
	var s := rifle_len / (RAW_BUTT_Z - RAW_BODY_MUZZLE_Z) * FP_SCALE_MULT
	var basis := Basis(right, up, -fwd).scaled(Vector3.ONE * s)
	var target := muzzle
	target[long_i] = center[long_i] - fwd_sign * rifle_len * 0.5
	var origin := target - basis * Vector3(0.0, RAW_BORE_Y, RAW_BUTT_Z)
	origin += (right * FP_OFFSET.x + up * FP_OFFSET.y + fwd * FP_OFFSET.z) * rifle_len
	var mount := BoneAttachment3D.new()
	mount.name = "SniperRifleMount"
	skel.add_child(mount)
	mount.bone_name = GUN_BONE
	var model := _template.duplicate() as Node3D
	model.transform = Transform3D(basis, origin)
	mount.add_child(model)
	_fp_model = model
	for mi in stock_parts:
		mi.visible = false
	if marker.get_parent() is BoneAttachment3D:
		marker.position = model.transform * Vector3(0.0, RAW_BORE_Y, RAW_MUZZLE_Z)   # flash at the muzzle
	_log("first person: fitted to the rifle (length %.3f, axis %d%s, up %d%s, scale %.4f)" % [
		rifle_len, long_i, "+" if fwd_sign > 0.0 else "-", up_i, "+" if up_sign > 0.0 else "-", s])
	return true


# ---- ZOOM KEY HINT (as the AR-15 mod's) ------------------------------------------------------

func _tick_zoom_hint(delta: float) -> void:
	var held := ZOOM_HINT and AIM_ZOOMS.size() > 1 and _view != null and is_instance_valid(_view) \
			and bool(_view.call(&"is_equipped"))
	if not held:
		_drop_zoom_hint()
		_hint_scan_t = 0.0
		_hint_misses = 0
		return
	if _shoot_ok():
		_hint_scan_t = 0.0
		_hint_misses = 0
	else:
		_shoot_label = null
		_hint_scan_t -= delta
		if _hint_scan_t <= 0.0:
			# Searching the UI is costly: quick at first, then every 2 s (the game's hints may be off).
			_hint_scan_t = 0.25 if _hint_misses < 8 else 2.0
			_shoot_label = _find_shoot_label()
			_hint_misses = 0 if _shoot_label != null else _hint_misses + 1
	var row := _shoot_row()
	if row != null:
		_hint_missing_t = 0.0
		_free_hint_layer()
		_place_hint_row(row)
	else:
		_free_hint_row()
		_hint_missing_t += delta
		if _hint_missing_t >= 1.0:
			_show_hint_fallback()
	_sync_hint_text()


func _zoom_hint_text() -> String:
	var next := float(AIM_ZOOMS[(_zoom_index + 1) % AIM_ZOOMS.size()])
	return "Zoom in" if next > _aim_zoom() else "Zoom out"


func _is_shoot_text(text: String) -> bool:
	var t := text.strip_edges().to_lower()
	for word in SHOOT_HINT_WORDS:
		if t == String(word):
			return true
	return false


func _shoot_ok() -> bool:
	return _shoot_label != null and is_instance_valid(_shoot_label) and _shoot_label.is_inside_tree() \
			and not _shoot_label.is_queued_for_deletion() and _is_shoot_text(_shoot_label.text)


func _find_shoot_label() -> Label:
	var places: Array[Node] = []
	for box in get_tree().get_nodes_in_group(&"input_hints_box"):
		places.append(box)
	var ui := get_tree().root.get_node_or_null(^"Boot/UILayer")
	if ui != null:
		places.append(ui)
	var mine: Label = _hint_label if is_instance_valid(_hint_label) else null
	for place in places:
		for node in place.find_children("*", "Label", true, false):
			var label := node as Label
			if label != null and label != mine and label.is_visible_in_tree() and _is_shoot_text(label.text):
				return label
	return null


func _shoot_row() -> Control:
	if not _shoot_ok():
		return null
	var node: Node = _shoot_label
	for _i in 5:
		var parent := node.get_parent()
		if parent == null:
			return null
		if parent is VBoxContainer and node is Control:
			return node as Control
		node = parent
	return null


func _place_hint_row(row: Control) -> void:
	var box := row.get_parent()
	if _hint_row != null and (not is_instance_valid(_hint_row) or _hint_row.is_queued_for_deletion() \
			or _hint_row.get_parent() != box):
		_free_hint_row()
	if _hint_row == null:
		var chip := _make_hint_chip()
		var line := HBoxContainer.new()
		line.name = "SniperZoomHint"
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if row is BoxContainer:
			line.alignment = (row as BoxContainer).alignment
		line.add_child(chip)
		box.add_child(line)
		_hint_row = line
	var r := row.get_index()
	var mine := _hint_row.get_index()
	if mine != r - 1:
		box.move_child(_hint_row, r - 1 if mine < r else r)
	_hint_row.visible = row.visible


func _show_hint_fallback() -> void:
	if _hint_layer == null or not is_instance_valid(_hint_layer):
		if not _hint_warned:
			_hint_warned = true
			_log("zoom hint: the game's Shoot hint wasn't found, so it is drawn at the bottom left")
		_hint_layer = CanvasLayer.new()
		_hint_layer.name = "SniperZoomHintLayer"
		_hint_layer.layer = 5
		add_child(_hint_layer)
		var anchor := Control.new()
		anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
		anchor.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		anchor.offset_left = ZOOM_HINT_FALLBACK_POS.x
		anchor.offset_right = ZOOM_HINT_FALLBACK_POS.x
		anchor.offset_top = -ZOOM_HINT_FALLBACK_POS.y
		anchor.offset_bottom = -ZOOM_HINT_FALLBACK_POS.y
		_hint_layer.add_child(anchor)
		anchor.add_child(_make_hint_chip())
	var ui := get_tree().root.get_node_or_null(^"UIManager")
	var on := true
	if ui != null and ui.has_method(&"is_hud_visible"):
		on = bool(ui.call(&"is_hud_visible"))
	if on and ui != null and ui.has_method(&"gameplay_has_focus"):
		on = bool(ui.call(&"gameplay_has_focus"))
	_hint_layer.visible = on and _hidden_model == null      # not over the scope picture


func _make_hint_chip() -> Control:
	var text := _zoom_hint_text()
	var key := OS.get_keycode_string(ZOOM_KEY)
	var chip: Control = null
	var path := "res://scripts/ui/input_hints.gd"
	if ResourceLoader.exists(path):
		var hints := load(path) as Script
		if hints != null and _script_has_method(hints, "make_chip"):
			chip = hints.call(&"make_chip", key, text) as Control
	if chip == null:
		chip = _plain_chip(key, text)
	_hint_label = null
	for node in chip.find_children("*", "Label", true, false):
		if (node as Label).text == text:
			_hint_label = node as Label
	return chip


func _plain_chip(key: String, text: String) -> Control:
	var chip := PanelContainer.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.05, 0.06, 0.55)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 6
	sb.content_margin_right = 10
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	chip.add_theme_stylebox_override("panel", sb)
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation", 8)
	chip.add_child(line)
	var cap := Label.new()
	cap.text = " %s " % key
	var cap_sb := StyleBoxFlat.new()
	cap_sb.bg_color = Color(0.2, 0.2, 0.23, 0.9)
	cap_sb.set_corner_radius_all(4)
	cap.add_theme_stylebox_override("normal", cap_sb)
	line.add_child(cap)
	var label := Label.new()
	label.text = text
	line.add_child(label)
	return chip


func _script_has_method(script: Script, method: String) -> bool:
	for m in script.get_script_method_list():
		if String(m.get("name", "")) == method:
			return true
	return false


func _sync_hint_text() -> void:
	if _hint_label != null and is_instance_valid(_hint_label):
		var text := _zoom_hint_text()
		if _hint_label.text != text:
			_hint_label.text = text


func _free_hint_row() -> void:
	if _hint_row != null and is_instance_valid(_hint_row):
		if _hint_row.get_parent() != null:
			_hint_row.get_parent().remove_child(_hint_row)
		_hint_row.queue_free()
	_hint_row = null


func _free_hint_layer() -> void:
	if _hint_layer != null and is_instance_valid(_hint_layer):
		_hint_layer.queue_free()
	_hint_layer = null


func _drop_zoom_hint() -> void:
	_free_hint_row()
	_free_hint_layer()
	_hint_label = null
	_hint_missing_t = 0.0


# ---- HELPERS ----------------------------------------------------------------------------

func _local_player() -> Node:
	if not is_inside_tree():
		return null
	for p in get_tree().get_nodes_in_group(&"player"):
		if is_instance_valid(p) and bool(p.get("is_local")):
			return p
	return null


func _load_own(file: String) -> Script:
	var own := String(get_script().resource_path).get_base_dir()
	if own == "":
		_err("cannot find this mod's folder to load " + file)
		return null
	var path := own.path_join(file)
	if not FileAccess.file_exists(path) and not ResourceLoader.exists(path):
		path = own.get_base_dir().get_base_dir().path_join(file)   # inside Gun Attachments: its shared copies
	var script := load(path) as Script
	if script == null or not script.can_instantiate():
		_err("%s did not load (see the game's log for the script error)" % path)
		return null
	return script


func _mod_dirs(mod: Dictionary) -> Array[String]:
	var dirs: Array[String] = []
	var own := String(get_script().resource_path).get_base_dir()
	if own != "":
		dirs.append(own)
	for key in ["path", "dir", "folder", "root", "source_path"]:
		if mod.has(key) and str(mod[key]) != "":
			dirs.append(str(mod[key]))
	# DECLARED in Gun Attachments' mod.json ("files"): reads HOOD\mods\<id>\ beside the game's .exe.
	dirs.append(OS.get_executable_path().get_base_dir().path_join("mods").path_join(str(mod.id)))
	return dirs


func _log(msg: String) -> void:
	if hood != null and hood.has_method(&"log_info"):
		hood.log_info(msg, _mod_id)
	print("[sniper_rifle] ", msg)


func _err(msg: String) -> void:
	if hood != null and hood.has_method(&"log_error"):
		hood.log_error(msg, _mod_id)
	print("[sniper_rifle] ERROR ", msg)
