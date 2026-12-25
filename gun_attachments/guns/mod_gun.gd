extends Node
## A modded gun built on one of the game's own guns (v1.3), shared by the guns in guns/<id>/.
## Each guns/<id>/main.gd extends this file and returns its settings from _config() (see the keys
## below). Gun Attachments (main.gd, BUNDLED_GUNS) starts each one.
##
## - Adds the gun item to ItemDB as a copy of the game's pistol, rifle or shotgun ("base") with its
##   own stats. It fires the game's own rounds ("ammo"), or since v0.17 its own ("own_ammo"). The game's
##   guns are not changed.
## - Its own model ("model": a glb next to its main.gd, barrel along -Z, muzzle centre at the origin,
##   metres, real size): in the hand and on the ground (HELD_SCRIPT), in first person (on the base
##   view's gun bone, the base gun hidden) and as its shop / bag icon (drawn when the game starts).
##   With the game's gun shading (RetroStyle). Without a model it looks like its base gun. v0.17: the
##   icons are drawn like the game's (muzzle left, chunky pixels: icon_style.gd).
## - Unlock ("perk") in the planner's UPGRADES tab, its gun path's column ("hood" or "military"; shared
##   "hood_mod_unlocks" list; Gun Attachments installs the add-on scripts). Until then the dealer shows
##   it LOCKED. A gun with a "recipe" is crafted in the inventory once unlocked and is not sold.
## - Sold by the black market dealer ("dealer_after": the item it is listed after).
## - First person: the base gun's arms and animations (its own view, like the AR-15's), equipped
##   while the gun is drawn, firing when its magazine goes down, reloading with the player.
##   v1.2: aiming puts the model's own iron sights ("sight" points) over the middle of the screen, and the
##   model's magazine (parts named "mag...") moves with the reload (the gun's magazine bone or the left hand).
## - Its handling ("traits": recoil, aiming-in speed, walking speed, jams) is applied by Gun
##   Attachments from the gun's profile there, so it stacks with fitted attachments.
##
## _config() keys:
##   id, name, base ("pistol" / "rifle" / "shotgun"), display_name, description, ammo,
##   damage, cooldown, magazine, range, spread, speed, knockback, dismember, dismember_range,
##   pellets, automatic, buy_price, sell_value,
##   own_ammo {id, name, description, base, glb, min, max, world_scale, price_mult, sell_mult, stack} (or
##   none: v0.17, its own rounds, a copy of the game's "base" rounds, unlocked with it and sold after it),
##   perk {id, name, price, blurb, after, requires} (or none), recipe {inputs, time} (or none),
##   clips: a json of its own first-person clips (v0.25, see _install_clips) (or none: the base gun's),
##   spin / string: parts that move by themselves (v0.38.0, works.gd),
##   keep_base: names (their beginnings) of parts of the base gun that stay in first person (v0.37.0),
##   dealer_after, model {glb, hand, min, max, sight, credit} (or none): hand = where the shooting hand's
##   web sits on the grip, min / max = the model's bounds, sight = {rear, front}: the points the eye lines
##   up when aiming; sit (v0.38.0) = how far the model is moved in the first-person hands, metres (top of the rear notch or the middle of a peep, the tip of the front post), all in
##   the glb's metres

const DEALER := &"blackmarket_vendor"
const HMU_META := &"hood_mod_unlocks"
const PERK_COLUMN := &"hood"            # v0.17: default column (a perk can name its own "column": hood or military)
const RECIPE_STATION := &"crafting_table"
const RECIPE_PREFIX := "gun_"
const GUN_BONE := "Main"                # PistolViewmodel.GUN_BONE
const HELD_SCRIPT := "mod_gun_held.gd"
# Lining a model up with the base gun. In the hand the game's guns sit with the hand's grip at the
# origin, the barrel along +Z and the muzzle at "held_muzzle" (their scenes' Muzzle markers): the model's
# hand point goes "hand_z" in front of the origin and its bore on the marker's height. In first person
# the base gun is measured on the gun bone and the model scaled by its length over "real_len" (the real
# gun length its model is drawn at; Gun Attachments uses the same); the hand point goes as far behind
# the base gun's muzzle as in the hand, and the bore on its muzzle's line.
const FIT := {
	"pistol": {"held_muzzle": Vector3(0.0, 0.121, 0.19), "hand_z": 0.035, "real_len": 0.19},
	"rifle": {"held_muzzle": Vector3(0.0, 0.088, 0.5), "hand_z": 0.0, "real_len": 0.85},
	"shotgun": {"held_muzzle": Vector3(0.0, 0.088, 0.647), "hand_z": 0.0, "real_len": 0.95},
}
const FP_SCALE_MULT := 1.0              # x the model's size in first person
const FP_OFFSET := Vector3.ZERO         # metres in the model's own frame (x right, y up, z back), first person
const HELD_OFFSET := Vector3.ZERO       # metres (x right, y up, z forward), in the hand
const MAX_FP_SCALE_ERR := 0.5           # first person: a scale off by more than this share is refused (logged)
# ---- AIMING (v1.2): the gun's own iron sights over the middle of the screen (the game's dot), like the
# AR-15's EOTech: once you have been aimed in and still for a moment, the line from the model's rear
# sight to its front sight is measured in the camera's space and the aim pose moved and turned so that
# line runs straight out of the middle of the screen. A fitted optic (Gun Attachments) lines itself up
# instead, so this stands aside while one is on.
const ALIGN_SIGHT := true               # false = keep the base gun's aim pose
const SIGHT_RAISE := 0.0                # metres: + moves the sights up in your view when aimed
const MAX_SIGHT_FIX_DEG := 20.0         # larger corrections are refused (logged) as a safety check
const MAX_SIGHT_FIX_M := 0.25
const OPTIC_META := &"ga_optic"         # Gun Attachments: the view has an optic on it
# ---- RELOAD (v1.2): the model's own magazine (its parts named "mag...") follows the reload: the base
# view's magazine bone if its gun has one (the rifle's "Magazine"), otherwise the left hand, from when
# the hand reaches it until it brings it back (the same rules Gun Attachments uses for its magazines).
const MAG_FOLLOW := true
const MAG_SKIP := ["button", "eject", "release", "catch", "well", "magnet", "lock"]   # not the magazine
const HAND_SKIP := ["finger", "thumb", "index", "middle", "ring", "pinky", "ik", "pole", "target", "twist"]
const MAG_GRAB := {"pistol": 0.85, "rifle": 0.55, "shotgun": 0.55}   # where the hand takes it: share down the magazine
# ---- SHOP / INVENTORY ICON (drawn from the model when the game starts, like the AR-15's)
const ICON_PX := 128
const ICON_ANGLE_DEG := 12.0            # v0.17: muzzle to the LEFT and a little down, like the game's guns
const ICON_MARGIN := 1.06
const ICON_LIGHT := 1.3
const ICON_STYLE := "icon_style.gd"     # v0.17: guns/icon_style.gd makes the icons look like the game's
const AMMO_ICON_YAW := -30.0            # own ammo: turned and tipped towards you, so its top shows
const AMMO_ICON_PITCH := 25.0

