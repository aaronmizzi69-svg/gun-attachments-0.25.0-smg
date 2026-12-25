extends Node
## AR-15 (v1.11) - a player gun with its own 5.56x45 NATO rounds, sold by the black market dealer.
## - Models (Sketchfab, CC-BY-4.0, see CREDITS.txt): ar15.glb, "AR-15" by IVA (EOTech sight,
##   magnifier, suppressor). ammo_556.glb, the 5.56x45 round taken out of "Weapon Bullet, Ammo,
##   Cartridge game low ploy" by coffee owl.
## - Adds the item "ar15" to ItemDB as a copy of the game's rifle (res://resources/items/rifle.tres)
##   with DAMAGE per bullet and FIRE_RATE_MULT x the fire rate. Every other stat is the rifle's.
##   It fires "ammo_556" (5.56x45 NATO), a copy of the rifle's rounds at AMMO_PRICE_MULT x the price.
##   The game's rifle and rifle rounds are not changed.
## - Unlock "AR-15" in the planner's UPGRADES tab (the HOOD gun path, after the Sawn-Off, PERK_PRICE from
##   the family bank). Until then the dealer shows the AR-15 and its rounds as LOCKED, like the game's own guns.
## - Sold by the black market dealer on the Guns tab, after the rifle rounds, at BUY_PRICE.
## - First person: the game's rifle arms and animations, holding the AR-15 instead of the rifle.
##   Other players (and third person) see the AR-15 in the hand with the rifle's long-gun pose.
##
## The game's perk list and shop stock lists are constants, so the AR-15's unlock and dealer stock
## are listed in the shared "hood_mod_unlocks" list (Engine meta), and three game nodes get the
## shared add-on scripts, keeping all their values: the Heists autoload (unlocks_heists.gd), the
## planner's UPGRADES tree (unlocks_tree.gd) and the black market dealer (unlocks_dealer.gd).
## Other mods ship the same files (gun_attachments does): whichever loads first installs them, and
## every mod's rows show up. v1.9 changed only this; the gun, zoom and hints are as in v1.8.
## v1.10 (gun_attachments v0.17): when gun_attachments has an optic on it (only the ACOG is allowed),
## our EOTech, magnifier, zoom, zoom hint and sight line-up stand down and that mod's take over.
## v1.11 (gun_attachments v0.26.0): its own first-person reload and draw (ar15_clips.json); the
## magazine moves with the hand (it used to stay in the gun).
## Works next to the colt_m4 mod (different item ids, no shared files).

const AR15_ID := &"ar15"
const AMMO_ID := &"ammo_556"
const RIFLE_ID := &"rifle"
const DEALER := &"blackmarket_vendor"
const MODEL_GLB := "ar15.glb"
const AMMO_GLB := "ammo_556.glb"
const HELD_SCRIPT := "ar15_held.gd"
const VIEW_SCRIPT := "ar15_view.gd"
const DEALER_SCRIPT := "unlocks_dealer.gd"   # shared add-ons ("hood_mod_unlocks"), same files in other mods
const HEISTS_SCRIPT := "unlocks_heists.gd"
const PERK_VIEW_SCRIPT := "unlocks_tree.gd"
const HMU_META := &"hood_mod_unlocks"
const GAME_HEISTS := "res://scripts/autoload/heists.gd"
const NPC_SCRIPT := "res://scripts/npc/npc.gd"
const GAME_PERK_VIEW := "res://scripts/ui/perk_tree_view.gd"
const RIFLE_FP_SCENE := "res://scenes/weapons/rifle_fp.tscn"

# ---- STATS (compared with the game's rifle) -------------------------------
const DAMAGE := 32.0                    # per bullet (rifle 24)
const FIRE_RATE_MULT := 1.1             # rifle attack_cooldown 0.09 s -> 0.0818 s (12.2 shots/s)
const BUY_PRICE := 2450                 # black market price. A buy_price is charged as is (no x1.3 markup)
const SELL_VALUE := 940                 # what it is worth when sold on (rifle 420)
const DISPLAY_NAME := "AR-15"
const DESCRIPTION := "Suppressed AR-15 with a toggleable holo sight. Full-auto. Fires faster and hits harder than the rifle. Uses 5.56x45 NATO rounds."

# ---- AMMO (compared with the game's rifle rounds) ---------------------------
const AMMO_PRICE_MULT := 1.3            # rifle rounds are $2 each -> 2.6, rounded to $3 a round
const AMMO_NAME := "5.56x45 NATO"
const AMMO_DESCRIPTION := "5.56x45mm NATO rounds for the AR-15."
const AMMO_WORLD_SCALE := 2.0           # the real round is 5.8 cm: shown at 2x when dropped, like the rifle rounds' box