# The game's three guns: their item, first-person scene, the view's script, and the player's view
# of that kind (its rest pose is copied). Values player.tscn and the *_fp.tscn scenes give them.
const BASES := {
	"pistol": {"item": &"pistol", "fp": "res://scenes/weapons/pistol_fp.tscn", "view_script": "mod_gun_view_pistol.gd",
		"player_view": "pistol_view", "flash": 1.0},
	"rifle": {"item": &"rifle", "fp": "res://scenes/weapons/rifle_fp.tscn", "view_script": "mod_gun_view_rifle.gd",
		"player_view": "rifle_view", "flash": 1.35},
	"shotgun": {"item": &"shotgun", "fp": "res://scenes/weapons/shotgun_fp.tscn", "view_script": "mod_gun_view_shotgun.gd",
		"player_view": "shotgun_view", "flash": 1.6},
}

var hood
var _mod_id := ""
var _cfg: Dictionary = {}
var _gun_id := &""
var _item: Resource = null
var _view_script: Script = null
var _view: Node3D = null
var _view_player: Node = null
var _last_rounds := -1
var _was_reloading := false
var _check_t := 0.0
var _template: Node3D = null            # the loaded model, never in the tree
var _scene: PackedScene = null          # in the hand / on the ground
var _icon: Texture2D = null
var _retro_cache := {}
var _fp_model: Node3D = null            # the model on the first-person gun bone
const SightLine := preload("res://mods/gun_attachments/guns/sight_line.gd")
var _line := SightLine.new()             # v0.33.0: brings the sights to the middle of the screen
var _sight_mine := false                # the pose is set here (not by main.gd for a fitted optic)
var _rest_pos0 := Vector3.ZERO          # the view's own aim-free rest pose
var _rest_rot0 := Vector3.ZERO
var _mag_pivot: Node3D = null           # the model's magazine, on a pivot at the top of it
var _mag_base := Transform3D.IDENTITY
var _mag_h := 0.0                       # its height (model metres)
var _mag_follow := {}                   # the reload in progress
var _mag_note := ""
var _style: Script = null               # icon_style.gd
var _ammo_item: Resource = null         # v0.17: the gun's own rounds ("own_ammo"), if it has them
var _ammo_template: Node3D = null
var _ammo_scene: PackedScene = null
var _ammo_icon: Texture2D = null


## The gun's settings (see the list at the top). Each guns/<id>/main.gd overrides this.
func _config() -> Dictionary:
	return {}


func _mod_init(h, mod: Dictionary) -> void:
	hood = h
	_mod_id = str(mod.get("id", ""))
	_cfg = _config()
	_gun_id = StringName(_cfg.get("id", ""))
	if _gun_id == &"" or not BASES.has(String(_cfg.get("base", ""))):
		_err("bad gun settings (id %s, base %s) - gun not added" % [_gun_id, _cfg.get("base", "")])
		return
	_view_script = _load_own(String((BASES[_cfg.base] as Dictionary).view_script))
	var model: Dictionary = _cfg.get("model", {})
	if not model.is_empty():
		_template = _load_model(String(model.get("glb", "")))
		if _template != null:
			Works.rest(_template, _cfg)
		_scene = _build_held_scene()
	var own_ammo: Dictionary = _cfg.get("own_ammo", {})
	if not own_ammo.is_empty():
		_ammo_template = _load_model(String(own_ammo.get("glb", "")))
		if _ammo_template != null:
			_ammo_template.name = "AmmoModel_" + String(own_ammo.get("id", ""))
		_ammo_scene = _build_ammo_scene()
	_style = _load_own(ICON_STYLE)
	_register_item()
	if not ItemDB.database_loaded.is_connected(_on_database_loaded):
		ItemDB.database_loaded.connect(_on_database_loaded)   # ItemDB.reload() would drop the gun
	_register_unlocks()
	var how := ""
	var perk: Dictionary = _cfg.get("perk", {})
	if not perk.is_empty():
		how = "unlock $%d" % int(perk.get("price", 0))
	elif _cfg.has("recipe"):
		how = "crafted"
	if _template != null or _ammo_template != null:
		_render_icon.call_deferred()
	_log("%s ready | %s x%d, %.3f s between shots, %d rounds, %s m | %s | $%d | %s | model %s" % [
		_display_name(), _num(float(_cfg.get("damage", 0.0))), int(_cfg.get("pellets", 1)),
		float(_cfg.get("cooldown", 0.0)), int(_cfg.get("magazine", 0)), _num(float(_cfg.get("range", 0.0))),
		String(_ammo_id()), int(_cfg.get("buy_price", 0)), how,
		"ok" if _scene != null else ("MISSING" if not model.is_empty() else "the base gun's")])


func _exit_tree() -> void:
	if ItemDB != null and ItemDB.database_loaded.is_connected(_on_database_loaded):
		ItemDB.database_loaded.disconnect(_on_database_loaded)
	if _template != null and is_instance_valid(_template):
		_template.free()
		_template = null
	if _ammo_template != null and is_instance_valid(_ammo_template):
		_ammo_template.free()
		_ammo_template = null


func _process(delta: float) -> void:
	if _item == null:
		return
	_check_t -= delta
	if _check_t <= 0.0:
		_check_t = 1.0
		_ensure_view()
	if _view != null and is_instance_valid(_view) and _view_player != null and is_instance_valid(_view_player):
		_drive_view(delta)


# ---- PUBLIC API -----------------------------------------------------------------------

func item() -> Resource:
	return _item


func gun_id() -> StringName:
	return _gun_id


func config() -> Dictionary:
	return _cfg.duplicate(true)


# v0.17: the rounds it fires: its own ("own_ammo": {id, ...}) or one of the game's ("ammo").
func _ammo_id() -> StringName:
	if _ammo_item != null:
		return StringName(_ammo_item.get("id"))
	return StringName(_cfg.get("ammo", ""))     # also if its own rounds could not be made


func perk_owned() -> bool:
	var perk: Dictionary = _cfg.get("perk", {})
	if perk.is_empty():
		return true
	var heists := get_node_or_null(^"/root/Heists")
	if heists == null:
		return false
	var perks = heists.get("_perks")
	return perks is Dictionary and bool((perks as Dictionary).get(String(perk.get("id", "")), false))


# ---- ITEM -----------------------------------------------------------------------------

func _on_database_loaded() -> void:
	_register_item()


func _register_item() -> void:
	var base_def: Dictionary = BASES[String(_cfg.base)]
	var src = ItemDB.get_item(StringName(base_def.item))
	_register_ammo()
	var ammo_id := _ammo_id()
	if src == null:
		_err("the game's %s item was not found - no %s" % [String(base_def.item), _display_name()])
		return
	if ammo_id == &"" or ItemDB.get_item(ammo_id) == null:
		_err("the rounds %s were not found - no %s" % [ammo_id, _display_name()])
		return
	var gun = src.duplicate()
	gun.id = _gun_id
	gun.resource_name = _display_name()
	gun.display_name = _display_name()
	gun.description = String(_cfg.get("description", ""))
	gun.ammo_item_id = ammo_id
	gun.damage = float(_cfg.get("damage", src.damage))
	gun.attack_cooldown = float(_cfg.get("cooldown", src.attack_cooldown))
	gun.magazine_size = int(_cfg.get("magazine", src.magazine_size))
	gun.attack_range = float(_cfg.get("range", src.attack_range))
	gun.spread_degrees = float(_cfg.get("spread", src.spread_degrees))
	gun.projectile_speed = float(_cfg.get("speed", src.projectile_speed))
	gun.knockback = float(_cfg.get("knockback", src.knockback))
	gun.dismember = float(_cfg.get("dismember", src.dismember))
	gun.dismember_range = float(_cfg.get("dismember_range", src.dismember_range))
	gun.pellet_count = int(_cfg.get("pellets", src.pellet_count))
	gun.automatic = bool(_cfg.get("automatic", src.automatic))
	gun.sell_value = int(_cfg.get("sell_value", src.sell_value))
	gun.buy_price = int(_cfg.get("buy_price", 0))    # a buy_price is charged as is (no x1.3 markup)
	if _cfg.has("recipe"):
		gun.unlock_tier = 0             # made from the start, like the crafted attachments
	if _scene != null:
		gun.world_scene = _scene
		gun.hand_scene = _scene
		gun.hand_offset = Vector3.ZERO  # the model is placed in the scene itself
		gun.tp_hold_offset = Vector3.ZERO
	if _icon != null:
		gun.icon = _icon
	_add_item(gun)
	_item = gun
	_register_recipe()


# v0.17: the gun's own rounds ("own_ammo"): a copy of one of the game's ("base", e.g. rifle_ammo) with
# its own name, price (the base's dealer price x price_mult), stack, model on the ground and icon.
# Unlocked with the gun and sold next to it.
func _register_ammo() -> void:
	var spec: Dictionary = _cfg.get("own_ammo", {})
	if spec.is_empty():
		return
	var src = ItemDB.get_item(StringName(spec.get("base", "rifle_ammo")))
	if src == null or String(spec.get("id", "")) == "":
		_err("the %s's own rounds could not be made (no %s item, or no id)" % [_display_name(), spec.get("base", "rifle_ammo")])
		return
	var rounds = src.duplicate()
	var label := String(spec.get("name", spec.id))
	rounds.id = StringName(spec.id)
	rounds.resource_name = label
	rounds.display_name = label
	rounds.description = String(spec.get("description", ""))
	rounds.max_stack = int(spec.get("stack", src.max_stack))
	rounds.buy_price = maxi(1, roundi(Npc.vendor_price(src, DEALER) * float(spec.get("price_mult", 1.0))))
	rounds.sell_value = maxi(1, roundi(float(src.sell_value) * float(spec.get("sell_mult", 1.0))))
	if _ammo_scene != null:
		rounds.world_scene = _ammo_scene
	if _ammo_icon != null:
		rounds.icon = _ammo_icon
	_add_item(rounds)
	_ammo_item = rounds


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


# v0.17: a crafted gun is made in the inventory's Crafting tab (Gun Attachments draws it) once its
# unlock is bought: its row goes in the shared "hood_mod_unlocks" list ("crafts"). The crafting bench
# recipe of v0.14-v0.16 is gone (taken out again if an older copy put it in).
func _register_recipe() -> void:
	if not _cfg.has("recipe"):
		return
	var old_id := RECIPE_PREFIX + String(_gun_id)
	if ItemDB.recipes.has(old_id):
		ItemDB.recipes.erase(old_id)
	var by_station: Variant = ItemDB.get(&"_by_station")
	if by_station is Dictionary:
		var bucket: Array = (by_station as Dictionary).get(String(RECIPE_STATION), [])
		for old: Variant in bucket.duplicate():
			if old is RecipeData and String((old as RecipeData).id) == old_id:
				bucket.erase(old)
	var spec: Dictionary = _cfg.recipe
	var inputs: Dictionary = spec.get("inputs", {})
	var missing: Array[String] = []
	var ins := {}
	for id: Variant in inputs:
		if ItemDB.get_item(StringName(id)) == null:
			missing.append(str(id))
		ins[String(id)] = int(inputs[id])
	if inputs.is_empty() or not missing.is_empty():
		_err("%s: not craftable (unknown items: %s)" % [_display_name(), ", ".join(missing)])
		return
	var perk: Dictionary = _cfg.get("perk", {})
	_hmu_put("crafts", {"id": "gun_" + String(_gun_id), "name": _display_name(), "item": _gun_id, "count": 1,
		"inputs": ins, "time": float(spec.get("time", 3.0)), "perk": StringName(perk.get("id", &"")),
		"group": "Guns", "order": 0}, "id")


# ---- UNLOCK AND DEALER (shared "hood_mod_unlocks" list) ---------------------------------

func _hmu_reg() -> Dictionary:
	if not Engine.has_meta(HMU_META) or not (Engine.get_meta(HMU_META) is Dictionary):
		Engine.set_meta(HMU_META, {"version": 1, "serial": 0, "columns": [], "perks": [], "stock": []})
	return Engine.get_meta(HMU_META)