# ---- UPGRADES TAB -----------------------------------------------------------
const PERK_ID := &"weapon_ar15"
const PERK_NAME := "AR-15"
const PERK_PRICE := 35000               # v0.17: HOOD path, 4th (family bank)
const PERK_AFTER := &"weapon_sawn_off"   # v0.17: after (and needs) the Sawn-Off
const PERK_COLUMN := &"hood"            # v0.17: Gun Attachments' HOOD column (in place of WEAPONS)
const PERK_BLURB := "Suppressed full-auto AR-15 and 5.56 rounds at the black market."

# ---- MODEL ------------------------------------------------------------------
# ar15.glb as loaded: barrel along -Z, up +Y, 22.6 units long (with the suppressor).
const RAW_BORE_Y := 0.768               # height of the barrel's centre line
const RAW_BUTT_Z := 8.35                # back of the stock
const RAW_BODY_MUZZLE_Z := -8.27        # front of the barrel, where the suppressor starts
const RAW_MUZZLE_Z := -14.27            # front of the suppressor
# In the hand (other players, third person, on the ground): the game's rifle (scenes/weapons/rifle.tscn)
# points +Z with its bore at y 0.088 and its muzzle at z +0.5, about 0.8 m long. The AR-15 without its
# suppressor is made the same 0.8 m and its barrel ends at the rifle's muzzle, so the grip sits where the
# rifle's does and the suppressor sticks out in front (1.09 m overall).
const HELD_BODY_LENGTH := 0.8
const HELD_MUZZLE := Vector3(0.0, 0.088, 0.5)
const HELD_EXTRA_OFFSET := Vector3.ZERO  # metres, x right, y up, z forward
# First person: the AR-15 is fitted to the stock rifle on the arms' gun bone when the view is built
# (same length without the suppressor, same bore line, same stock end). Nudge it here if needed:
const FP_SCALE_MULT := 1.0
const FP_OFFSET := Vector3.ZERO         # in rifle lengths (0.05 = 5%), x right, y up, z forward
const GUN_BONE := "Main"                # PistolViewmodel.GUN_BONE

const VIEW_META := &"ar15_view"

# ---- AIMING (first person) ----------------------------------------------------
# The model has an EOTech holo sight with a flip magnifier in front of it. The magnifier's lenses
# were what showed as a black circle when aiming. Now the sight glass is not drawn at all (fully clear,
# no tint), the magnifier is hidden while aiming, and the gun is lined up so you look through the EOTech.
const SEE_THROUGH_GLASS := true         # true = hide the glass panes completely (no tint at all)
const AIM_ZOOMS := [1.5, 2.5]           # magnifications while aiming; ZOOM_KEY cycles through them
const ZOOM_KEY := KEY_V                 # unbound in HOOD 0.14.38; works only with the AR-15 in hand
const ZOOM_HINT := true                 # key hint "[V] Zoom in / Zoom out" just above the game's Shoot hint
const SHOOT_HINT_WORDS := ["shoot", "fire", "use / fire"]   # how the zoom hint finds the game's Shoot hint
const ZOOM_HINT_FALLBACK_POS := Vector2(24.0, 130.0)   # px from the bottom-left, if no Shoot hint is found
const HIDE_MAGNIFIER_WHEN_AIMING := true
const ALIGN_SIGHT := true               # false = keep the stock rifle's aim pose
const SIGHT_REAR := Vector3(0.0, 2.196, -0.65)    # EOTech windows, ar15.glb units
const SIGHT_FRONT := Vector3(0.0, 2.196, -1.331)
const SCOPE_LOOK := "res://mods/gun_attachments/guns/scope_look.gd"   # the lit ring in the EOTech
const UNITS_PER_METRE := 25.0            # ar15.glb: how many of its units the real gun has to a metre
const SIGHT_RAISE := 0.0                # metres: + moves the sight up in your view when aimed
const MAX_SIGHT_FIX_DEG := 20.0         # larger corrections are refused (logged) as a safety check
const MAX_SIGHT_FIX_M := 0.25