# Adds (or replaces, by key) a row of the shared list.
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
	var perk: Dictionary = _cfg.get("perk", {})
	if perk.is_empty():
		return                          # crafted: not unlocked, not sold
	var row := {
		"id": StringName(perk.id),
		"name": String(perk.get("name", _display_name())),
		"item": _gun_id,
		"items": [_gun_id] if _ammo_item == null else [_gun_id, StringName(_ammo_item.get("id"))],
		"price": int(perk.get("price", 0)),
		"blurb": String(perk.get("blurb", "")),
		"column": StringName(perk.get("column", PERK_COLUMN)),
		"after": StringName(perk.get("after", &"")),
		"path": StringName(perk.get("column", PERK_COLUMN)),   # v0.17: a gun path (HOOD or MILITARY)
	}
	if StringName(perk.get("requires", &"")) != &"":
		row["requires"] = StringName(perk.requires)
	_hmu_put("perks", row, "id")
	if not _cfg.has("recipe"):             # a crafted gun is unlocked, then crafted: never sold
		_hmu_put("stock", {"vendor": String(DEALER), "item": _gun_id, "after": StringName(_cfg.get("dealer_after", &""))}, "item")
	if _ammo_item != null:                 # its own rounds: right after the gun
		_hmu_put("stock", {"vendor": String(DEALER), "item": StringName(_ammo_item.get("id")),
			"after": _gun_id if not _cfg.has("recipe") else StringName(_cfg.get("dealer_after", &""))}, "item")


# ---- FIRST PERSON -------------------------------------------------------------------------
# The player only animates its own three gun views, so this shows and animates a view of the base
# gun for this one: equipped while it is drawn, firing when its magazine goes down and reloading
# when the player starts a reload. Same as the AR-15 (guns/ar15/main.gd).

func _view_meta() -> StringName:
	return StringName("mod_gun_view_" + String(_gun_id))


func _ensure_view() -> void:
	if _view_script == null:
		return
	var p := _local_player()
	if p == null:
		return
	if _view_player == p and _view != null and is_instance_valid(_view):
		return
	var old = p.get_meta(_view_meta()) if p.has_meta(_view_meta()) else null
	if old != null and is_instance_valid(old):
		_view = old
		_view_player = p
		return
	_view = _create_view(p)
	_view_player = p if _view != null else null


func _create_view(p: Node) -> Node3D:
	var base_def: Dictionary = BASES[String(_cfg.base)]
	var game_view := p.get(String(base_def.player_view)) as Node3D
	if game_view == null or not is_instance_valid(game_view) or game_view.get_parent() == null:
		return null
	var packed := load(String(base_def.fp)) as PackedScene
	if packed == null:
		_err("first person: %s not found" % String(base_def.fp))
		return null
	var view := packed.instantiate() as Node3D
	view.set_script(_view_script)
	if not view.has_method(&"play_fire") or not ("gun_id" in view):
		_err("first person: %s did not load" % String(base_def.view_script))
		view.free()
		return null
	view.set(&"gun_id", _gun_id)        # before it enters the tree: its _ready asks for _weapon_id()
	view.name = "ModGunView_" + String(_gun_id)
	view.set("flash_scale", float(base_def.flash))
	view.set("sway_amount", 0.1)        # the values player.tscn gives the game's views
	view.set("sway_return", 15.0)
	var rest_pos = game_view.get("_rest_position")
	var rest_rot = game_view.get("_rest_rotation")
	view.position = rest_pos if rest_pos is Vector3 else game_view.position
	view.rotation = rest_rot if rest_rot is Vector3 else game_view.rotation
	_rest_pos0 = view.position
	_rest_rot0 = view.rotation
	_line.reset()
	_sight_mine = false
	process_priority = SightLine.LATE
	_fp_model = null
	_mag_pivot = null
	_mag_follow = {}
	game_view.get_parent().add_child(view)
	if _template != null and _fit_fp(view):
		_install_clips(view)
	p.set_meta(_view_meta(), view)
	_last_rounds = _rounds_in(p)
	_was_reloading = false
	_log("first person: %s view ready" % String(_cfg.base))
	return view


func _drive_view(delta: float) -> void:
	var p := _view_player
	var view := _view
	var id := StringName(p.get("held_item_id"))
	var on := id == _gun_id and not (p.has_method(&"is_playing_billiards") and bool(p.call(&"is_playing_billiards")))
	var equipped := bool(view.call(&"is_equipped"))
	if on and not equipped:
		var game_view = p.get(String((BASES[String(_cfg.base)] as Dictionary).player_view))
		if game_view != null and is_instance_valid(game_view) and game_view.has_method(&"skin_tone"):
			view.call(&"set_skin_tone", game_view.call(&"skin_tone"))
		view.call(&"set_equipped", true)
		_last_rounds = _rounds_in(p)
	elif not on and equipped:
		view.call(&"set_equipped", false)
	if not on:
		_was_reloading = false
		_mag_end()
		OwnClips.tick(_cover, view)
		OwnClips.tick(_bolt, view)
		OwnClips.tick(_shells, view)
		if _works != null:
			_works.stop()
		return
	var vel = p.get("velocity")
	view.call(&"set_moving", vel is Vector3 and Vector2(vel.x, vel.z).length() > 0.45)
	var hand = p.get("hand")
	var aiming: bool = hand != null and is_instance_valid(hand) and bool(hand.get("_aiming"))
	view.call(&"set_aiming", aiming)
	var aim_t := float(hand.call(&"aim_blend")) if hand != null and is_instance_valid(hand) and hand.has_method(&"aim_blend") else (1.0 if aiming else 0.0)
	_tick_sight(view, SightLine.weight(view, aim_t), delta)
	_tick_mag(view)
	OwnClips.tick(_cover, view)
	OwnClips.tick(_bolt, view)
	OwnClips.tick(_shells, view)
	var rounds := _rounds_in(p)
	if rounds < _last_rounds:
		view.call(&"play_fire")
		if _works != null:
			_works.shot()
	_last_rounds = rounds
	var reloading := p.has_method(&"is_reloading") and bool(p.call(&"is_reloading"))
	if reloading and not _was_reloading:
		if not (bool(view.call(&"is_busy")) and StringName(view.get("_oneshot")) == &"reload"):
			view.call(&"play_reload")
	_was_reloading = reloading
	if _works != null:
		_works.tick(view, rounds, aim_t, delta)


func _rounds_in(p: Node) -> int:
	if p == null or not p.has_method(&"magazine_rounds"):
		return 0
	return int(p.call(&"magazine_rounds", _gun_id))


# ---- MODEL ------------------------------------------------------------------------------

func _model_name() -> String:
	return "GunModel_" + String(_gun_id)     # Gun Attachments' profile "fp_model"


func _load_model(glb: String) -> Node3D:
	var own := String(get_script().resource_path).get_base_dir()
	var file := own.path_join(glb)
	if glb == "" or (not FileAccess.file_exists(file) and not ResourceLoader.exists(file)):
		_err("%s not found next to main.gd - the %s looks like the game's %s" % [glb, _display_name(), String(_cfg.base)])
		return null
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_buffer(FileAccess.get_file_as_bytes(file), own, state)
	if err != OK:
		_err("glb parse failed (%d) at %s" % [err, file])
		return null
	var scene := doc.generate_scene(state) as Node3D
	if scene == null:
		_err("glb produced no scene: " + file)
		return null
	scene.name = _model_name()
	_game_look(scene)
	_log("model loaded from: " + file)
	return scene


# The game's gun shading (RetroStyle) with the model's own (64-256 px, 16-colour) textures, no shadows,
# like the game's guns. RetroStyle.textured_material keys its cache by the texture's file, which
# runtime-loaded textures don't have, so the material is built here (as Gun Attachments does).
func _game_look(model: Node) -> void:
	var shader: Shader = RetroStyle.get_surface_shader() if RetroStyle != null else null
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if shader == null or mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var src := mi.get_active_material(i) as BaseMaterial3D
			if src == null or src.albedo_texture == null:
				continue
			var key := src.albedo_texture.get_instance_id()
			var mat: ShaderMaterial = _retro_cache.get(key)
			if mat == null:
				mat = ShaderMaterial.new()
				mat.shader = shader
				mat.set_shader_parameter(&"albedo_color", Color.WHITE)
				mat.set_shader_parameter(&"albedo_texture", src.albedo_texture)
				mat.set_shader_parameter(&"uv_tiling", Vector2.ONE)
				mat.set_shader_parameter(&"emission_strength", 0.0)
				mat.set_shader_parameter(&"emission_color", Color.WHITE)
				mat.set_shader_parameter(&"ambient_floor", 0.18)
				_retro_cache[key] = mat
			mi.set_surface_override_material(i, mat)


func _model_cfg(key: String, fallback: Vector3) -> Vector3:
	var v: Variant = (_cfg.get("model", {}) as Dictionary).get(key, fallback)
	return v if v is Vector3 else fallback


# In the hand and on the ground: barrel along +Z, the hand point where the game's gun has its grip,
# the bore on the height of the base gun's muzzle, a Muzzle marker at the model's muzzle.
func _build_held_scene() -> PackedScene:
	if _template == null:
		return null
	var fit: Dictionary = FIT[String(_cfg.base)]
	var root := Node3D.new()
	root.name = "ModGun_" + String(_gun_id)
	var held := _load_own(HELD_SCRIPT)
	if held != null:
		root.set_script(held)
		root.set(&"flash_scale", float((BASES[String(_cfg.base)] as Dictionary).flash))
	if String(_cfg.get("clips", "")) != "":     # v0.29.0: its parts move in other players' hands (held_parts.gd)
		root.set_meta(&"ga_held", {"clips": String(get_script().resource_path).get_base_dir().path_join(String(_cfg.clips)), "mag": ["mag"],
			"secs": {"pistol": 1.867, "rifle": 2.1, "shotgun": 1.333}[String(_cfg.base)], "cycle": float(_cfg.get("cooldown", 1.0)), "bolt_at": Works.HAND_START})
	var model := _template.duplicate() as Node3D
	model.name = "Model"
	var basis := Basis(Vector3.UP, PI)                  # turn round: barrel to +Z
	var hand := _model_cfg("hand", Vector3.ZERO)
	var muzzle_y := float((fit.held_muzzle as Vector3).y)
	var at := Vector3(0.0, muzzle_y + hand.y, float(fit.hand_z)) + HELD_OFFSET   # the hand point's place
	model.transform = Transform3D(basis, at - basis * hand)
	root.add_child(model)
	var muzzle := Marker3D.new()
	muzzle.name = "Muzzle"
	muzzle.position = model.transform * Vector3.ZERO
	root.add_child(muzzle)
	_own_all(root, root)
	var packed := PackedScene.new()
	var err := packed.pack(root)
	root.free()
	if err != OK:
		_err("%s scene pack failed (%d)" % [_display_name(), err])
		return null
	return packed


# v0.17: its own rounds on the ground: the ammo model ("own_ammo" glb: metres, base at y 0), x world_scale.
func _build_ammo_scene() -> PackedScene:
	if _ammo_template == null:
		return null
	var spec: Dictionary = _cfg.get("own_ammo", {})
	var root := Node3D.new()
	root.name = "ModAmmo_" + String(spec.get("id", ""))
	var model := _ammo_template.duplicate() as Node3D
	model.name = "Model"
	model.scale = Vector3.ONE * float(spec.get("world_scale", 1.0))
	root.add_child(model)
	_own_all(root, root)
	var packed := PackedScene.new()
	var err := packed.pack(root)
	root.free()
	if err != OK:
		_err("%s rounds scene pack failed (%d)" % [_display_name(), err])
		return null
	return packed


func _own_all(node: Node, owner_node: Node) -> void:
	for c in node.get_children():
		c.owner = owner_node
		_own_all(c, owner_node)