# ---- SHOP / INVENTORY ICON --------------------------------------------------
# Rendered from ar15.glb when the game starts, so the shop and bag show the real AR-15 (with its
# own textures) instead of the rifle's icon. Side view, muzzle up to the right.
const ICON_PX := 128                    # the game shows icons at 48 px with sharp pixels
const ICON_ANGLE_DEG := 12.0            # v0.17: tilt, muzzle LEFT and a little down (the game's guns)
const ICON_MARGIN := 1.06               # 1.0 = the gun touches the icon's edges
const ICON_LIGHT := 1.3                 # raise if the icons look too dark
const AMMO_ICON_ROUNDS := 3             # rounds drawn in the 5.56 icon
const AMMO_ICON_GAP := 0.0135           # metres between them (a round is 9 mm wide)
const AMMO_ICON_ANGLE_DEG := -30.0      # lean, tips to the right
const ROUND_LENGTH := 0.058             # ammo_556.glb: 58 mm long, 9 mm wide
const ROUND_DIAMETER := 0.009

var hood
var _mod_id := ""
var _item: Resource = null
var _ammo: Resource = null
var _template: Node3D = null            # the loaded AR-15 glb, never in the tree
var _scene: PackedScene = null          # AR-15 world/hand scene
var _ammo_scene: PackedScene = null     # 5.56 round world scene
var _view_script: Script = null
var _dealer_script: Script = null
var _heists_script: Script = null
var _perk_view_script: Script = null
var _npc_script: Script = null
var _game_perk_view: Script = null
var _game_heists: Script = null
var _hmu_ok := {}
var _perk_columns: Array[Dictionary] = []
var _view: Node3D = null
var _view_player: Node = null
var _last_rounds := -1
var _was_reloading := false
var _check_t := 0.0
var _stats := {}
var _icon: Texture2D = null
var _fp_model: Node3D = null            # the AR-15 on the first-person gun bone
var _magnifier: Array[MeshInstance3D] = []
var _line: Variant = null               # guns/sight_line.gd (Gun Attachments 0.33.0): brings the sight to the middle of the screen
var _ga_optic_on := false               # v1.10: gun_attachments has an optic (the ACOG) on this AR-15
var _rest_pos0 := Vector3.ZERO
var _rest_rot0 := Vector3.ZERO
var _aim_t := 0.0                       # how far into aiming (0..1), from the hand
var _zoom_index := 0                    # which AIM_ZOOMS entry is in use
var _hip_fov := 0.0                     # the camera's field of view when not aiming
var _hint_row: Control = null           # our zoom hint row, inside the game's key-hint list
var _hint_label: Label = null
var _hint_layer: CanvasLayer = null     # used only if the game's Shoot hint can't be found
var _shoot_label: Label = null
var _hint_scan_t := 0.0
var _hint_misses := 0                   # UI looks in a row that found no Shoot hint (backs off)
var _hint_missing_t := 0.0
var _hint_warned := false
var _ammo_icon: Texture2D = null
var _ammo_template: Node3D = null       # the loaded 5.56 glb, never in the tree


func _mod_init(h, mod: Dictionary) -> void:
	hood = h
	_mod_id = str(mod.id)
	Engine.set_meta(&"ar15_mod", self)
	add_to_group(&"ar15_mod")
	_template = _load_model(mod, MODEL_GLB)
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
		ItemDB.database_loaded.connect(_register_items)   # ItemDB.reload() would drop the AR-15
	_register_unlocks()
	_hook_heists()
	_hook_tree()
	_render_icons.call_deferred()
	if not RenderingServer.frame_pre_draw.is_connected(_apply_zoom):
		RenderingServer.frame_pre_draw.connect(_apply_zoom)
	_log("AR-15 ready | damage %.1f, %.4f s between shots, $%d | 5.56 rounds $%d | unlock $%d | models %s/%s" % [
		float(_stats.get("damage", 0.0)), float(_stats.get("gap", 0.0)), BUY_PRICE,
		int(_ammo.get("buy_price")) if _ammo != null else 0, PERK_PRICE,
		"ok" if _template != null else "MISSING", "ok" if _ammo_scene != null else "MISSING"])


func _ready() -> void:
	_hook_tree()


func _exit_tree() -> void:
	_drop_zoom_hint()
	if RenderingServer.frame_pre_draw.is_connected(_apply_zoom):
		RenderingServer.frame_pre_draw.disconnect(_apply_zoom)
	if Engine.has_meta(&"ar15_mod") and Engine.get_meta(&"ar15_mod") == self:
		Engine.remove_meta(&"ar15_mod")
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
	if _view != null and is_instance_valid(_view) and _view_player != null and is_instance_valid(_view_player):
		_drive_view(delta)
	_tick_zoom_hint(delta)


# ---- PUBLIC API (also used by the add-on scripts) -------------------------------

func item() -> Resource:
	return _item


func ammo() -> Resource:
	return _ammo


## {damage, gap} of the AR-15.
func stats() -> Dictionary:
	return _stats.duplicate()


func dealer_items() -> Array[StringName]:
	return [AR15_ID, AMMO_ID]