# First person: measures the base gun on the arms' gun bone (its length, its muzzle), scales the model
# by that length over the base gun's real length, puts the model's hand point as far behind the base
# gun's muzzle as the grip is in the hand and its bore on the base gun's bore line, then hides the
# base gun. Works in the bone's own space, so it follows every animation. Keeps the base gun if
# anything is missing or looks wrong.
func _fit_fp(view: Node3D) -> bool:
	var skel := view.call(&"gun_skeleton") as Skeleton3D if view.has_method(&"gun_skeleton") else null
	var model_root := view.get("_model") as Node3D
	if skel == null or model_root == null:
		_err("first person: no gun bone in the %s arms - showing the game's %s" % [String(_cfg.base), String(_cfg.base)])
		return false
	var bone := skel.find_bone(GUN_BONE)
	if bone < 0:
		_err("first person: no %s bone - showing the game's %s" % [GUN_BONE, String(_cfg.base)])
		return false
	var bone_inv := (skel.global_transform * skel.get_bone_global_pose(bone)).affine_inverse()
	var box := AABB()
	var have := false
	var stock_parts: Array[MeshInstance3D] = []
	for node in model_root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null or _arm_mesh(mi):
			continue
		if (_cfg.get("keep_base", []) as Array).any(func(w: String) -> bool: return String(mi.name).to_lower().begins_with(w)):
			continue                    # v0.37.0: a loose shell of the game's that this gun uses too
		stock_parts.append(mi)          # every part of the base gun is hidden, even ones on other bones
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
		_err("first person: could not measure the game's %s - showing it instead" % String(_cfg.base))
		return false
	var muzzle: Vector3 = marker.position if marker.get_parent() is BoneAttachment3D else bone_inv * marker.global_position
	var size := box.size
	var center := box.get_center()
	var long_i := box.get_longest_axis_index()
	var base_len := size[long_i]
	var fit: Dictionary = FIT[String(_cfg.base)]
	var s := base_len / float(fit.real_len) * FP_SCALE_MULT
	if base_len < 0.0001 or absf(s - 1.0) > MAX_FP_SCALE_ERR * 4.0:
		_err("first person: the game's %s measures %.3f long (scale %.3f) - showing it instead" % [String(_cfg.base), base_len, s])
		return false
	var others: Array[int] = []
	for i in 3:
		if i != long_i:
			others.append(i)
	var up_i: int = others[0] if size[others[0]] >= size[others[1]] else others[1]
	var fwd_sign := 1.0 if muzzle[long_i] >= center[long_i] else -1.0
	var up_sign := 1.0 if muzzle[up_i] >= center[up_i] else -1.0   # the barrel sits above the grip
	var fwd := Vector3.ZERO
	fwd[long_i] = fwd_sign
	var up := Vector3.ZERO
	up[up_i] = up_sign
	var right := up.cross(-fwd)
	var basis := Basis(right, up, -fwd).scaled(Vector3.ONE * s)
	var hand := _model_cfg("hand", Vector3.ZERO)
	var grip_back := (float((fit.held_muzzle as Vector3).z) - float(fit.hand_z)) / float(fit.real_len) * base_len
	var target := muzzle - fwd * grip_back + up * hand.y * s       # the base gun's grip, on its bore line
	var origin := target - basis * (hand + FP_OFFSET - _model_cfg("sit", Vector3.ZERO))    # v0.38.0 sit: moved in the hands (metres)
	var mount := BoneAttachment3D.new()
	mount.name = "ModGunMount"
	skel.add_child(mount)
	mount.bone_name = GUN_BONE
	var model := _template.duplicate() as Node3D
	model.transform = Transform3D(basis, origin)
	mount.add_child(model)
	_fp_model = model
	_setup_mag(model)
	for mi in stock_parts:
		mi.visible = false
	if marker.get_parent() is BoneAttachment3D:
		marker.position = model.transform * Vector3.ZERO   # the flash at the model's muzzle
	_log("first person: fitted to the game's %s (its length %.3f, axis %d%s, up %d%s, scale %.3f, grip %.3f behind its muzzle)" % [
		String(_cfg.base), base_len, long_i, "+" if fwd_sign > 0.0 else "-", up_i, "+" if up_sign > 0.0 else "-", s, grip_back])
	return true


# The arms, not the shotgun's pump: that is called Forearm_Mesh (v0.28.0: it stayed on the Sawn-Off).
func _arm_mesh(mi: MeshInstance3D) -> bool:
	return String(mi.name).to_lower().replace("forearm", "").contains("arm")


# ---- ITS OWN CLIPS (first person, v0.25; v0.26: in own_clips.gd, shared with the other guns) ---------
# "clips": a json next to the gun's main.gd (own_clips.gd says what is in it).
const OwnClips := preload("res://mods/gun_attachments/guns/own_clips.gd")
const Works := preload("res://mods/gun_attachments/guns/works.gd")

var _cover := {}                         # v0.26.1: the feed cover that opens in the reload (the LMG's)
var _works: Works = null                 # v0.38.0: a cylinder, a bow string, a bolt worked after the shot (works.gd)
var _shells := {}                        # v0.28.0: the cartridges the hand puts in (the Sawn-Off's)
var _bolt := {}                          # v0.27.0: the bolt pulled in the reload and the draw (the SMG's)

func _install_clips(view: Node3D) -> void:
	_cover = {}
	_bolt = {}
	_shells = {}
	_works = null
	var file := String(_cfg.get("clips", ""))
	if file != "":
		var data := OwnClips.install(view, String(get_script().resource_path).get_base_dir().path_join(file), _display_name(), _fp_model, _log, _err)
		_cover = OwnClips.follow_cover(view, _fp_model, data)
		_bolt = OwnClips.follow_bolt(view, _fp_model, data)
		_shells = OwnClips.follow_shells(view, _fp_model, data)
		if data.has("layer") or _cfg.has("spin") or _cfg.has("string"):
			_works = Works.new()
			_works.setup(view, _fp_model, data, _cfg)


# ---- SIGHTS (first person) ------------------------------------------------------------------------

func _tick_sight(view: Node3D, aim_t: float, delta: float) -> void:
	if not ALIGN_SIGHT or _fp_model == null or not is_instance_valid(_fp_model) or not ("_rest_position" in view):
		return
	var sight: Variant = (_cfg.get("model", {}) as Dictionary).get("sight", {})
	if not (sight is Dictionary) or not (sight as Dictionary).has("rear") or not (sight as Dictionary).has("front"):
		return
	var optic: Variant = view.get_meta(OPTIC_META) if view.has_meta(OPTIC_META) else null
	if optic is Dictionary and is_instance_valid((optic as Dictionary).get("model")):
		# Gun Attachments lines its optic up and sets the pose itself, from the view's own rest pose
		if _sight_mine:
			_sight_mine = false
			_line.reset()
			view.set(&"_rest_position", _rest_pos0)
			view.set(&"_rest_rotation", _rest_rot0)
		return
	_sight_mine = true
	var si := sight as Dictionary
	var known: bool = _line.fix != null
	var xf := _line.pose(view, _fp_model, si.rear, si.front, _rest_pos0, _rest_rot0, aim_t, delta, {"raise": SIGHT_RAISE,
		"drop": float(si.get("ads_drop", 0.0)), "push": float(si.get("ads_push", 0.0)), "max_deg": MAX_SIGHT_FIX_DEG, "max_m": MAX_SIGHT_FIX_M})
	if not known and _line.fix != null:
		if not _line.fix:
			_err("sight: the %s: %s - keeping the game's aim pose" % [_display_name(), _line.error])
		else:
			_log("sight: lined up the %s's sights (turned %.2f deg, moved %.3f m)" % [_display_name(), _line.turn_deg, _line.moved])
	SightLine.put(view, xf)


# ---- MAGAZINE IN THE RELOAD (first person) ---------------------------------------------------------

# Puts the model's magazine parts on a pivot at the top of the magazine (y up, as in the model).
func _setup_mag(model: Node3D) -> void:
	_mag_pivot = null
	_mag_follow = {}
	if not MAG_FOLLOW:
		return
	var parts: Array[MeshInstance3D] = []
	var xf: Array[Transform3D] = []
	var box := AABB()
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		var n := String(mi.name).to_lower()
		if mi.mesh == null or not n.contains("mag") or _skipped(n, MAG_SKIP):
			continue
		var t := mi.transform
		var up := mi.get_parent()
		while up != null and up != model:
			if up is Node3D:
				t = (up as Node3D).transform * t
			up = up.get_parent()
		var a := mi.mesh.get_aabb()
		for i in 8:
			var pt := t * a.get_endpoint(i)
			box = AABB(pt, Vector3.ZERO) if parts.is_empty() and i == 0 else box.expand(pt)
		parts.append(mi)
		xf.append(t)
	if parts.is_empty():
		return
	var top := Vector3(box.get_center().x, box.end.y, box.get_center().z)
	var pivot := Node3D.new()
	pivot.name = "ReloadPivot"
	pivot.transform = Transform3D(Basis.IDENTITY, top)
	model.add_child(pivot)
	for i in parts.size():
		parts[i].get_parent().remove_child(parts[i])
		pivot.add_child(parts[i])
		parts[i].transform = pivot.transform.affine_inverse() * xf[i]
	_mag_pivot = pivot
	_mag_base = pivot.transform
	_mag_h = maxf(box.size.y, 0.01)


func _skipped(n: String, words: Array) -> bool:
	for word: String in words:
		if n.contains(word):
			return true
	return false


func _tick_mag(view: Node3D) -> void:
	if _mag_pivot == null or not is_instance_valid(_mag_pivot):
		return
	var playing := bool(view.get(&"_busy")) and StringName(view.get(&"_oneshot")) == &"reload"
	if playing and _mag_follow.is_empty():
		_mag_follow = _mag_start(view)
	elif not playing and not _mag_follow.is_empty():
		_mag_end()
	if not _mag_follow.is_empty() and bool(_mag_follow.get("ok", false)):
		_mag_step()


func _mag_end() -> void:
	if _mag_pivot != null and is_instance_valid(_mag_pivot):
		_mag_pivot.transform = _mag_base
	_mag_follow = {}


# How this reload moves the magazine: {"ok": false} if it stays in the gun.
func _mag_start(view: Node3D) -> Dictionary:
	var out := {"ok": false}
	if not view.has_method(&"gun_skeleton") or _fp_model == null or not is_instance_valid(_fp_model):
		return out
	var gskel := view.call(&"gun_skeleton") as Skeleton3D
	if gskel == null:
		return out
	var gbone := gskel.find_bone(GUN_BONE)
	if gbone < 0:
		return out
	var clip := float(view.call(&"clip_length", &"reload")) if view.has_method(&"clip_length") else 0.0
	out = {"ok": true, "gskel": gskel, "gbone": gbone, "hx": _fp_model.transform, "state": 0,
		"start": Time.get_ticks_msec() / 1000.0, "clip": clip if clip > 0.05 else 2.0}
	for b in gskel.get_bone_count():
		var n := gskel.get_bone_name(b).to_lower()
		if b == gbone or not n.contains("mag") or _skipped(n, MAG_SKIP):
			continue
		out["mode"] = "bone"
		out["skel"] = gskel
		out["bone"] = b
		out["rest"] = _bone_in_gun(out, gskel, b)
		_mag_say("the magazine follows the reload on the gun's magazine bone (%s)" % gskel.get_bone_name(b))
		return out
	var model_root: Node = view.get(&"_model") as Node if view.get(&"_model") is Node else view
	for node: Node in model_root.find_children("*", "Skeleton3D", true, false):
		var skel := node as Skeleton3D
		for b in skel.get_bone_count():
			var n := skel.get_bone_name(b).to_lower()
			if not n.contains("hand") or not _is_left(n) or _skipped(n, HAND_SKIP):
				continue
			var hx := out.hx as Transform3D
			var share := float(MAG_GRAB.get(String(_cfg.base), 0.55))
			out["mode"] = "hand"
			out["skel"] = skel
			out["bone"] = b
			out["grab"] = hx * _mag_base * Vector3(0.0, -_mag_h * share, 0.0)
			out["h"] = maxf((hx.basis * Vector3(0.0, _mag_h, 0.0)).length(), 0.0001)
			out["prev_d"] = INF
			_mag_say("the magazine follows the reload in the left hand (%s)" % skel.get_bone_name(b))
			return out
	_mag_say("no magazine bone or left hand found - the magazine stays in the gun while reloading")
	return {"ok": false}


func _mag_say(text: String) -> void:
	if text != _mag_note:
		_mag_note = text
		_log("first person: " + text)


func _is_left(n: String) -> bool:
	if n.contains("left"):
		return true
	var parts := n.replace(".", "_").replace("-", "_").replace(" ", "_").replace(":", "_").split("_", false)
	return parts.has("l") or n.ends_with("handl") or n.begins_with("lhand")


# A bone's pose in the gun bone's space (where the model is), now.
func _bone_in_gun(fl: Dictionary, skel: Skeleton3D, bone: int) -> Transform3D:
	var gskel := fl.gskel as Skeleton3D
	var g := gskel.global_transform * gskel.get_bone_global_pose(int(fl.gbone))
	return g.affine_inverse() * (skel.global_transform * skel.get_bone_global_pose(bone))


# One frame of the reload (Gun Attachments' rules for its magazines): with the bone exactly; with the
# hand from when it comes closest and starts to move off, easing back into the gun as it returns.
func _mag_step() -> void:
	var fl := _mag_follow
	if not is_instance_valid(fl.get("skel")) or not is_instance_valid(fl.get("gskel")):
		_mag_pivot.transform = _mag_base
		return
	var t := (Time.get_ticks_msec() / 1000.0 - float(fl.start)) / float(fl.clip)
	var move := Transform3D.IDENTITY
	var now := _bone_in_gun(fl, fl.skel as Skeleton3D, int(fl.bone))
	if String(fl.mode) == "bone":
		move = now * (fl.rest as Transform3D).affine_inverse()
	else:
		var h := float(fl.h)
		var state := int(fl.state)
		if state == 0:
			var d := now.origin.distance_to(fl.grab as Vector3)
			if t >= 0.02 and t < 0.85 and d <= h * 1.1 and d > float(fl.prev_d) + h * 0.002 and fl.has("prev"):
				fl["held"] = (fl.prev as Transform3D).affine_inverse()
				fl["state"] = 1
				state = 1
			fl["prev_d"] = d
			fl["prev"] = now
		if state == 1:
			move = now * (fl.held as Transform3D)
			var away := (move * (fl.grab as Vector3)).distance_to(fl.grab as Vector3)
			if away > h * 0.8:
				fl["far"] = true
			if bool(fl.get("far", false)):
				var w := clampf(1.0 - (away - h * 0.05) / (h * 0.7), 0.0, 1.0)
				w = w * w * (3.0 - 2.0 * w)
				move = move.interpolate_with(Transform3D.IDENTITY, w)
				if away <= h * 0.06:
					fl["state"] = 2
					move = Transform3D.IDENTITY
	var hx := fl.hx as Transform3D
	_mag_pivot.transform = hx.affine_inverse() * move * hx * _mag_base