func is_mod_item(id: StringName) -> bool:
	return id == AR15_ID or id == AMMO_ID


func perk_owned() -> bool:
	var heists := get_node_or_null(^"/root/Heists")
	if heists == null:
		return false
	var perks = heists.get("_perks")
	return perks is Dictionary and bool((perks as Dictionary).get(String(PERK_ID), false))


## The AR-15 and its rounds are LOCKED at the dealer until the AR-15 is unlocked in UPGRADES.
func item_locked(id: StringName) -> bool:
	return is_mod_item(id) and not perk_owned()


func perk_price() -> int:
	return PERK_PRICE


func perk_name() -> String:
	return PERK_NAME


func perk_previous() -> StringName:
	return PERK_AFTER


## The game's UPGRADES columns with the AR-15 added to WEAPONS after the Rifle.
func perk_columns() -> Array[Dictionary]:
	if _perk_columns.is_empty():
		var row := {"id": PERK_ID, "name": PERK_NAME, "item": AR15_ID, "price": PERK_PRICE, "blurb": PERK_BLURB}
		var placed := false
		for col: Dictionary in PerkCatalog.columns():
			var copy: Dictionary = col.duplicate(true)
			var perks: Array = copy.get("perks", [])
			for i in perks.size():
				if not placed and StringName((perks[i] as Dictionary).get("id", &"")) == PERK_AFTER:
					perks.insert(i + 1, row)
					placed = true
					break
			copy["perks"] = perks
			_perk_columns.append(copy)
		if not placed:
			_err("UPGRADES: the Rifle perk (%s) was not found - the AR-15 unlock is not shown" % PERK_AFTER)
	return _perk_columns


# ---- ITEMS ------------------------------------------------------------------------

func _register_items() -> void:
	var rifle = ItemDB.get_item(RIFLE_ID)
	var rounds = ItemDB.get_item(&"rifle_ammo")
	if rifle == null or rounds == null:
		_err("the game's rifle or rifle_ammo item was not found - no AR-15")
		return
	var shells = rounds.duplicate()
	shells.id = AMMO_ID
	shells.resource_name = AMMO_NAME
	shells.display_name = AMMO_NAME
	shells.description = AMMO_DESCRIPTION
	shells.buy_price = maxi(1, roundi(Npc.vendor_price(rounds, DEALER) * AMMO_PRICE_MULT))
	shells.sell_value = maxi(1, roundi(float(rounds.sell_value) * AMMO_PRICE_MULT))
	if _ammo_scene != null:
		shells.world_scene = _ammo_scene
	if _ammo_icon != null:
		shells.icon = _ammo_icon
	_add_item(shells)
	_ammo = shells

	_stats = {
		"damage": DAMAGE,
		"gap": float(rifle.attack_cooldown) / FIRE_RATE_MULT,   # 1.1x the rate = 1/1.1 the wait
	}
	var gun = rifle.duplicate()
	gun.id = AR15_ID
	gun.resource_name = DISPLAY_NAME
	gun.display_name = DISPLAY_NAME
	gun.description = DESCRIPTION
	gun.damage = _stats.damage
	gun.attack_cooldown = _stats.gap
	gun.ammo_item_id = AMMO_ID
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


# ---- ADD-ON SCRIPTS ----------------------------------------------------------------
# Gives a game node one of this mod's scripts (which extend the node's own script), keeping every
# value and every signal connection it has.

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


# The AR-15's rows in the shared list: the unlock (HOOD, after the Sawn-Off) and the dealer's stock.
func _hmu_reg() -> Dictionary:
	if not Engine.has_meta(HMU_META) or not (Engine.get_meta(HMU_META) is Dictionary):
		Engine.set_meta(HMU_META, {"version": 1, "serial": 0, "columns": [], "perks": [], "stock": []})
	return Engine.get_meta(HMU_META)


# Adds (or replaces, by key) a row of the shared "hood_mod_unlocks" list.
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
		"item": AR15_ID,
		"items": [AR15_ID, AMMO_ID],
		"price": PERK_PRICE,
		"blurb": PERK_BLURB,
		"column": PERK_COLUMN,
		"after": PERK_AFTER,
		"path": PERK_COLUMN,            # v0.17: the HOOD gun path (Gun Attachments sets the order and prices)
	}, "id")
	for id: StringName in dealer_items():
		_hmu_put("stock", {"vendor": String(DEALER), "item": id, "after": &"rifle_ammo"}, "item")


# The shared add-on goes on a node unless one is there already (from this mod or another).
func _install_hmu(node: Object, base: Script, addon: Script, what: String) -> void:
	if node == null or addon == null or node.has_method(&"hood_mod_unlocks"):
		return
	if node.get_script() != base:
		_err("%s already has another mod's script - the AR-15 can't be added there" % what)
		return
	if _swap_script(node, addon):
		if node.has_method(&"hmu_attach") and node is Node and (node as Node).is_node_ready():
			node.call(&"hmu_attach")
		if not _hmu_ok.has(what):
			_hmu_ok[what] = true
			_log("%s: shared unlocks add-on installed" % what)
	else:
		_err("could not extend %s - the AR-15 is missing there" % what)


func _hook_heists() -> void:
	var heists := get_node_or_null(^"/root/Heists")
	if heists == null or _heists_script == null:
		_err("UPGRADES: Heists not found or unlocks_heists.gd missing - no AR-15 unlock (the dealer still locks it)")
		return
	_install_hmu(heists, _game_heists, _heists_script, "UPGRADES")
	if heists.has_method(&"hood_mod_unlocks"):
		_log("UPGRADES: AR-15 unlock listed (HOOD, after the Sawn-Off, $%d)" % PERK_PRICE)


# The dealer is placed in black_market_building.tscn with npc.gd, and the planner builds its UPGRADES
# tree with PerkTreeView.new(). Each gets the shared add-on when it enters the game.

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
# Draws the AR-15, and three 5.56 rounds, once each in a small off-screen viewport of their own and
# keeps the pictures as the items' icons. Keeps the game's rifle icons if anything goes wrong.

func _render_icons() -> void:
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	if _template != null:
		# raw model: barrel along -Z, up +Y. v0.17: turned so the barrel points -X (left, like the game's
		# guns) and the left side of the gun faces the camera, centred on the gun, then tilted muzzle down.
		var raw_min := Vector3(-0.68, -4.03, RAW_MUZZLE_Z)
		var raw_max := Vector3(0.68, 2.79, RAW_BUTT_Z)
		var turn := Basis(Vector3.UP, deg_to_rad(90.0))
		var gun := _template.duplicate() as Node3D
		gun.transform = Transform3D(turn, -(turn * ((raw_min + raw_max) * 0.5)))
		var pivot := Node3D.new()
		pivot.rotation_degrees = Vector3(0.0, 0.0, ICON_ANGLE_DEG)
		pivot.add_child(gun)
		var size := raw_max - raw_min
		var tex := await _shoot(pivot, _span(size.z, size.y, ICON_ANGLE_DEG), size.z)
		if tex != null:
			_icon = _styled(tex, false)
			if _item != null:
				_item.set("icon", _icon)
			_log("icon: rendered the AR-15 (%d px)" % ICON_PX)
		else:
			_err("icon: the AR-15 did not render - keeping the rifle's icon")
	if _ammo_template != null:
		# ammo_556.glb: one round standing up, base at y 0, centred. Three side by side, leaning.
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
			_log("icon: rendered the 5.56 rounds (%d px)" % ICON_PX)
		else:
			_err("icon: the 5.56 rounds did not render - keeping the rifle rounds' icon")


# Size the camera must show for a length x height box turned by deg.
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