# ---- ICON -------------------------------------------------------------------------------------
# Draws the model once in a small off-screen viewport and keeps the picture as the item's icon.
# v0.17: like the game's own icons: the gun's left side, muzzle to the left and a little down, then
# icon_style.gd (small chunky pixels, muted). Its own rounds ("own_ammo"): turned and tipped so the
# top shows, saturated with a black outline like the game's ammo. Keeps the base icons if anything fails.

func _render_icon() -> void:
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	if _template != null:
		var raw_min := _model_cfg("min", Vector3(-0.05, -0.1, 0.0))
		var raw_max := _model_cfg("max", Vector3(0.05, 0.05, 0.3))
		var turn := Basis(Vector3.UP, deg_to_rad(90.0))    # barrel -Z -> -X (muzzle left), left side to the camera
		var gun := _template.duplicate() as Node3D
		gun.transform = Transform3D(turn, -(turn * ((raw_min + raw_max) * 0.5)))
		var pivot := Node3D.new()
		pivot.rotation_degrees = Vector3(0.0, 0.0, ICON_ANGLE_DEG)   # + tips the muzzle (at -X) down
		pivot.add_child(gun)
		var size := raw_max - raw_min
		var tex := await _shoot(pivot, _span(size.z, size.y, ICON_ANGLE_DEG), maxf(size.z, 0.05))
		if tex == null:
			_err("icon: the %s did not render - keeping the game's %s icon" % [_display_name(), String(_cfg.base)])
		else:
			_icon = _styled(tex, false)
			if _item != null:
				_item.set("icon", _icon)
			_log("icon: rendered the %s (%d px, game style %s)" % [_display_name(), ICON_PX, "on" if _style != null else "OFF"])
	if _ammo_template != null and is_inside_tree():
		await _render_ammo_icon()


func _render_ammo_icon() -> void:
	var spec: Dictionary = _cfg.get("own_ammo", {})
	var mn: Vector3 = spec.get("min", Vector3(-0.05, 0.0, -0.05))
	var mx: Vector3 = spec.get("max", Vector3(0.05, 0.1, 0.05))
	var mid := (mn + mx) * 0.5
	var b := Basis(Vector3.RIGHT, deg_to_rad(AMMO_ICON_PITCH)) * Basis(Vector3.UP, deg_to_rad(AMMO_ICON_YAW))
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for i in 8:                         # the turned box's outline on the screen
		var c := Vector3(mx.x if (i & 1) != 0 else mn.x, mx.y if (i & 2) != 0 else mn.y, mx.z if (i & 4) != 0 else mn.z)
		var q := b * (c - mid)
		lo = Vector2(minf(lo.x, q.x), minf(lo.y, q.y))
		hi = Vector2(maxf(hi.x, q.x), maxf(hi.y, q.y))
	var model := _ammo_template.duplicate() as Node3D
	model.position = -mid
	var pivot := Node3D.new()
	pivot.transform = Transform3D(b, Vector3.ZERO)
	pivot.add_child(model)
	var depth := maxf((mx - mn).length(), 0.05)
	var tex := await _shoot(pivot, maxf(hi.x - lo.x, hi.y - lo.y), depth)
	if tex == null:
		_err("icon: the %s did not render - keeping the game's icon for them" % String(spec.get("name", "rounds")))
		return
	_ammo_icon = _styled(tex, true)
	if _ammo_item != null:
		_ammo_item.set("icon", _ammo_icon)
	_log("icon: rendered the %s (%d px)" % [String(spec.get("name", "rounds")), ICON_PX])


func _styled(tex: Texture2D, ammo: bool) -> Texture2D:
	if _style == null or tex == null:
		return tex
	var out: Variant = _style.call(&"styled", tex, ammo)
	return out as Texture2D if out is Texture2D else tex


func _span(length: float, height: float, deg: float) -> float:
	var a := absf(deg_to_rad(deg))
	return maxf(length * cos(a) + height * sin(a), length * sin(a) + height * cos(a))


func _shoot(subject: Node3D, span: float, depth: float) -> Texture2D:
	var vp := SubViewport.new()
	vp.name = "ModGunIcon_" + String(_gun_id)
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


# ---- HELPERS ----------------------------------------------------------------------------

func _display_name() -> String:
	return String(_cfg.get("display_name", _gun_id))


func _num(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, roundf(v)) else "%.1f" % v


func _local_player() -> Node:
	if not is_inside_tree():
		return null
	for p in get_tree().get_nodes_in_group(&"player"):
		if is_instance_valid(p) and bool(p.get("is_local")):
			return p
	return null


# A file next to the gun's main.gd, else in guns/ (the shared files), else Gun Attachments' own folder.
func _load_own(file: String) -> Script:
	var own := String(get_script().resource_path).get_base_dir()
	if own == "":
		_err("cannot find this gun's folder to load " + file)
		return null
	for dir: String in [own, own.get_base_dir(), own.get_base_dir().get_base_dir()]:
		var path := dir.path_join(file)
		if not FileAccess.file_exists(path) and not ResourceLoader.exists(path):
			continue
		var script := load(path) as Script
		if script == null or not script.can_instantiate():
			_err("%s did not load (see the game's log for the script error)" % path)
			return null
		return script
	_err("%s not found next to %s" % [file, own])
	return null


func _log(msg: String) -> void:
	if hood != null and hood.has_method(&"log_info"):
		hood.log_info(msg, _mod_id)
	print("[%s] " % _mod_id, msg)


func _err(msg: String) -> void:
	if hood != null and hood.has_method(&"log_error"):
		hood.log_error(msg, _mod_id)
	print("[%s] ERROR " % _mod_id, msg)