# Renders subject (centred on the origin) seen from +Z, and returns the picture, or null.
func _shoot(subject: Node3D, span: float, depth: float) -> Texture2D:
	var vp := SubViewport.new()
	vp.name = "AR15IconStudio"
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
			(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # like the game's guns
		scene.name = glb.get_basename()
		_log("model loaded from: " + file)
		return scene
	_err("%s not found next to main.gd - the game's look is used instead" % glb)
	return null


# The 5.56 round on the ground: standing up, centred, AMMO_WORLD_SCALE x its real 5.8 cm.
func _build_ammo_scene() -> PackedScene:
	if _ammo_template == null:
		return null
	var model := _ammo_template.duplicate() as Node3D
	var root := Node3D.new()
	root.name = "Ammo556"
	model.name = "Model"
	model.scale = Vector3.ONE * AMMO_WORLD_SCALE
	root.add_child(model)
	_own_all(root, root)
	var packed := PackedScene.new()
	var err := packed.pack(root)
	root.free()
	if err != OK:
		_err("5.56 scene pack failed (%d)" % err)
		return null
	return packed


func _build_held_scene() -> PackedScene:
	if _template == null:
		return null
	var root := Node3D.new()
	root.name = "AR15"
	root.set_meta(&"ga_held", {"clips": String(get_script().resource_path).get_base_dir().path_join("ar15_clips.json"), "mag": ["mag_low"], "secs": 2.1})   # v0.29.0
	var held := _load_own(HELD_SCRIPT)
	if held != null:
		root.set_script(held)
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
		_err("AR-15 scene pack failed (%d)" % err)
		return null
	return packed


func _own_all(node: Node, owner_node: Node) -> void:
	for c in node.get_children():
		c.owner = owner_node
		_own_all(c, owner_node)


# ---- FIRST PERSON ---------------------------------------------------------------------
# The player only animates its own three gun views, so this mod shows and animates the AR-15 view:
# it is equipped while the AR-15 is drawn, fires when the AR-15's magazine goes down and reloads
# when the player starts a reload.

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

func _own_clips(view: Node3D) -> void:
	var dir := String(get_script().resource_path).get_base_dir()
	var shared := dir.get_base_dir().path_join("own_clips.gd")
	if _own == null and (FileAccess.file_exists(shared) or ResourceLoader.exists(shared)):
		_own = load(shared) as Script
	if _own == null:
		return
	var data: Dictionary = _own.call(&"install", view, dir.path_join("ar15_clips.json"), "AR-15", _fp_model, _log, _err)
	_mag_follow = _own.call(&"follow", view, _fp_model, ["mag_low"], data)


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
	view.name = "AR15View"
	view.set("flash_scale", 1.35)        # the values player.tscn and rifle_fp.tscn give the rifle view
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
	_magnifier.clear()
	rifle_view.get_parent().add_child(view)
	_mag_follow = {}
	if _template != null and _fit_fp(view):
		_own_clips(view)
	p.set_meta(VIEW_META, view)
	_last_rounds = _rounds_in(p)
	_was_reloading = false
	return view


func _drive_view(delta: float) -> void:
	var p := _view_player
	var view := _view
	var id := StringName(p.get("held_item_id"))
	var on := id == AR15_ID and not (p.has_method(&"is_playing_billiards") and bool(p.call(&"is_playing_billiards")))
	var equipped := bool(view.call(&"is_equipped"))
	if on and not equipped:
		var rifle_view = p.get("rifle_view")
		if rifle_view != null and is_instance_valid(rifle_view) and rifle_view.has_method(&"skin_tone"):
			view.call(&"set_skin_tone", rifle_view.call(&"skin_tone"))
		view.call(&"set_equipped", true)
		_last_rounds = _rounds_in(p)
	elif not on and equipped:
		view.call(&"set_equipped", false)
	if not on:
		_was_reloading = false
		_aim_t = 0.0
		_ga_optic_on = false
		if _own != null:
			_own.call(&"tick", _mag_follow, view)      # put away halfway through a reload: the magazine goes home
		return
	var vel = p.get("velocity")
	view.call(&"set_moving", vel is Vector3 and Vector2(vel.x, vel.z).length() > 0.45)
	var hand = p.get("hand")
	var aiming: bool = hand != null and is_instance_valid(hand) and bool(hand.get("_aiming"))
	view.call(&"set_aiming", aiming)
	var aim_t := float(hand.call(&"aim_blend")) if hand != null and is_instance_valid(hand) and hand.has_method(&"aim_blend") else (1.0 if aiming else 0.0)
	if _line != null:
		aim_t = float(_line.call(&"weight", view, aim_t))      # how far the arms are
	var optic_on := _ga_optic(p) != ""
	if optic_on and not _ga_optic_on:
		# v1.10: an optic from gun_attachments is on: the view back to its own rest pose (that mod lines
		# the optic up from there), and our EOTech, magnifier, zoom and hint stand down
		view.set("_rest_position", _rest_pos0)
		view.set("_rest_rotation", _rest_rot0)
		if _line != null:
			_line.call(&"reset")
	_ga_optic_on = optic_on
	if not optic_on:
		_tick_sight(view, aim_t, delta)
	_aim_t = aim_t
	var rounds := _rounds_in(p)
	if rounds < _last_rounds:
		view.call(&"play_fire")
	_last_rounds = rounds
	var reloading := p.has_method(&"is_reloading") and bool(p.call(&"is_reloading"))
	if reloading and not _was_reloading:
		if not (bool(view.call(&"is_busy")) and StringName(view.get("_oneshot")) == &"reload"):
			view.call(&"play_reload")
	_was_reloading = reloading
	if _own != null:
		_own.call(&"tick", _mag_follow, view)


func _rounds_in(p: Node) -> int:
	if p == null or not p.has_method(&"magazine_rounds"):
		return 0
	return int(p.call(&"magazine_rounds", AR15_ID))


# ---- SIGHT ------------------------------------------------------------------------------

func _style_sight(model: Node3D) -> void:
	_magnifier.clear()
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		var part := String(mi.name).to_lower()
		if SEE_THROUGH_GLASS and part.contains("glass"):
			mi.visible = false              # nothing drawn = no tint, no reflections
			continue                        # and never shown again by the magnifier switch
		if part.contains("scope"):          # the magnifier: Scope, Scope.001, Glass_scope, Switch_scope
			_magnifier.append(mi)
	# v1.12 (0.35.0): the EOTech's lit ring, in its front window (it had none). "eotech" in its name: hidden with the
	# rest of the sight when another optic is fitted.
	var old := model.find_child("EOTechReticle", true, false)
	if old == null:
		var ring := (load(SCOPE_LOOK) as GDScript).call(&"reticle", "ring", UNITS_PER_METRE) as MeshInstance3D
		ring.name = "EOTechReticle"
		ring.position = SIGHT_FRONT
		model.add_child(ring)


func _tick_sight(view: Node3D, aim_t: float, delta: float) -> void:
	var hide_mag := HIDE_MAGNIFIER_WHEN_AIMING and aim_t > 0.15
	for mi in _magnifier:
		if is_instance_valid(mi) and mi.visible == hide_mag:
			mi.visible = not hide_mag
	var xf := Transform3D(Basis.from_euler(_rest_rot0), _rest_pos0)
	if ALIGN_SIGHT and _fp_model != null and is_instance_valid(_fp_model) and _line != null:
		var known: bool = _line.fix != null
		xf = _line.call(&"pose", view, _fp_model, SIGHT_REAR, SIGHT_FRONT, _rest_pos0, _rest_rot0, aim_t, delta,
			{"raise": SIGHT_RAISE, "max_deg": MAX_SIGHT_FIX_DEG, "max_m": MAX_SIGHT_FIX_M})
		if not known and _line.fix != null:
			if not _line.fix:
				_err("sight: %s - keeping the rifle's aim pose" % _line.error)
			else:
				_log("sight: lined up the EOTech (turned %.2f deg, moved %.3f m)" % [_line.turn_deg, _line.moved])
	if _line != null:
		_line.call(&"put", view, xf)


# v1.10: the optic gun_attachments has on this player's AR-15 ("" none: our own EOTech is used).
func _ga_optic(p: Node) -> String:
	if p == null or not is_instance_valid(p) or not Engine.has_meta(&"gun_attachments_mod"):
		return ""
	var ga: Variant = Engine.get_meta(&"gun_attachments_mod")
	if not (ga is Object) or not is_instance_valid(ga) or not (ga as Object).has_method(&"optic_fitted"):
		return ""
	return String((ga as Object).call(&"optic_fitted", p, AR15_ID))


# The zoom switch. Only while the AR-15 is drawn and no menu, chat or window has the keyboard.
# With an optic from gun_attachments on it, that mod's own switch is used instead.
func _toggle_zoom() -> void:
	if AIM_ZOOMS.is_empty() or _ga_optic_on:
		return
	if _view == null or not is_instance_valid(_view) or not bool(_view.call(&"is_equipped")):
		return
	var ui := get_tree().root.get_node_or_null(^"UIManager")
	if ui != null and ui.has_method(&"gameplay_has_focus") and not bool(ui.call(&"gameplay_has_focus")):
		return
	_zoom_index = (_zoom_index + 1) % AIM_ZOOMS.size()
	var text := "AR-15 sight: %sx" % str(_aim_zoom())
	if ui != null and ui.has_method(&"toast"):
		ui.call(&"toast", text)
	else:
		_log(text)


func _aim_zoom() -> float:
	if AIM_ZOOMS.is_empty():
		return 1.0
	return float(AIM_ZOOMS[clampi(_zoom_index, 0, AIM_ZOOMS.size() - 1)])


# ---- ZOOM KEY HINT ------------------------------------------------------------------
# While the AR-15 is in hand, "[V] Zoom in" (or "Zoom out" at the top zoom) sits in the game's own
# key-hint list, one row above its Shoot hint, in the same style. The game rebuilds that list now and
# then, so the row is put back each time. If the Shoot hint can't be found, the hint is drawn on its
# own at the bottom left instead.
func _tick_zoom_hint(delta: float) -> void:
	var held := ZOOM_HINT and AIM_ZOOMS.size() > 1 and _view != null and is_instance_valid(_view) \
			and bool(_view.call(&"is_equipped")) and not _ga_optic_on
	if not held:
		_drop_zoom_hint()
		_hint_scan_t = 0.0
		_hint_misses = 0
		return
	if _shoot_ok():
		_hint_scan_t = 0.0                  # look again straight away if it goes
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
		if _hint_missing_t >= 1.0:          # a short grace: the game's hints can appear a moment late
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


# Looks only in the game's UI layer and its key-hint boxes, never the 3D world.
func _find_shoot_label() -> Label:
	var places: Array[Node] = []
	for box in get_tree().get_nodes_in_group(&"input_hints_box"):   # the game's key-hint lists first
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


# The Shoot hint's row: its nearest ancestor (up to 5 levels) that is an item of a vertical list.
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
		line.name = "AR15ZoomHint"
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
		_hint_layer.name = "AR15ZoomHintLayer"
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
	_hint_layer.visible = on


# The game's own chip (InputHints.make_chip) when it has one, otherwise a look-alike.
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


# The zoom: the hand sets the camera's field of view every frame. Just before the frame is drawn,
# while the AR-15 is drawn and aimed, this narrows it to _aim_zoom() x magnification of the normal view.
func _apply_zoom() -> void:
	if _view == null or not is_instance_valid(_view) or _view_player == null or not is_instance_valid(_view_player):
		return
	var cam := _view.get_parent() as Camera3D
	if cam == null:
		return
	if _ga_optic_on:
		return                          # gun_attachments' optic sets the zoom
	if _aim_t <= 0.001 or not bool(_view.call(&"is_equipped")):
		_hip_fov = cam.fov              # not aiming: remember the normal view
		return
	var target := _aim_zoom()
	if _hip_fov <= 1.0 or target <= 1.0:
		return
	var zoom := lerpf(1.0, target, clampf(_aim_t, 0.0, 1.0))
	var half := deg_to_rad(_hip_fov) * 0.5
	cam.fov = clampf(rad_to_deg(2.0 * atan(tan(half) / zoom)), 5.0, 170.0)


# Fits the AR-15 onto the rifle arms' gun bone: same length as the stock rifle (without the
# suppressor), same bore line and stock end. Works in the bone's own space, so it follows every
# animation. Leaves the stock rifle showing if anything is missing.
func _fit_fp(view: Node3D) -> bool:
	var skel := view.call(&"gun_skeleton") as Skeleton3D
	var model_root := view.get("_model") as Node3D
	if skel == null or model_root == null:
		_err("first person: no gun bone in the rifle arms - showing the stock rifle")
		return false
	var bone := skel.find_bone(GUN_BONE)
	var bone_inv := (skel.global_transform * skel.get_bone_global_pose(bone)).affine_inverse()
	var box := AABB()
	var have := false
	var stock_parts: Array[MeshInstance3D] = []
	for node in model_root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null or String(mi.name).to_lower().contains("arm"):
			continue
		stock_parts.append(mi)          # every stock gun part is hidden, even ones on other bones (magazine)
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
	var up_sign := 1.0 if muzzle[up_i] >= center[up_i] else -1.0   # the barrel sits above the magazine
	var fwd := Vector3.ZERO
	fwd[long_i] = fwd_sign
	var up := Vector3.ZERO
	up[up_i] = up_sign
	var right := up.cross(-fwd)
	var s := rifle_len / (RAW_BUTT_Z - RAW_BODY_MUZZLE_Z) * FP_SCALE_MULT
	var basis := Basis(right, up, -fwd).scaled(Vector3.ONE * s)
	var target := muzzle
	target[long_i] = center[long_i] - fwd_sign * rifle_len * 0.5   # the rifle's stock end, on its bore line
	var origin := target - basis * Vector3(0.0, RAW_BORE_Y, RAW_BUTT_Z)
	origin += (right * FP_OFFSET.x + up * FP_OFFSET.y + fwd * FP_OFFSET.z) * rifle_len
	var mount := BoneAttachment3D.new()
	mount.name = "AR15Mount"
	skel.add_child(mount)
	mount.bone_name = GUN_BONE
	var model := _template.duplicate() as Node3D
	model.transform = Transform3D(basis, origin)
	mount.add_child(model)
	_fp_model = model
	_style_sight(model)
	for mi in stock_parts:
		mi.visible = false
	if marker.get_parent() is BoneAttachment3D:
		marker.position = model.transform * Vector3(0.0, RAW_BORE_Y, RAW_MUZZLE_Z)   # flash at the suppressor
	_log("first person: fitted to the rifle (length %.3f, axis %d%s, up %d%s, scale %.4f)" % [
		rifle_len, long_i, "+" if fwd_sign > 0.0 else "-", up_i, "+" if up_sign > 0.0 else "-", s])
	return true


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
	print("[ar15] ", msg)


func _err(msg: String) -> void:
	if hood != null and hood.has_method(&"log_error"):
		hood.log_error(msg, _mod_id)
	print("[ar15] ERROR ", msg)
