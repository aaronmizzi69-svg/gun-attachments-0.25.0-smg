extends Node
## Gun Attachments (v0.11) - attachments for every gun a player can use, including mod guns such as
## the AR-15 and any copy of the game's pistol, rifle or shotgun. Slots in this version:
## MUZZLE (silencer, muzzle brake, flash hider, compensator, shotgun choke, muzzle booster and the
## home-made bottle suppressor), GRIP TAPE (every gun; grips go on over it), GRIP (hand stop,
## vertical, angled and skeleton grips), MAGAZINE (extended, drum, twin drum, fast, jungle, shell
## holder and the home-made magazine), LASER (laser pointer, green, rangefinder, IR and the
## home-made laser; LASER_KEY (L) switches it on and off, colours are picked in the gunsmith),
## STOCK (folding, recoil pad, pistol brace, skeleton, heavy, precision, home-made) and OPTIC
## (reflex, red dot, holographic, ACOG, sniper scope, home-made scope).
##
## How players get them:
## - Each attachment is an item ("att_<name>") sold by the black market dealer on its own
##   Attachments tab (shop_ext.gd).
## - Each one is unlocked in the planner's UPGRADES tab, in the MUZZLES, GRIPS, MAGAZINES and LASERS
##   columns (family bank).
##   Until then the dealer shows it as LOCKED, like the game's guns. The hand stop is unlocked from
##   the start ("unlocked"). Some stats differ per kind of gun ("stats_by_kind", muzzle booster).
## - The bottle suppressor is not sold: it is crafted in the inventory's Crafting tab ("recipe") and falls apart
##   after 30 shots ("wear_shots"; counted on the host, saved with the fittings).
## - With a gun in hand, MENU_KEY (U) opens the gunsmith screen (attach_window.gd): the gun in the
##   middle, a box for each slot around it, the gun's stats at the bottom left. Fitting an attachment
##   takes it out of your bag and puts it on that gun; taking it off puts it back in your bag (or on
##   the ground if the bag is full). Attachments stay on that gun (per player, per kind of gun) and
##   are saved with the game: if the game is not saved, the fitting is undone with the bag.
## - Which attachments fit which gun: "fits" per attachment (pistol / shotgun / rifle), and a gun
##   profile can narrow it ("allowed"). The AR-15 is its own weapon here: its suppressor always
##   counts as a silencer (profile "builtin"), so it has no muzzle slot.
##
## How it works:
## - Gun stats live on the game's shared ItemData, so nothing there is changed. Each player's
##   CombatController gets combat_ext.gd (keeping all its values), which fires a copy of the gun
##   item with the attachment stats, scales the camera kick (recoil), adds fire delay, and plays the
##   shot quieter or louder with less or no flash. NPCs and police hear shots according to the
##   attachments (see mute_begin).
## - The model is fitted at the gun's muzzle: in first person (the game's gun views and the AR-15's),
##   in other players' hands, in third person and on the gunsmith screen. The flash moves to its front.
## - The host decides: fitting is asked of the host, which checks the gun and the attachment are in
##   the player's bag, moves the item and sends every player what everyone has fitted. In co-op every
##   player needs this mod. The host keeps everyone's fittings (by account) in SAVE_FILE, written when
##   the game saves.
## - UPGRADES and dealer: the game's perk and stock lists are constants, so this mod uses the shared
##   "hood_mod_unlocks" add-ons (unlocks_*.gd, the same files the AR-15 ships) on Heists, the
##   planner's tree and the dealer. Whichever mod loads first installs them; both add their rows.
##
## Other mods: var ga = Engine.get_meta(&"gun_attachments_mod") if Engine.has_meta(&"gun_attachments_mod") else null
##   ga.register_gun(&"my_gun", {...})   see register_gun() for the profile keys.

const VERSION := "0.40.0"
const MOD_META := &"gun_attachments_mod"
const HMU_META := &"hood_mod_unlocks"
const COMBAT_SCRIPT := "res://scripts/gameplay/combat_controller.gd"
const HEISTS_SCRIPT := "res://scripts/autoload/heists.gd"
const NPC_SCRIPT := "res://scripts/npc/npc.gd"
const TREE_SCRIPT := "res://scripts/ui/perk_tree_view.gd"
const SHOP_SCRIPT := "res://scripts/ui/shop_window.gd"
const COMBAT_EXT := "combat_ext.gd"
const FLASH_EXT := "quiet_flash.gd"
const WINDOW_SCRIPT := "attach_window.gd"
const WINDOW_ID := &"ga_gunsmith"        # 0.17.3: was "gun_attachments", the id Reshape Arms' T window takes too
const SHOP_EXT := "shop_ext.gd"
const HMU_HEISTS := "unlocks_heists.gd"
const HMU_TREE := "unlocks_tree.gd"
const HMU_DEALER := "unlocks_dealer.gd"
const CRAFT_TAB := "crafting_tab.gd"    # v0.17: the inventory's Crafting tab
const CRAFT_OVER := "crafting_over.gd"  # v0.36.0: Crafting over another mod's inventory screen (Reshape UI)
const CRAFT_GLYPH := "crafting_glyph.png"  # its tab's picture (made for this mod)
const KEY_HINTS := "key_hints.gd"      # v0.17: "[L] Laser off" / "[V] Zoom in" in the game's key-hint list
const SAVE_FILE := "user://gun_attachments.json"
const SAVE_VERSION := 3                # v3 keeps worn-out counts too; v2 files still load

# ---- KEYS ---------------------------------------------------------------------------------
const MENU_KEY := KEY_U                 # unbound in HOOD 0.14.38 (V is the AR-15's zoom)
const LASER_KEY := KEY_L                # laser on / off (unbound in HOOD 0.14.38)
const ZOOM_KEY := KEY_V                 # v0.17: an optic with "zooms" (the ACOG: 2x / 4x); V is unbound in HOOD 0.14.38
# Third person: guns are moved in the hand so the hand closes round the gun's pistol grip (found
# from the gun's shape; a profile can set "hold_point").
const HOLD_BY_GRIP := true
const HOLD_MAX_SHIFT := 0.35            # never moves a gun more than this share of its length

# ---- SLOTS -----------------------------------------------------------------------------------
const SLOTS: Array[String] = ["muzzle", "grip", "tape", "magazine", "laser", "stock", "optic"]   # slots that take attachments in this version
const LAYOUT_SLOTS: Array[String] = ["muzzle", "laser", "optic", "stock", "grip", "tape", "magazine"]
const SLOT_NAMES := {
	"muzzle": "Muzzle", "laser": "Laser", "optic": "Optic",
	"stock": "Stock", "grip": "Grip", "tape": "Grip Tape", "magazine": "Magazine",
	"switch": "Switch",                 # v0.19: Reshape Arms' Glock switch (only on its guns)
	"peq": "PEQ Laser",                 # v0.21: Reshape Arms 3.1's PEQ on its AR-type guns
}

# ---- ATTACHMENTS -------------------------------------------------------------------------------
# stats: damage, range, spread, recoil, loudness, npc_hearing, police_hearing, flash are multipliers
# (1.0 = no change); fire_delay is seconds added between shots.
# "fits": the kinds of gun it goes on (pistol, shotgun, rifle). A gun profile can narrow it.
# Model: "axis" runs from the back (the end on the barrel) to the front, in the .glb as loaded.
# "insert" is the share of its length that sits over the barrel. "length" is metres per kind of gun.
# Prices: v0.17, jo's list (unlock in UPGRADES; buy at the black market = 5% of the unlock, rounded to $10).
const BASE_ATTACHMENTS := {
	"flash_hider": {
		"slot": "muzzle",
		"name": "Flash Hider",
		"blurb": "No muzzle flash. 15% less recoil. Shots 5% louder (heard 5% further).",
		"fits": ["pistol", "rifle"],   # v0.17: pistols too
		"unlock_price": 2000,             # v0.17 (jo's list)
		"buy_price": 100,                 # v0.17: 5% of the unlock price
		"model": "models/muzzle/flash_hider.glb",
		"axis": Vector3(0.0, -1.0, 0.0),
		"insert": 0.1,
		"length": {"pistol": 0.055, "rifle": 0.076, "shotgun": 0.09},
		"stats": {"flash": 0.0, "recoil": 0.85, "loudness": 1.05, "npc_hearing": 1.05, "police_hearing": 1.05},
	},
	"compensator": {
		"slot": "muzzle",
		"name": "Compensator",
		"blurb": "20% less recoil, 20% less bullet spread. 10% less range; shots 15% louder (heard 15% further).",
		"fits": ["rifle"],
		"unlock_price": 7000,             # v0.17 (jo's list)
		"buy_price": 350,                 # v0.17: 5% of the unlock price
		"model": "models/muzzle/compensator.glb",
		"axis": Vector3(0.0, 0.0, 1.0),
		"insert": 0.1,
		"length": {"pistol": 0.055, "rifle": 0.074, "shotgun": 0.088},
		"stats": {"recoil": 0.8, "spread": 0.8, "range": 0.9, "loudness": 1.15, "npc_hearing": 1.15, "police_hearing": 1.15},
	},
	"muzzle_brake": {
		"slot": "muzzle",
		"name": "Muzzle Brake",
		"blurb": "25% less bullet spread, 5% more damage. Shots are 25% louder (heard 25% further) and 0.05 s slower (0.02 s on automatic guns). Automatic guns: 5% more recoil.",
		"fits": ["pistol", "shotgun", "rifle"],
		"unlock_price": 9000,             # v0.17 (jo's list)
		"buy_price": 450,                 # v0.17: 5% of the unlock price
		"model": "models/muzzle/muzzle_brake.glb",
		"axis": Vector3(0.0, 0.0, 1.0),
		"insert": 0.12,
		"length": {"pistol": 0.05, "rifle": 0.065, "shotgun": 0.08},
		"stats": {"loudness": 1.25, "npc_hearing": 1.25, "police_hearing": 1.25, "spread": 0.75, "fire_delay": 0.05, "damage": 1.05},
		"stats_auto": {"recoil": 1.05, "fire_delay": -0.03},  # on top, on automatic guns (rifle, AR-15, ...)
	},
	"silencer": {
		"slot": "muzzle",
		"name": "Silencer",
		"blurb": "Shots at 25% volume. Neither people nor police hear them. 5% less damage, 5% less range, 8% more spread.",
		"fits": ["pistol", "shotgun", "rifle"],
		"unlock_price": 150000,             # v0.17 (jo's list)
		"buy_price": 7500,                 # v0.17: 5% of the unlock price
		"model": "models/muzzle/silencer.glb",
		"axis": Vector3(0.0, 0.0, 1.0),
		"insert": 0.07,                 # the thread stub at its back
		"length": {"pistol": 0.15, "rifle": 0.18, "shotgun": 0.2},
		"stats": {"loudness": 0.25, "npc_hearing": 0.0, "police_hearing": 0.0, "range": 0.95, "spread": 1.08, "flash": 0.15, "damage": 0.95},
	},
	"shotgun_choke": {
		"slot": "muzzle",
		"name": "Shotgun Choke",
		"blurb": "Tighter shot: 30% less pellet spread, 10% more range, 5% less damage per pellet.",
		"fits": ["shotgun"],
		"unlock_price": 3000,             # v0.17 (jo's list)
		"buy_price": 150,                 # v0.17: 5% of the unlock price
		"model": "models/muzzle/shotgun_choke.glb",     # made for this mod (extended, ported)
		"axis": Vector3(0.0, 0.0, 1.0),
		"insert": 0.0,
		"length": {"pistol": 0.05, "rifle": 0.05, "shotgun": 0.055},
		"stats": {"spread": 0.7, "range": 1.1, "damage": 0.95},
	},
	"muzzle_booster": {
		"slot": "muzzle",
		"name": "Muzzle Booster",
		"blurb": "Faster fire rate, more kick, 5% less bullet spread. Pistols: 15% faster, 15% more recoil. Rifles: 7% faster, 10% more recoil. Shots 10% louder (heard 10% further).",
		"fits": ["pistol", "rifle"],
		"unlock_price": 5000,             # v0.17 (jo's list)
		"buy_price": 250,                 # v0.17: 5% of the unlock price
		"model": "models/muzzle/muzzle_booster.glb",
		"axis": Vector3(0.0, 0.0, 1.0),   # rebuilt model: the collar (back) is at z=0, front at +Z
		"insert": 0.08,
		"length": {"pistol": 0.07, "rifle": 0.085, "shotgun": 0.09},
		# a 15% boost means more to a pistol's slow trigger than 7% does to a rifle's
		"stats": {"fire_rate": 1.07, "recoil": 1.1, "loudness": 1.1, "npc_hearing": 1.1, "police_hearing": 1.1, "spread": 0.95},
		"stats_by_kind": {
			"pistol": {"fire_rate": 1.15, "recoil": 1.15, "loudness": 1.1, "npc_hearing": 1.1, "police_hearing": 1.1, "spread": 0.95},
			"rifle": {"fire_rate": 1.07, "recoil": 1.1, "loudness": 1.1, "npc_hearing": 1.1, "police_hearing": 1.1, "spread": 0.95},
		},
	},
	# CRAFTED, not sold: unlocked, then made in the inventory's Crafting tab ("recipe"); "wear_shots" = it falls
	# apart after that many shots (it is thrown away if taken off after a shot).
	"bottle_suppressor": {
		"slot": "muzzle",
		"name": "Bottle Suppressor",
		"blurb": "A cut plastic bottle taped on. Shots at half volume, heard half as far (people too). Half the flash, 10% more spread, 5% less range. Falls apart after 30 shots.",
		"fits": ["pistol", "shotgun", "rifle"],
		"unlock_price": 200,             # v0.17 (jo's list)
		"buy_price": 0,                   # crafted: not sold
		"sell_value": 5,
		"model": "models/muzzle/bottle_suppressor.glb",  # made for this mod
		"axis": Vector3(0.0, 0.0, 1.0),
		"insert": 0.1,                  # the tape that wraps the barrel
		"length": {"pistol": 0.13, "rifle": 0.16, "shotgun": 0.17},
		"stats": {"loudness": 0.5, "npc_hearing": 0.5, "police_hearing": 0.5, "flash": 0.5, "spread": 1.1, "range": 0.95},
		"wear_shots": 30,
		"recipe": {"inputs": {"water_bottle": 1, "plastic_shard": 2}, "time": 2.0},
	},
	# GRIPS: "up" and "forward" are the model's own directions (top = where it clamps on), "height"
	# is metres from its top to its bottom per kind of gun. "model": "" = nothing to show.
	"hand_stop": {
		"slot": "grip",
		"name": "Hand Stop",
		"blurb": "A small ledge your hand pushes against: 8% less recoil, 5% less bullet spread.",
		"fits": ["pistol", "shotgun"],  # not rifles (no downside would be too strong there)
		"unlock_price": 3000,             # v0.17 (jo's list)
		"buy_price": 150,                 # v0.17: 5% of the unlock price
		"model": "models/grip/hand_stop.glb",           # made for this mod
		"up": Vector3(0.0, 1.0, 0.0),
		"forward": Vector3(0.0, 0.0, 1.0),
		"height": {"pistol": 0.016, "rifle": 0.024, "shotgun": 0.024},
		"stats": {"recoil": 0.92, "spread": 0.95},
	},
	"vertical_grip": {
		"slot": "grip",
		"name": "Vertical Grip",
		"blurb": "20% less recoil, 5% more bullet spread.",
		"fits": ["rifle"],
		"unlock_price": 7000,             # v0.17 (jo's list)
		"buy_price": 350,                 # v0.17: 5% of the unlock price
		"model": "models/grip/vertical_grip.glb",
		"up": Vector3(0.0, 1.0, 0.0),
		"forward": Vector3(0.0, 0.0, 1.0),
		"height": {"rifle": 0.068, "shotgun": 0.068},
		"stats": {"recoil": 0.8, "spread": 1.05},
	},
	"angled_grip": {
		"slot": "grip",
		"name": "Angled Grip",
		"blurb": "10% less recoil, 10% less bullet spread, 5% quicker reload. 10% slower fire rate.",
		"fits": ["rifle", "shotgun"],
		"unlock_price": 4000,             # v0.17 (jo's list)
		"buy_price": 200,                 # v0.17: 5% of the unlock price
		"model": "models/grip/angled_grip.glb",
		"up": Vector3(0.0, 1.0, 0.0),
		"forward": Vector3(0.0, 0.0, 1.0),
		"height": {"rifle": 0.05, "shotgun": 0.05},
		"stats": {"recoil": 0.9, "spread": 0.9, "reload": 0.95, "fire_rate": 0.9},
	},
	"skeleton_grip": {
		"slot": "grip",
		"name": "Skeleton Grip",
		"blurb": "10% faster fire rate, 5% quicker reload. 5% more recoil, 5% more bullet spread.",
		"fits": ["rifle", "shotgun"],
		"unlock_price": 12000,             # v0.17 (jo's list)
		"buy_price": 600,                 # v0.17: 5% of the unlock price
		"model": "models/grip/skeleton_grip.glb",
		"up": Vector3(0.0, 1.0, 0.0),
		"forward": Vector3(1.0, 0.0, 0.0),
		"height": {"rifle": 0.06, "shotgun": 0.06},
		"stats": {"recoil": 1.05, "spread": 1.05, "reload": 0.95, "fire_rate": 1.1},
	},
	# v0.37.0: three more grips
	"stubby_grip": {
		"slot": "grip",
		"name": "Stubby Grip",
		"blurb": "A short, fat grip: 12% less recoil, and you walk 3% faster with the gun out.",
		"fits": ["rifle", "shotgun"],
		"unlock_price": 5000,
		"buy_price": 250,
		"model": "models/grip/stubby_grip.glb",
		"up": Vector3(0.0, 1.0, 0.0),
		"forward": Vector3(0.0, 0.0, 1.0),
		"height": {"rifle": 0.056, "shotgun": 0.056},
		"stats": {"recoil": 0.88, "move_speed": 1.03},
	},
	# "braced": more on top while you crouch and stay still (its legs swing down then)
	"bipod": {
		"slot": "grip",
		"name": "Bipod",
		"blurb": "Crouch and stay still and its legs swing down: 45% less recoil and 40% less bullet spread. Standing it only weighs: aiming in 8% slower.",
		"fits": ["rifle"],
		"unlock_price": 10000,
		"buy_price": 500,
		"model": "models/grip/bipod.glb",
		"up": Vector3(0.0, 1.0, 0.0),
		"forward": Vector3(0.0, 0.0, 1.0),
		"height": {"rifle": 0.026},
		"braced": {"recoil": 0.55, "spread": 0.6},
		"stats": {"aim_speed": 0.92},
	},
	# CRAFTED: 2 plastic shards + 1 metal scrap
	"homemade_grip": {
		"slot": "grip",
		"name": "Home-made Grip",
		"blurb": "A sawn-off broom handle in two hose clamps: 10% less recoil, 5% more bullet spread.",
		"fits": ["rifle", "shotgun"],
		"unlock_price": 500,
		"buy_price": 0,
		"model": "models/grip/homemade_grip.glb",
		"up": Vector3(0.0, 1.0, 0.0),
		"forward": Vector3(0.0, 0.0, 1.0),
		"height": {"rifle": 0.070, "shotgun": 0.070},
		"sell_value": 5,
		"stats": {"recoil": 0.9, "spread": 1.05},
		"recipe": {"inputs": {"metal_scrap": 1, "plastic_shard": 2}, "time": 2.0},
	},
	"grip_tape": {
		"slot": "tape",                 # its own slot: grips go on over it (v0.8: a grip needs tape on)
		"category": "grip",             # shown with the grips (UPGRADES column, dealer page)
		"name": "Grip Tape",
		"blurb": "Stippled tape on the gun's grip: 10% less recoil. Grips go on over grip tape (the Grip slot opens once it is on); with a grip on, the grip's stats replace the tape's.",
		"fits": ["pistol", "shotgun", "rifle"],
		"unlock_price": 3000,             # v0.17 (jo's list)
		"buy_price": 150,                 # v0.17: 5% of the unlock price
		"model": "",                    # tape on the grip: nothing to show
		"stats": {"recoil": 0.9},
	},
	# MAGAZINES (v0.8). "models": one per kind of gun, each with its origin at the magazine's top (the
	# end that goes in the gun), body along -Y, forward +Z, at real size: the mod matches it to the
	# gun's own magazine (MAG_REF). "mount": where it goes per kind: "well" (the magazine's place),
	# "tube" (shotgun: the front of the tube under the barrel), "side" (shotgun: side of the receiver).
	# "mag" = x the rounds (rounded up), "rounds" = rounds per kind; "jam" = chance a shot jams;
	# "flip_reload" = every second reload takes this share of the time; "anim" / "flip_anim" /
	# "jam_anim" = animations in mag_anims.json (per kind, or one for all).
	# "model" (+ "axis") is the one shown in the bag, on the ground and on icons.
	"extended_mag": {
		"slot": "magazine",
		"name": "Extended Mag",
		"blurb": "40% more rounds (rounded up): pistol 17, rifle 42, shotgun 9. 10% slower reload.",
		"fits": ["pistol", "rifle", "shotgun"],
		"unlock_price": 14000,             # v0.17 (jo's list)
		"buy_price": 700,                 # v0.17: 5% of the unlock price
		"model": "models/magazine/mag_extended_rifle.glb",   # jo's upload (notcplkerry), quad stack
		"axis": Vector3(0.0, -1.0, 0.0),
		"length": {"rifle": 0.08},        # only its size in the bag and on the ground
		"models": {"pistol": "models/magazine/mag_extended_pistol.glb", "rifle": "models/magazine/mag_extended_rifle.glb",
			"shotgun": "models/magazine/mag_extended_shotgun.glb"},
		"mount": {"shotgun": "tube"},
		"anim": {"pistol": "swap_pistol", "rifle": "swap_long", "shotgun": "tube"},
		"mag": 1.4,
		"stats": {"reload": 1.1},
	},
	"drum_mag": {
		"slot": "magazine",
		"name": "Drum Mag",
		"blurb": "Double the rounds: rifle 60, shotgun 12. 30% slower reload, 5% more bullet spread.",
		"fits": ["rifle", "shotgun"],
		"unlock_price": 20000,             # v0.17 (jo's list)
		"buy_price": 1000,                 # v0.17: 5% of the unlock price
		"model": "models/magazine/mag_drum.glb",              # jo's upload (notcplkerry), D60
		"axis": Vector3(0.0, -1.0, 0.0),
		"length": {"rifle": 0.08},        # only its size in the bag and on the ground
		"models": {"rifle": "models/magazine/mag_drum.glb", "shotgun": "models/magazine/mag_drum.glb"},
		"anim": "drum",
		"mag": 2.0,
		"stats": {"reload": 1.3, "spread": 1.05},
	},
	"twin_drum": {
		"slot": "magazine",
		"name": "Twin Drum",
		"blurb": "100 rounds. 40% slower reload, 10% more bullet spread.",
		"fits": ["rifle"],
		"unlock_price": 30000,             # v0.17 (jo's list)
		"buy_price": 1500,                 # v0.17: 5% of the unlock price
		"model": "models/magazine/mag_twin_drum.glb",         # made for this mod
		"axis": Vector3(0.0, -1.0, 0.0),
		"length": {"rifle": 0.08},        # only its size in the bag and on the ground
		"models": {"rifle": "models/magazine/mag_twin_drum.glb"},
		"anim": "twin_drum",
		"rounds": {"rifle": 100},
		"stats": {"reload": 1.4, "spread": 1.1},
	},
	"fast_mag": {
		"slot": "magazine",
		"name": "Fast Mag",
		"blurb": "A pull loop and a flared base: 30% quicker reload. 5% more recoil (less control).",
		"fits": ["pistol", "rifle"],
		"unlock_price": 9000,             # v0.17 (jo's list)
		"buy_price": 450,                 # v0.17: 5% of the unlock price
		"model": "models/magazine/mag_fast_rifle.glb",        # made for this mod (on jo's PMAG body)
		"axis": Vector3(0.0, -1.0, 0.0),
		"length": {"rifle": 0.08},        # only its size in the bag and on the ground
		"models": {"pistol": "models/magazine/mag_fast_pistol.glb", "rifle": "models/magazine/mag_fast_rifle.glb"},
		"anim": {"pistol": "fast_pistol", "rifle": "fast_rifle"},
		"stats": {"reload": 0.7, "recoil": 1.05},
	},
	"jungle_mag": {
		"slot": "magazine",
		"name": "Jungle Mag",
		"blurb": "Two magazines taped together: every second reload is a quick flip that takes 40% of the time. 5% more recoil.",
		"fits": ["pistol", "rifle"],
		"unlock_price": 6000,             # v0.17 (jo's list)
		"buy_price": 300,                 # v0.17: 5% of the unlock price
		"model": "models/magazine/mag_jungle_rifle.glb",      # made for this mod (on jo's STANAG body)
		"axis": Vector3(0.0, -1.0, 0.0),
		"length": {"rifle": 0.08},        # only its size in the bag and on the ground
		# v0.34.0: a pistol's second magazine hangs upside down under the first (it lay over the grip)
		"models": {"pistol": "models/magazine/mag_jungle_inline.glb", "rifle": "models/magazine/mag_jungle_rifle.glb"},
		# where the flip turns, when not where mag_anims.json says (by kind, or "@gun" with its own model)
		"flip_pivot": {"pistol": Vector3(0.0, -0.1352, 0.0), "@machine_pistol": Vector3(0.0155, -0.085, 0.0),
			"@ga_smg": Vector3(0.0155, -0.143, 0.0)},
		"anim": {"pistol": "swap_pistol", "rifle": "swap"},
		"flip_anim": {"pistol": "flip_pistol", "rifle": "flip_rifle"},
		"flip_reload": 0.4,
		"stats": {"recoil": 1.05},
	},
	"shell_holder": {
		"slot": "magazine",
		"name": "Shell Holder",
		"blurb": "Six shells on the side of the gun: 20% quicker reload (on the Sawn-Off: a two-shell card, 40% quicker). 5% more recoil, 5% more pellet spread.",
		"fits": ["shotgun"],
		"unlock_price": 3000,             # v0.17 (jo's list)
		"buy_price": 150,                 # v0.17: 5% of the unlock price
		"model": "models/magazine/mag_shell_holder.glb",      # made for this mod
		"axis": Vector3(0.0, 0.0, 1.0),
		"length": {"rifle": 0.08},        # only its size in the bag and on the ground
		"models": {"shotgun": "models/magazine/mag_shell_holder.glb"},
		"mount": {"shotgun": "side"},
		"anim": "shells",
		"stats": {"reload": 0.8, "recoil": 1.05, "spread": 1.05},
	},
	# CRAFTED (v0.17: once unlocked, in the inventory's Crafting tab): 3 metal scrap + 2 wire.
	"homemade_mag": {
		"slot": "magazine",
		"name": "Home-made Mag",
		"blurb": "A magazine lengthened with scrap and wire: 25% more rounds (rounded up): pistol 15, rifle 38. 1 shot in 10 jams (the gun stops for a moment while you clear it).",
		"fits": ["pistol", "rifle"],
		"unlock_price": 1500,             # v0.17 (jo's list)
		"buy_price": 0,                   # crafted: not sold
		"sell_value": 10,
		"model": "models/magazine/mag_homemade_rifle.glb",    # made for this mod (on jo's STANAG body)
		"axis": Vector3(0.0, -1.0, 0.0),
		"length": {"rifle": 0.08},        # only its size in the bag and on the ground
		"models": {"pistol": "models/magazine/mag_homemade_pistol.glb", "rifle": "models/magazine/mag_homemade_rifle.glb"},
		"anim": {"pistol": "swap_pistol", "rifle": "swap_rattle"},
		"jam_anim": "jam",
		"mag": 1.25,
		"stats": {"jam": 0.1},
		"recipe": {"inputs": {"metal_scrap": 3, "circuit_wire": 2}, "time": 3.0},
	},
	# LASERS: on the left side of a long gun's handguard, under a pistol's barrel. Their bonus counts
	# only while the laser is on (LASER_KEY). hip_spread: x spread from the hip; aim_spread: x spread
	# aiming (right mouse); noticed: police and gang members near you notice you that much sooner.
	# "beam": "seen" (everyone sees the beam and dot), "self" (only you: IR). "emit": the middle of
	# the lens's front, in the model (models/laser/*.glb: rail clamp top at the origin, body along -Y,
	# beam along +Z, real size). "color": the colour it comes in (changed for free in the gunsmith).
	"laser_pointer": {
		"slot": "laser",
		"name": "Laser Pointer",
		"blurb": "25% less bullet spread from the hip (not aiming). Everyone can see your beam and dot: police and gang members notice you 5% sooner.",
		"fits": ["pistol", "shotgun", "rifle"],
		"unlock_price": 2500,             # v0.17 (jo's list)
		"buy_price": 130,                 # v0.17: 5% of the unlock price
		"model": "models/laser/laser_pointer.glb",      # made for this mod
		"axis": Vector3(0.0, 0.0, 1.0),
		"length": {"pistol": 0.05, "rifle": 0.062, "shotgun": 0.062},
		"emit": Vector3(0.0, -0.017, 0.0349),
		"beam": "seen",
		"color": "red",
		"stats": {"hip_spread": 0.75, "noticed": 1.05},
	},
	"green_laser": {
		"slot": "laser",
		"name": "Green Laser",
		"blurb": "15% less bullet spread when aiming. A brighter beam that reaches further: police and gang members notice you 15% sooner.",
		"fits": ["pistol", "shotgun", "rifle"],
		"unlock_price": 7000,             # v0.17 (jo's list)
		"buy_price": 350,                 # v0.17: 5% of the unlock price
		"model": "models/laser/green_laser.glb",
		"axis": Vector3(0.0, 0.0, 1.0),
		"length": {"pistol": 0.09, "rifle": 0.146, "shotgun": 0.146},
		"emit": Vector3(0.0, -0.021, 0.0489),
		"beam": "seen",
		"bright": 1.8,
		"color": "green",
		"stats": {"aim_spread": 0.85, "noticed": 1.15},
	},
	"rangefinder": {
		"slot": "laser",
		"name": "Rangefinder Laser",
		"blurb": "20% more range, 10% less bullet spread when aiming. Shows how far away your dot is.",
		"fits": ["rifle"],
		"unlock_price": 2000,             # v0.17 (jo's list)
		"buy_price": 100,                 # v0.17: 5% of the unlock price
		"model": "models/laser/rangefinder.glb",
		"axis": Vector3(0.0, 0.0, 1.0),
		"length": {"rifle": 0.116},
		"emit": Vector3(-0.012, -0.013, 0.0589),
		"beam": "seen",
		"color": "red",
		"readout": true,
		"stats": {"range": 1.2, "aim_spread": 0.9},
	},
	"ir_laser": {
		"slot": "laser",
		"name": "IR Laser",
		"blurb": "10% less bullet spread from the hip, 5% less when aiming. Infrared: only you can see the beam, so nobody notices you sooner.",
		"fits": ["pistol", "shotgun", "rifle"],
		"unlock_price": 4000,             # v0.17 (jo's list)
		"buy_price": 200,                 # v0.17: 5% of the unlock price
		"model": "models/laser/ir_laser.glb",
		"axis": Vector3(0.0, 0.0, 1.0),
		"length": {"pistol": 0.08, "rifle": 0.102, "shotgun": 0.102},
		"emit": Vector3(-0.01, -0.016, 0.0539),
		"beam": "self",
		"stats": {"hip_spread": 0.9, "aim_spread": 0.95},
	},
	# CRAFTED (v0.17: once unlocked, in the inventory's Crafting tab): 2 metal scrap + 2 electrical components.
	"homemade_laser": {
		"slot": "laser",
		"name": "Home-made Laser",
		"blurb": "A pen laser and a battery taped to a scrap bracket: 10% less bullet spread when aiming. The dot flickers, and now and then drops out for a second (no bonus while it's out).",
		"fits": ["pistol", "shotgun", "rifle"],
		"unlock_price": 400,             # v0.17 (jo's list)
		"buy_price": 0,                   # crafted: not sold
		"sell_value": 8,
		"model": "models/laser/homemade_laser.glb",
		"axis": Vector3(0.0, 0.0, 1.0),
		"length": {"pistol": 0.075, "rifle": 0.1, "shotgun": 0.1},
		"emit": Vector3(-0.004, -0.031, 0.0489),
		"beam": "seen",
		"color": "red",
		"flicker": true,
		"stats": {"aim_spread": 0.9},
		"recipe": {"inputs": {"metal_scrap": 2, "electrical_component": 2}, "time": 3.0},
	},
	# v0.37.0: lights. "lamp": where its light comes from; "beam": "light" = no laser, only the light
	"flashlight": {
		"slot": "laser",
		"name": "Flashlight",
		"blurb": "Lights up what you point at (T turns it on and off), and you shoot 5% straighter from the hip. Everyone sees it: police and gang members notice you 10% sooner.",
		"fits": ["pistol", "shotgun", "rifle"],
		"unlock_price": 1500,
		"buy_price": 80,
		"model": "models/laser/flashlight.glb",
		"axis": Vector3(0.0, 0.0, 1.0),
		"length": {"pistol": 0.072, "rifle": 0.099, "shotgun": 0.099},
		"emit": Vector3(0.0, -0.0225, 0.0530),
		"lamp": Vector3(0.0, -0.0225, 0.0530),
		"beam": "light",
		"stats": {"hip_spread": 0.95, "noticed": 1.1},
	},
	"light_laser": {
		"slot": "laser",
		"name": "Light and Laser",
		"blurb": "A laser and a flashlight in one: 20% less bullet spread from the hip, and you see where you are going. Police and gang members notice you 15% sooner.",
		"fits": ["pistol", "shotgun", "rifle"],
		"unlock_price": 9000,
		"buy_price": 450,
		"model": "models/laser/light_laser.glb",
		"axis": Vector3(0.0, 0.0, 1.0),
		"length": {"pistol": 0.060, "rifle": 0.0757, "shotgun": 0.0757},
		"emit": Vector3(0.0120, -0.0165, 0.0345),
		"lamp": Vector3(-0.0062, -0.0192, 0.0408),
		"beam": "seen",
		"color": "red",
		"stats": {"hip_spread": 0.8, "noticed": 1.15},
	},
	# STOCKS: a stock takes the gun's own stock's place (cut out of the gun's model) and is sized to
	# it; on a pistol it goes on the back of the frame. The recoil pad ("mount": "butt") slips onto the
	# gun's own stock instead. Models (models/stock/*.glb): front face's middle at the origin, body
	# along -Z, real size; "length" is only their size in the bag and on the ground.
	"folding_stock": {
		"slot": "stock",
		"name": "Folding Stock",
		"blurb": "5% less recoil, aiming in 10% faster.",
		"fits": ["shotgun", "rifle"],
		"unlock_price": 4000,             # v0.17 (jo's list)
		"buy_price": 200,                 # v0.17: 5% of the unlock price
		"model": "models/stock/folding_stock.glb",      # made for this mod
		"axis": Vector3(0.0, 0.0, -1.0),
		"length": {"rifle": 0.22, "shotgun": 0.22},
		"stats": {"recoil": 0.95, "aim_speed": 1.1},
	},
	"recoil_pad": {
		"slot": "stock",
		"name": "Recoil Pad",
		"blurb": "A rubber pad that slips onto the gun's own stock: 20% less recoil, 5% less bullet spread. 5% less range.",
		"fits": ["shotgun", "rifle"],
		"unlock_price": 6000,             # v0.17 (jo's list)
		"buy_price": 300,                 # v0.17: 5% of the unlock price
		"model": "models/stock/recoil_pad.glb",
		"axis": Vector3(0.0, 0.0, -1.0),
		"length": {"rifle": 0.07, "shotgun": 0.07},
		"mount": "butt",
		"butt_height": 0.13,              # the pad's height in the model (sized to the gun's butt)
		"stats": {"recoil": 0.8, "spread": 0.95, "range": 0.95},
	},
	"pistol_brace": {
		"slot": "stock",
		"name": "Pistol Brace",
		"blurb": "20% less recoil, 10% less bullet spread from the hip. Aiming in 10% slower.",
		"fits": ["pistol"],
		"unlock_price": 2000,             # v0.17 (jo's list)
		"buy_price": 100,                 # v0.17: 5% of the unlock price
		"model": "models/stock/pistol_brace.glb",
		"axis": Vector3(0.0, 0.0, -1.0),
		"length": {"pistol": 0.15},
		"stats": {"recoil": 0.8, "hip_spread": 0.9, "aim_speed": 0.9},
	},
	"skeleton_stock": {
		"slot": "stock",
		"name": "Skeleton Stock",
		"blurb": "Aiming in 25% faster, walking 5% faster with the gun out. 10% more recoil.",
		"fits": ["shotgun", "rifle"],
		"unlock_price": 6000,             # v0.17 (jo's list)
		"buy_price": 300,                 # v0.17: 5% of the unlock price
		"model": "models/stock/skeleton_stock.glb",
		"axis": Vector3(0.0, 0.0, -1.0),
		"length": {"rifle": 0.22, "shotgun": 0.22},
		"stats": {"aim_speed": 1.25, "move_speed": 1.05, "recoil": 1.1},
	},
	"heavy_stock": {
		"slot": "stock",
		"name": "Heavy Stock",
		"blurb": "30% less recoil, 10% less bullet spread. Aiming in 15% slower, walking 5% slower with the gun out.",
		"fits": ["shotgun", "rifle"],
		"unlock_price": 9000,             # v0.17 (jo's list)
		"buy_price": 450,                 # v0.17: 5% of the unlock price
		"model": "models/stock/heavy_stock.glb",
		"axis": Vector3(0.0, 0.0, -1.0),
		"length": {"rifle": 0.24, "shotgun": 0.24},
		"stats": {"recoil": 0.7, "spread": 0.9, "aim_speed": 0.85, "move_speed": 0.95},
	},
	"precision_stock": {
		"slot": "stock",
		"name": "Precision Stock",
		"blurb": "A stock with a cheek riser: 20% less bullet spread, 10% more range. Aiming in 15% slower.",
		"fits": ["rifle"],
		"unlock_price": 13500,             # v0.17 (jo's list)
		"buy_price": 680,                 # v0.17: 5% of the unlock price
		"model": "models/stock/precision_stock.glb",
		"axis": Vector3(0.0, 0.0, -1.0),
		"length": {"rifle": 0.25},
		"stats": {"spread": 0.8, "range": 1.1, "aim_speed": 0.85},
	},
	# CRAFTED (v0.17: once unlocked, in the inventory's Crafting tab): 3 metal scrap + 2 just screws.
	"homemade_stock": {
		"slot": "stock",
		"name": "Home-made Stock",
		"blurb": "A bent pipe and a scrap plate, screwed on: 10% less recoil. Aiming in 10% slower.",
		"fits": ["pistol", "shotgun", "rifle"],
		"unlock_price": 300,             # v0.17 (jo's list)
		"buy_price": 0,                   # crafted: not sold
		"sell_value": 8,
		"model": "models/stock/homemade_stock.glb",
		"axis": Vector3(0.0, 0.0, -1.0),
		"length": {"pistol": 0.15, "rifle": 0.22, "shotgun": 0.22},
		"stats": {"recoil": 0.9, "aim_speed": 0.9},
		"recipe": {"inputs": {"metal_scrap": 3, "screw_bag": 2}, "time": 3.0},
	},
	# OPTICS: on top of the gun (a rifle's own sight, if it has a raised one, is cut out of its model).
	# Aiming looks through it: the gun is lowered so its middle is in the middle of your screen, with
	# its reticle there. "zoom": x magnification while aimed in (none: the game's own zoom). "scope":
	# a scope's picture fills the screen when aimed in (black round it, the gun hidden). "reticle":
	# dot, ring, chevron, cross or wire. "eye": the height (model metres) of the line you look along.
	# "glass_z" (v0.17): the reticle is drawn on the sight's own glass at that depth (model metres), so it
	# moves with the gun as you walk and aim, instead of on the screen. Scopes keep their picture.
	# Models (models/optic/*.glb): the mount's bottom middle at the origin, forward +Z, real size.
	"reflex": {
		"slot": "optic",
		"name": "Reflex",
		"blurb": "A small, light open sight with a red dot: aiming in 10% faster, 5% less bullet spread when aiming. The game's own zoom.",
		"fits": ["pistol", "rifle"],
		"unlock_price": 5000,             # v0.17 (jo's list)
		"buy_price": 250,                 # v0.17: 5% of the unlock price
		"model": "models/optic/reflex.glb",          # made for this mod
		"axis": Vector3(0.0, 0.0, 1.0),
		"length": {"pistol": 0.038, "rifle": 0.044},
		"eye": 0.024,
		"reticle": "dot",
		"glass_z": 0.0110,                # v0.17: its reticle is drawn on the glass (here, on the eye side)
		"stats": {"aim_spread": 0.95, "aim_speed": 1.1},
	},
	"red_dot": {
		"slot": "optic",
		"name": "Red Dot",
		"blurb": "A tube sight: 2x zoom and 10% less bullet spread when aiming. Aiming in 5% slower.",
		"fits": ["pistol", "rifle"],  # v0.16.1: no optics on shotguns
		"unlock_price": 7500,             # v0.17 (jo's list)
		"buy_price": 380,                 # v0.17: 5% of the unlock price
		"model": "models/optic/red_dot.glb",
		"axis": Vector3(0.0, 0.0, 1.0),
		"length": {"pistol": 0.07, "rifle": 0.085, "shotgun": 0.085},
		"eye": 0.044,
		"zoom": 2.0,
		"reticle": "dot",
		"glass_z": 0.0450,                # v0.17: on the front lens, inside the tube
		"stats": {"aim_spread": 0.9, "aim_speed": 0.95},
	},
	# v0.37.0: three more sights. "tint": the colour of the lit marks
	"micro_dot": {
		"slot": "optic",
		"name": "Micro Dot",
		"blurb": "A tiny tube with a green dot: aiming in 5% faster, 7% less bullet spread when aiming, 1.5x zoom.",
		"fits": ["pistol", "rifle"],
		"unlock_price": 6000,
		"buy_price": 300,
		"model": "models/optic/micro_dot.glb",
		"axis": Vector3(0.0, 0.0, 1.0),
		"length": {"pistol": 0.040, "rifle": 0.0442},
		"eye": 0.030,
		"zoom": 1.5,
		"reticle": "dot",
		"tint": Color(0.10, 1.0, 0.25),
		"glass_z": 0.0185,
		"stats": {"aim_spread": 0.93, "aim_speed": 1.05},
	},
	"prism_sight": {
		"slot": "optic",
		"name": "Prism Sight",
		"blurb": "A short 3x scope with a lit green horseshoe: 13% less bullet spread when aiming, 5% more range. Aiming in 7% slower.",
		"fits": ["rifle"],
		"unlock_price": 10000,
		"buy_price": 500,
		"model": "models/optic/prism_sight.glb",
		"axis": Vector3(0.0, 0.0, 1.0),
		"length": {"rifle": 0.0858},
		"eye": 0.036,
		"zoom": 3.0,
		"scope": 0.42,
		"reticle": "horseshoe",
		"tint": Color(0.10, 1.0, 0.25),
		"stats": {"aim_spread": 0.87, "range": 1.05, "aim_speed": 0.93},
	},
	"marksman_scope": {
		"slot": "optic",
		"name": "Marksman Scope",
		"blurb": "A 3x / 6x scope with a range tree (V switches): 18% less bullet spread when aiming, 12% more range. Aiming in 17% slower.",
		"fits": ["rifle"],
		"unlock_price": 14000,
		"buy_price": 700,
		"model": "models/optic/marksman_scope.glb",
		"axis": Vector3(0.0, 0.0, 1.0),
		"length": {"rifle": 0.221},
		"eye": 0.042,
		"zoom": 6.0,
		"zooms": [3.0, 6.0],
		"scope": 0.43,
		"reticle": "tree",
		"stats": {"aim_spread": 0.82, "range": 1.12, "aim_speed": 0.83},
	},
	"holographic": {
		"slot": "optic",
		"name": "Holographic",
		"blurb": "A big window and a ring: 15% less bullet spread when aiming, 5% less from the hip. Bulky: aiming in 5% slower. Less zoom than the game's (a wider view).",
		"fits": ["rifle"],  # v0.16.1: no optics on shotguns
		"unlock_price": 9000,             # v0.17 (jo's list)
		"buy_price": 450,                 # v0.17: 5% of the unlock price
		"model": "models/optic/holographic.glb",
		"axis": Vector3(0.0, 0.0, 1.0),
		"length": {"rifle": 0.085, "shotgun": 0.085},
		"eye": 0.034,
		"zoom": 1.08,
		"reticle": "ring",
		"glass_z": 0.0128,                # v0.17: on the front window
		"stats": {"aim_spread": 0.85, "hip_spread": 0.95, "aim_speed": 0.95},
	},
	"acog": {
		"slot": "optic",
		"name": "ACOG",
		"blurb": "A 2x / 4x scope with a lit chevron (V switches): 15% less bullet spread when aiming, 10% more range. Aiming in 10% slower.",
		"fits": ["rifle"],
		"unlock_price": 12000,             # v0.17 (jo's list)
		"buy_price": 600,                 # v0.17: 5% of the unlock price
		"model": "models/optic/acog.glb",
		"axis": Vector3(0.0, 0.0, 1.0),
		"length": {"rifle": 0.135},
		"eye": 0.032,
		"zoom": 4.0,
		"zooms": [2.0, 4.0],              # v0.17 (jo): ZOOM_KEY switches 2x / 4x; starts at 2x
		"scope": 0.40,                    # the picture's radius (share of the screen's height)
		"reticle": "chevron",
		"stats": {"aim_spread": 0.85, "range": 1.1, "aim_speed": 0.9},
	},
	"sniper_scope": {
		"slot": "optic",
		"name": "Sniper Scope",
		"blurb": "An 8x scope: 20% less bullet spread when aiming, 15% more range. Aiming in 25% slower, and its lens glints: police and gangs notice you 10% sooner while you aim.",
		"fits": ["rifle"],
		"unlock_price": 16000,             # v0.17 (jo's list)
		"buy_price": 800,                 # v0.17: 5% of the unlock price
		"model": "models/optic/sniper_scope.glb",
		"axis": Vector3(0.0, 0.0, 1.0),
		"length": {"rifle": 0.27},
		"eye": 0.046,
		"zoom": 8.0,
		"scope": 0.46,
		"reticle": "cross",
		"stats": {"aim_spread": 0.8, "range": 1.15, "aim_speed": 0.75, "aim_noticed": 1.1},
	},
	# CRAFTED (v0.17: once unlocked, in the inventory's Crafting tab): 2 metal scrap + 2 plastic shards (Glass
	# Pane would fit, but HOOD 0.14.38 never gives the player any).
	"homemade_scope": {
		"slot": "optic",
		"name": "Home-made Scope",
		"blurb": "A tin pipe with two scratched bits of clear plastic and a wire cross, taped to a scrap bracket: 1.5x zoom, 5% less bullet spread when aiming.",
		"fits": ["pistol", "rifle"],  # v0.16.1: no optics on shotguns
		"unlock_price": 1000,             # v0.17 (jo's list)
		"buy_price": 0,                   # crafted: not sold
		"sell_value": 8,
		"model": "models/optic/homemade_scope.glb",
		"axis": Vector3(0.0, 0.0, 1.0),
		"length": {"pistol": 0.09, "rifle": 0.11, "shotgun": 0.11},
		"eye": 0.032,
		"zoom": 1.5,
		"scope": 0.36,
		"reticle": "wire",
		"stats": {"aim_spread": 0.95},
		"recipe": {"inputs": {"metal_scrap": 2, "plastic_shard": 2}, "time": 3.0},
	},
}
const ITEM_PREFIX := "att_"
# reload: x the reload time. fire_rate: x shots per second (1.1 = 10% faster). jam: chance a shot jams.
# hip_spread / aim_spread: x spread from the hip / aiming (lasers, while on). noticed: x how fast police and
# gang members notice you (lasers, while on).
# aim_speed: x how fast you aim in (right mouse) and out. move_speed: x walking / running speed while the
# gun is in your hands (stocks). aim_noticed: x how fast police and gang members notice you while you
# aim (a scope's glint).
## v0.24: the longest a reload can be stretched (room for a slow gun with a slow magazine on top).
const RELOAD_MAX := 16.0
const STAT_MULT: Array[String] = ["damage", "range", "spread", "recoil", "loudness", "npc_hearing", "police_hearing", "flash", "reload", "fire_rate", "hip_spread", "aim_spread", "noticed", "aim_speed", "move_speed", "aim_noticed"]
const STAT_ADD: Array[String] = ["fire_delay", "jam", "hip_spread_deg"]   # hip_spread_deg (v0.17): degrees more spread from the hip
# v0.18 (jo): real recoil, like Reshape Arms' guns: the aim climbs with every shot and settles back,
# spread builds up with every shot and cools off (every gun but the shotguns, more on automatic ones),
# crouching tightens it and moving widens it. All in guns/recoil.gd; the attachments' recoil stat
# scales the climb and the build-up. (Replaces v0.17's sustained-fire curve on automatic guns.)
const HeldParts := preload("res://mods/gun_attachments/guns/held_parts.gd")   # v0.29.0: moving parts on other players' guns
const OwnClips := preload("res://mods/gun_attachments/guns/own_clips.gd")   # v0.26.0: first-person reload and draw animations
const Recoil := preload("res://mods/gun_attachments/guns/recoil.gd")
# v0.23 (jo): Reshape Arms' guns are left alone. Its guns, parts and T menu are its own; this mod's
# gunsmith (U) doesn't open on them, nothing of this mod fits them, and their spread and aim are
# untouched. reshape_parts.gd only tells which guns are Reshape's.
const ReshapeParts := preload("res://mods/gun_attachments/reshape_parts.gd")

# ---- UPGRADES TAB AND DEALER ------------------------------------------------------------------
# One UPGRADES column per slot, right after WEAPONS. In each, an attachment needs the one above it.
const PERK_COLUMNS := [
	{"id": &"attachments", "name": "MUZZLES", "slot": "muzzle", "after": &"gun_paths"},
	{"id": &"attachments_grips", "name": "GRIPS", "slot": "grip", "after": &"attachments"},   # grip tape too
	{"id": &"attachments_mags", "name": "MAGAZINES", "slot": "magazine", "after": &"attachments_grips"},
	{"id": &"attachments_lasers", "name": "LASERS", "slot": "laser", "after": &"attachments_mags"},
	{"id": &"attachments_stocks", "name": "STOCKS", "slot": "stock", "after": &"attachments_lasers"},
	{"id": &"attachments_optics", "name": "OPTICS", "slot": "optic", "after": &"attachments_stocks"},
]
const UNLOCK_ORDER: Array[String] = [     # v0.17: jo's order and prices (unlock_price in ATTACHMENTS)
	"bottle_suppressor", "flash_hider", "muzzle_booster", "shotgun_choke", "compensator", "muzzle_brake", "silencer",
	"homemade_grip", "grip_tape", "hand_stop", "angled_grip", "stubby_grip", "vertical_grip", "bipod", "skeleton_grip",
	"homemade_mag", "shell_holder", "jungle_mag", "fast_mag", "extended_mag", "drum_mag", "twin_drum",
	"homemade_laser", "flashlight", "rangefinder", "laser_pointer", "ir_laser", "green_laser", "light_laser",
	"homemade_stock", "pistol_brace", "folding_stock", "skeleton_stock", "recoil_pad", "heavy_stock", "precision_stock",
	"homemade_scope", "reflex", "micro_dot", "red_dot", "holographic", "prism_sight", "acog", "marksman_scope", "sniper_scope",
]
const RECIPE_PREFIX := "ga_"            # crafting recipe ids: "ga_<attachment>"
const RECIPE_STATION := &"crafting_table"
const GRIP_AT := 0.3                    # grips go this share of the gun's length behind the muzzle
const GRIP_TILT_SHOTGUN := true         # v0.16.1: on shotguns a grip follows the slope of the forend's underside
const GRIP_TILT_MAX_DEG := 12.0         # steeper than this and it stays on the barrel line
const UNDERSIDE_CUTS := 16              # v0.16.1: places along a grip's top where the gun's underside is measured
const DEALER := &"blackmarket_vendor"
const STOCK_AFTER := &"rifle_ammo"      # stock order (they are shown on the dealer's Attachments tab)

# ---- LOOK ------------------------------------------------------------------------------------
const SIZE_MULT := 1.25                 # every attachment's size (1.25 = 25% bigger than v0.4)
const GAME_LOOK := true                 # true = the game's own pixel shading (like its guns)
const SPREAD_FLOOR := 0.51              # the game drops spread under 0.5 deg to 0 (dead accurate)
const GUN_SPREAD_MULT := 0.5            # v0.21 (jo): every gun but shotguns keeps half its spread
const OPTIC_ADS_SPREAD := 0.35          # v0.21 (jo): aimed in with an optic, x this again
const ADS_MUZZLE_AHEAD := 0.45          # v0.21: aimed in with no muzzle found, shots start this far in front of the eye
const ADS_MUZZLE_DROP := 0.035          # and this far under the line of sight
const ADS_MUZZLE_MAX_OFF := 0.09        # a found muzzle is kept within this of the line of sight
const ITEM_WORLD_SCALE := 2.0           # attachments lying on the ground, x their rifle size
const ICON_PX := 128
const ICON_ANGLE_DEG := 12.0            # v0.17: front end to the LEFT and a little down, like the game's guns
const ICON_STYLE := "guns/icon_style.gd"   # v0.17: makes the icons look like the game's (chunky pixels, muted)
const ICON_MARGIN := 1.08
const ICON_LIGHT := 1.3

# ---- GUNS THAT COME WITH THIS MOD (v0.13, v0.14) ----------------------------------------------
# The AR-15 and the DKS-501 sniper used to be their own mods; they now live in guns/<id>/ and are
# started from here, each as before (same item ids, perks, prices and save data). If the old
# stand-alone mod is still installed, its copy is used and this one stays off (and the log says to
# delete the old folder), so the gun is never added twice.
const BUNDLED_GUNS := [
	# Start order (v0.17: their UPGRADES order and prices come from GUN_PATHS). The guns from v0.14 share
	# guns/mod_gun.gd (their main.gd extends it) and were never their own mods ("standalone": false).
	{"id": "machine_pistol", "name": "Machine Pistol", "version": "1.5.0", "dir": "guns/machine_pistol", "standalone": false},
	{"id": "sawn_off", "name": "Sawn-Off", "version": "1.6.1", "dir": "guns/sawn_off", "standalone": false},
	{"id": "smg", "name": "SMG", "version": "1.7.0", "dir": "guns/smg", "standalone": false},
	{"id": "sniper_rifle", "name": "DKS-501 Sniper Rifle", "version": "1.6.0", "dir": "guns/sniper_rifle", "meta": &"sniper_rifle_mod"},
	{"id": "ar15", "name": "AR-15", "version": "1.13.0", "dir": "guns/ar15", "meta": &"ar15_mod"},
	{"id": "lmg", "name": "LMG", "version": "1.8.0", "dir": "guns/lmg", "standalone": false},
	{"id": "homemade_pistol", "name": "Home-made Pistol", "version": "1.6.0", "dir": "guns/homemade_pistol", "standalone": false},
	{"id": "deagle", "name": "Desert Eagle", "version": "1.2.0", "dir": "guns/deagle", "standalone": false},   # v0.21
	{"id": "duty_pistol", "name": "Duty Pistol", "version": "1.0.0", "dir": "guns/duty_pistol", "standalone": false},   # v0.37.0
	{"id": "pump_shotgun", "name": "Pump Shotgun", "version": "1.0.0", "dir": "guns/pump_shotgun", "standalone": false},
	{"id": "battle_rifle", "name": "Battle Rifle", "version": "1.0.0", "dir": "guns/battle_rifle", "standalone": false},
	{"id": "navy_revolver", "name": "Navy Revolver", "version": "1.0.0", "dir": "guns/navy_revolver", "standalone": false},
	{"id": "crossbow", "name": "Crossbow", "version": "1.0.0", "dir": "guns/crossbow", "standalone": false},
	{"id": "hunting_rifle", "name": "Hunting Rifle", "version": "1.0.0", "dir": "guns/hunting_rifle", "standalone": false},
	{"id": "typewriter", "name": "Typewriter", "version": "1.0.0", "dir": "guns/typewriter", "standalone": false},
	{"id": "heavy_mg", "name": "Heavy MG", "version": "1.0.0", "dir": "guns/heavy_mg", "standalone": false},
	{"id": "ak47", "name": "AK-47", "version": "1.0.0", "dir": "guns/ak47", "standalone": false},
	{"id": "magnum", "name": "Magnum", "version": "1.0.0", "dir": "guns/magnum", "standalone": false},
]
# UPGRADES (v0.17): every gun is on one of two gun paths (GUN_PATHS below, which set the order and
# prices); the attachment columns come after them. The Home-made Pistol is unlocked, then crafted.
# Other mods that ship inside this one, started the same way as the guns (after them). Headshot
# Damage was its own mod until v0.16.0 ("meta" is the Engine meta its old stand-alone copy sets).
const BUNDLED_EXTRAS := [
	{"id": "headshots", "name": "Headshot Damage", "version": "1.1.0", "dir": "headshots", "meta": &"headshots_mod"},
]
# v0.17 (jo): two gun paths in place of WEAPONS and MODDED GUNS. Once a gun on one path is unlocked,
# the other path is locked; GUN PATHS has "Reset gun paths" ($3000), which takes back every gun
# unlocked on either path (and nothing else). The game's Pistol, Shotgun and Rifle are taken over
# from WEAPONS (same perk ids, so a save keeps what was bought; the Pistol is no longer free).
# The shared add-on (unlocks_heists.gd v2) does the locking. Prices here win over the guns' own.
const GUN_PATH_COLUMNS := [
	{"id": &"hood", "name": "HOOD", "kind": &"unlock", "replace": &"weapons"},
	{"id": &"military", "name": "MILITARY", "kind": &"unlock", "after": &"hood"},
	{"id": &"gun_paths", "name": "GUN PATHS", "kind": &"unlock", "after": &"military"},
]
# v0.21 (jo): the Home-made Pistol and the home-made (crafted) parts are unlocked from the start, and
# crafting every one of them ("Home-made Kit", a goal row: unlocks_heists.gd v3) opens both paths in
# place of buying a first gun. The game's Pistol moved to HOOD; the Desert Eagle starts MILITARY.
const GUN_PATHS := {
	&"hood": [
		{"id": &"weapon_homemade_pistol", "price": 0, "default": true},
		{"id": &"ga_homemade_kit", "kit": true},
		{"id": &"weapon_pistol", "price": 4000, "game": true, "name": "Pistol", "item": &"pistol",
			"blurb": "The game's pistol and pistol rounds at the black market."},
		{"id": &"weapon_navy_revolver", "price": 6500},      # v0.38.0
		{"id": &"weapon_machine_pistol", "price": 9000},
		{"id": &"weapon_crossbow", "price": 12000},          # v0.38.0
		{"id": &"weapon_pump_shotgun", "price": 14000},      # v0.37.0
		{"id": &"weapon_sawn_off", "price": 20000},
		{"id": &"weapon_hunting_rifle", "price": 27000},     # v0.38.0
		{"id": &"weapon_ak47", "price": 31000},              # v0.39.0
		{"id": &"weapon_ar15", "price": 35000},
		{"id": &"weapon_lmg", "price": 60000},
	],
	&"military": [
		{"id": &"weapon_deagle", "price": 4000, "requires": &"ga_homemade_kit"},
		{"id": &"weapon_duty_pistol", "price": 7000},        # v0.37.0
		{"id": &"weapon_shotgun", "price": 10000, "game": true, "name": "Shotgun", "item": &"shotgun",
			"blurb": "The game's pump shotgun and shells at the black market."},
		{"id": &"weapon_magnum", "price": 12500},            # v0.39.0
		{"id": &"weapon_typewriter", "price": 15000},        # v0.38.0
		{"id": &"weapon_ga_smg", "price": 20000},
		{"id": &"weapon_battle_rifle", "price": 28000},      # v0.37.0
		{"id": &"weapon_rifle", "price": 35000, "game": true, "name": "Rifle", "item": &"rifle",
			"blurb": "The game's full-auto rifle and rifle rounds at the black market."},
		{"id": &"weapon_dks501", "price": 45000},
		{"id": &"weapon_heavy_mg", "price": 70000},          # v0.38.0
	],
}
const HOMEMADE_KIT := {"name": "Home-made Kit", "glyph": "craft",
	"blurb": "Craft the Home-made Pistol and every home-made part once. Then the HOOD and MILITARY guns can be unlocked."}
const GUN_PATH_RESET := {"id": &"gun_paths_reset", "name": "Reset gun paths", "price": 3000,
	"action": "reset_paths", "column": &"gun_paths", "glyph": "reset",   # v0.17.2: drawn as a reset arrow
	"blurb": "Takes back every gun unlocked on a gun path (HOOD, MILITARY, and RESHAPE with HOOD Mod Bridge's Reshape gear locks on, its parts too), so you can pick again. Nothing else is reset."}
const GUN_BUY_SHARE := 0.07             # v0.17: a gun costs 7% of its unlock price at the black market
const ATT_BUY_SHARE := 0.05             # v0.17: an attachment 5% (written into ATTACHMENTS' buy_price)
# The game's own guns get their black market price from their (new) unlock price too.
const GAME_GUN_PRICES := {&"pistol": 4000, &"shotgun": 10000, &"rifle": 35000}
var _gun_nodes := {}                    # bundled gun id -> its node (a child of this one)

# ---- GUN PROFILES ---------------------------------------------------------------------------
# Guns with no profile use their "Muzzle" marker and their kind (pistol / shotgun / rifle): the
# game's guns and copies of them need none. See register_gun() for the keys.
const BUILTIN_PROFILES := {
	"ar15": {
		"own_optic": true,                          # v0.21: its EOTech counts as an optic (tighter aimed spread)
		"fp_model": "ar15",                         # the AR-15 model in its first-person view
		"held_model": "Model",                      # and in the hand (ar15 mod's held scene)
		"muzzle_point": Vector3(0.0, 0.768, -8.27), # ar15.glb: end of the barrel, behind the suppressor
		"muzzle_axis": Vector3(0.0, 0.0, -1.0),
		# its own weapon: its built-in suppressor always counts as a silencer (free); no muzzle slot
		"builtin": {"muzzle": "silencer"},
		# v0.17 (jo): no optic but the ACOG (2x / 4x). With it on, the EOTech, its magnifier and the
		# EOTech's bolt are hidden and the ACOG's mount sits on the upper receiver's rail, flat on its top
		# (y 1.488 in ar15.glb), between the barrel nut and the charging handle: nothing else stands up there.
		"allowed": {"optic": ["acog", "micro_dot", "prism_sight", "marksman_scope"]},
		"optic_point": Vector3(0.0, 1.488, -0.15),  # ar15.glb: top of the receiver's rail
		"optic_hide": ["eotech", "scope", "bolt_003"],   # mesh names (lower case, "." as "_")
		"grip_point": Vector3(0.0, 0.0, -6.3),    # ar15.glb: under the handguard
		"grip_hide": ["handle*"],                   # v0.34.0: its own angled foregrip comes off for another
		# v0.33.0: a fitted stock takes the place of its own (from behind the castle nut to the butt); all of
		# its own goes, with the buffer tube ("*": any name that starts so)
		"stock_point": Vector3(0.0, 1.19, 2.45),
		"stock_span": 5.8,
		"stock_hide": ["stock*", "buttpad*", "buffer_tube*", "castle_nut*", "bolt_001*", "bolt_002*"],
		"grip_up": Vector3(0.0, 1.0, 0.0),
		"game_look": false,                         # the AR-15 keeps its own textures, so do these
	},
	# DKS-501 bolt-action sniper (sniper_rifle mod). Its own 8x scope, a built-in muzzle brake, a 5-round
	# magazine and a folding bipod under the fore-end, so only what fits that gun is allowed:
	# suppressors screw onto its brake (as real ones do), any laser, grip tape and a recoil pad.
	# None of these lowers damage by more than the silencer's 5% (130 -> 123.5 a body shot, still one
	# shot on a 90 hp cop; 185 a head shot with the x1.5 headshot mod, still one shot on 180 hp SWAT).
	"sniper_rifle": {
		"kind": "rifle",
		"own_optic": true,                          # v0.21: its own 8x scope counts as an optic
		"fp_model": "sniper_rifle",                 # its first-person model node (the glb's name)
		"held_model": "Model",                      # and in the hand (sniper_rifle mod's held scene)
		"muzzle_point": Vector3(0.0, 0.038, -74.605),  # sniper_rifle.glb: the end of its muzzle brake
		"muzzle_axis": Vector3(0.0, 0.0, -1.0),
		"allowed": {
			"muzzle": ["silencer", "bottle_suppressor"],
			"grip": [],                             # the bipod sits where a grip would go
			"magazine": [],                         # its own 5-round .338 magazine
			"optic": [],                            # its own 8x scope (the sniper_rifle mod draws it)
			"stock": ["recoil_pad"],                # its own skeleton stock; a pad slips over the butt
		},
		# v0.17 (jo): from the hip it is almost impossible to hit with (14 degrees each way); aimed, as before
		"traits": {"hip_spread_deg": 14.0},
		"game_look": false,                         # the DKS-501 keeps its own textures, so do these
	},
	# ---- v0.14 guns (guns/mod_gun.gd), with their own models from v0.15: each glb is in metres, barrel
	# along -Z, muzzle centre at the origin; mod_gun.gd names it "GunModel_<id>" in first person and
	# "Model" in the hand. Grips, magazines and stocks are placed from the models' shapes.
	# "traits": the gun's own handling, applied like attachment stats (x, or + for jam) and stacked
	# with what is fitted: recoil (camera kick), aim_speed (aiming in), move_speed (walking with it
	# out), jam (chance a shot jams).
	# Full-auto pistol: kicks hard. Grip tape and the pistol brace are what it wants.
	"machine_pistol": {
		"fp_model": "GunModel_machine_pistol",
		"held_model": "Model",
		"muzzle_point": Vector3.ZERO,
		"muzzle_axis": Vector3(0.0, 0.0, -1.0),
		"kind": "pistol",
		"traits": {"recoil": 1.6},
		# v0.17: optics flat on the slide (machine_pistol.glb: 20.8 mm up), back end just in front of the
		# rear sight; both iron sights (30.7 mm posts) come off
		"optic_rear": 0.7556,                       # 0.204 / 0.27
		# v0.34.0: its magazine is in front of the grip: the second one hangs beside it, under the receiver
		"mag_models": {"jungle_mag": "models/magazine/mag_jungle_low.glb"},
		"optic_cuts": [[0.755, 0.853, 0.0037], [0.2296, 0.3259, 0.0037]],
	},
	# Double-barrel: two shells in the barrels, so no magazine but the shell holder on its side; no
	# stock (it was sawn off); the choke and suppressors screw on.
	"sawn_off": {
		"fp_model": "GunModel_sawn_off",
		"held_model": "Model",
		"muzzle_point": Vector3.ZERO,
		"muzzle_axis": Vector3(0.0, 0.0, -1.0),
		"kind": "shotgun",
		"traits": {"recoil": 1.3},
		"allowed": {
			"magazine": ["shell_holder"],
			"stock": [],
			# v0.16.1: one device on each barrel. A bottle won't go on barrels 27 mm apart.
			"muzzle": ["muzzle_brake", "silencer", "shotgun_choke"],
		},
		# v0.17 (jo): its shell holder is a two-shell card (two barrels) and reloads 40% quicker
		"mag_models": {"shell_holder": "models/magazine/mag_shell_holder_2.glb"},
		"mag_size": 1.5,                # v0.30.0: its shells as big as the ones that go in
		"att_stats": {"shell_holder": {"reload": 0.6, "recoil": 1.05, "spread": 1.05}},
		# v0.16.1: twin builds, in the gun model's space (tools: build_twin_muzzles.py). "tip" is the
		# front, where the flash comes out.
		"muzzle_models": {
			"muzzle_brake": {"model": "models/muzzle/sawn_off/muzzle_brake.glb", "tip": Vector3(0.0, 0.0, -0.0904)},
			"silencer": {"model": "models/muzzle/sawn_off/silencer.glb", "tip": Vector3(0.0, 0.0, -0.236)},
			"shotgun_choke": {"model": "models/muzzle/sawn_off/shotgun_choke.glb", "tip": Vector3(0.0, 0.0, -0.0688)},
		},
	},
	# Short-range automatic: no long-range optic or stock.
	"ga_smg": {
		"fp_model": "GunModel_ga_smg",
		"held_model": "Model",
		"muzzle_point": Vector3.ZERO,
		"muzzle_axis": Vector3(0.0, 0.0, -1.0),
		"kind": "rifle",
		"traits": {"recoil": 0.85, "aim_speed": 1.1},
		# v0.17 (jo): optics forward, on the top rail (ga_smg.glb: z 0.066-0.228, 30.9 mm up), their back end
		# just in front of the rear sight; the rear aperture and the front post come off (anything over
		# 3.6 mm / 0.6 mm above the rail there), so nothing overhangs the receiver's end or pokes up.
		"optic_rear": 0.433,                        # 0.228 / 0.5257
		# v0.17 (jo): a fitted stock takes the place of its own folding stock (Body_2: from z 0.281, top
		# line 2 mm under the receiver's middle, 245 mm long), lined up with it, and that one is hidden
		"stock_point": Vector3(0.0, -0.002, 0.281),
		"stock_span": 0.245,
		"stock_hide": ["body_2"],
		# v0.34.0: magazines as slim as its own (the rifle ones were too wide for its grip)
		"mag_models": {
			"extended_mag": "models/magazine/mag_extended_smg.glb",
			"fast_mag": "models/magazine/mag_fast_smg.glb",
			"homemade_mag": "models/magazine/mag_homemade_smg.glb",
			"jungle_mag": "models/magazine/mag_jungle_smg.glb",
			"drum_mag": "models/magazine/mag_drum_smg.glb",
			"twin_drum": "models/magazine/mag_twin_drum_smg.glb",
		},
		"optic_cuts": [[0.4356, 0.4803, 0.0068], [0.0285, 0.1237, 0.0011]],
		"allowed": {
			"grip": [],                             # v0.17 (jo): no grips on the SMG (grip tape still fits)
			"optic": ["reflex", "micro_dot", "red_dot", "holographic", "prism_sight", "homemade_scope"],
			"stock": ["folding_stock", "recoil_pad", "skeleton_stock", "homemade_stock"],
		},
	},
	# 100-round box: no magazine fits. Heavy: slow to aim in and to walk with, and it kicks.
	"lmg": {
		"fp_model": "GunModel_lmg",
		"held_model": "Model",
		"muzzle_point": Vector3.ZERO,
		"muzzle_axis": Vector3(0.0, 0.0, -1.0),
		"kind": "rifle",
		# v0.17 (jo): aims in 20% slower than before (0.65 -> 0.52); 6 degrees more spread from the hip
		# (not as bad as the DKS-501). v0.24 (jo): reloads 12x slower (was 4x);
		# v0.27.2 (jo): 5.25 seconds, as long as its own reload clip ("length" in lmg_clips.json): 5.25 / the rifle's 2.1
		"traits": {"recoil": 1.25, "aim_speed": 0.52, "move_speed": 0.85, "reload": 2.5, "hip_spread_deg": 6.0},
		"allowed": {
			"magazine": [],
			"grip": ["homemade_grip", "angled_grip", "stubby_grip", "vertical_grip", "skeleton_grip"],     # it has a bipod already
			"stock": ["heavy_stock"],               # v0.17: the heavy stock only (no skeleton stock)
			"optic": ["reflex", "micro_dot", "red_dot", "holographic", "prism_sight", "acog", "homemade_scope"],
		},
		# v0.17 (jo): always has the heavy stock on, free and locked (its stats count, and it is shown)
		"builtin": {"stock": "heavy_stock"},
		"builtin_shown": ["stock"],
		# v0.17 (jo): grips sit flush under the handguard, behind the folded bipod (which hangs 5 mm lower)
		"grip_flush": true,
		# v0.17: optics on the feed cover (lmg.glb: 32.9 mm up, z 0.56-0.645), back end where the rear sight
		# was; the rear sight (to 63.9 mm) and the front post on the gas block (62 mm) come off
		"optic_rear": 0.6946,                       # 0.705 / 1.015
		"optic_cuts": [[0.6355, 0.7000, 0.0253], [0.2010, 0.2286, 0.0061]],
		"optic_raise": {"reflex": 0.010, "micro_dot": 0.004},             # v0.35.0: its cover hid the lower half of the window
	},
	# Crude single-shot-at-a-time pistol: jams 1 shot in 8 (on top of a home-made magazine's 1 in 10).
	"homemade_pistol": {
		"fp_model": "GunModel_homemade_pistol",
		"held_model": "Model",
		"muzzle_point": Vector3.ZERO,
		"muzzle_axis": Vector3(0.0, 0.0, -1.0),
		"kind": "pistol",
		"traits": {"jam": 0.125, "recoil": 1.15},
	},
	# ---- v0.37.0 guns
	"battle_rifle": {
		"fp_model": "GunModel_battle_rifle",
		"held_model": "Model",
		"muzzle_point": Vector3.ZERO,
		"muzzle_axis": Vector3(0.0, 0.0, -1.0),
		"kind": "rifle",
		"traits": {"aim_speed": 0.9},
		"allowed": {"stock": ["recoil_pad"]},           # its stock and fore-end are one piece of wood
		"optic_cuts": [[0.6780, 0.7600, 0.0165]],       # its peep sight comes off for an optic
	},
	"duty_pistol": {
		"fp_model": "GunModel_duty_pistol",
		"held_model": "Model",
		"muzzle_point": Vector3.ZERO,
		"muzzle_axis": Vector3(0.0, 0.0, -1.0),
		"kind": "pistol",
		"traits": {"recoil": 0.85, "aim_speed": 1.1},
		"mag_slim": Vector3(0.74, 1.0, 0.84),
	},
	"pump_shotgun": {
		"fp_model": "GunModel_pump_shotgun",
		"held_model": "Model",
		"muzzle_point": Vector3.ZERO,
		"muzzle_axis": Vector3(0.0, 0.0, -1.0),
		"kind": "shotgun",
		"allowed": {"magazine": ["shell_holder"], "stock": ["recoil_pad"]},      # its own long tube; no drum goes on it
	},
	# v0.38.0: five more
	"navy_revolver": {
		"fp_model": "GunModel_navy_revolver", "held_model": "Model", "muzzle_point": Vector3.ZERO, "muzzle_axis": Vector3(0.0, 0.0, -1.0),
		"kind": "pistol",
		"traits": {"recoil": 1.1, "aim_speed": 0.95},
		"allowed": {"muzzle": [], "optic": [], "magazine": [], "stock": [], "laser": [], "grip": ["grip_tape"]},     # an old one: nothing to fit things on
	},
	"crossbow": {
		"fp_model": "GunModel_crossbow", "held_model": "Model", "muzzle_point": Vector3.ZERO, "muzzle_axis": Vector3(0.0, 0.0, -1.0),
		"kind": "rifle",
		"traits": {"recoil": 0.6, "aim_speed": 0.95, "reload": 1.238},          # 2.6 seconds, as long as its reload clip
		"allowed": {"optic": [], "magazine": [], "grip": ["grip_tape"], "stock": []},
		"laser_spot": [0.0650, 0.175],          # under the fore-end: the string and the bolt need the top and the sides
		"builtin": {"muzzle": "silencer"},      # nobody hears a string
	},
	"hunting_rifle": {
		"fp_model": "GunModel_hunting_rifle", "held_model": "Model", "muzzle_point": Vector3.ZERO, "muzzle_axis": Vector3(0.0, 0.0, -1.0),
		"kind": "rifle",
		"traits": {"aim_speed": 0.85, "hip_spread_deg": 3.0},
		"allowed": {"magazine": [], "grip": ["grip_tape"], "stock": ["recoil_pad"]},       # one piece of wood
		"optic_rear": 0.7000,
		"optic_top": 0.0143,                    # on the bridge over the bolt; the cuts are measured from the bore line
		"optic_cuts": [[0.6700, 0.7100, 0.0145], [0.0710, 0.1230, 0.0136]],
	},
	"typewriter": {
		"fp_model": "GunModel_typewriter", "held_model": "Model", "muzzle_point": Vector3.ZERO, "muzzle_axis": Vector3(0.0, 0.0, -1.0),
		"kind": "rifle",
		"traits": {"recoil": 1.05, "aim_speed": 0.95},
		"allowed": {"magazine": [], "grip": ["grip_tape"], "stock": []},        # its own two wooden grips
		"optic_rear": 0.8200,
		"optic_top": 0.0428,
		"optic_cuts": [[0.8600, 0.9700, 0.0372], [0.1230, 0.1780, 0.0212]],
	},
	# v0.39.0
	"ak47": {
		"fp_model": "GunModel_ak47", "held_model": "Model", "muzzle_point": Vector3.ZERO, "muzzle_axis": Vector3(0.0, 0.0, -1.0),
		"kind": "rifle",
		"traits": {"recoil": 1.2, "aim_speed": 0.95},
		"optic_rear": 0.7000,
		"optic_top": 0.0445,                    # flat on the dust cover; the notch and the front post come off
		"optic_cuts": [[0.3850, 0.4750, 0.0510]],
		"stock_point": Vector3(0.0, -0.0040, 0.6684),
		"stock_span": 0.2116,
		"stock_hide": ["stock"],
	},
	"magnum": {
		"fp_model": "GunModel_magnum", "held_model": "Model", "muzzle_point": Vector3.ZERO, "muzzle_axis": Vector3(0.0, 0.0, -1.0),
		"kind": "pistol",
		"traits": {"recoil": 1.35, "aim_speed": 0.9, "reload": 1.25},
		"allowed": {"muzzle": [], "magazine": [], "stock": [], "grip": ["grip_tape"], "optic": ["reflex", "micro_dot", "red_dot"]},      # a revolver: nothing on the muzzle, no magazine
		"optic_rear": 0.6050,
		"optic_top": 0.0568,                    # on the strap over the cylinder
	},
	"heavy_mg": {
		"fp_model": "GunModel_heavy_mg", "held_model": "Model", "muzzle_point": Vector3.ZERO, "muzzle_axis": Vector3(0.0, 0.0, -1.0),
		"kind": "rifle",
		"traits": {"recoil": 1.4, "aim_speed": 0.48, "move_speed": 0.82, "reload": 2.5, "hip_spread_deg": 6.0},
		"allowed": {"magazine": [], "grip": ["grip_tape"], "stock": ["recoil_pad"], "optic": ["reflex", "micro_dot", "red_dot", "holographic", "prism_sight", "acog", "homemade_scope"]},
		"optic_rear": 0.6050,
		"optic_top": 0.0362,
		"optic_cuts": [[0.6000, 0.6480, 0.0365], [0.1280, 0.1580, 0.0133]],
	},
}

const FIT_META := &"ga_fit"
const NODES_META := &"ga_nodes"
const HIDDEN_META := &"ga_hidden"
const FLASH_META := &"ga_flash"
const SMOKE_META := &"ga_smoke"
const TRIES_META := &"ga_tries"
const AXIS_META := &"ga_axis"
const HOLD_META := &"ga_hold"           # [the game's transform, ours] on a held gun
const MAG_META := &"ga_mag"             # {model, base, att, kind} of the magazine fitted on a gun
const AIM_BASE_META := &"ga_aim_base"   # the hand's own aim-in / aim-out speeds
const MOVE_BASE_META := &"ga_move_base" # the player's own walk / sprint / crouch speeds
const MESH_META := &"ga_meshes"         # [[mesh instance, its own mesh], ...] cut to hide the gun's magazine

# ---- MAGAZINES -------------------------------------------------------------------------------
# A magazine model is matched to the gun's own magazine (found by name, "mag", in the gun's parts
# or its first-person skeleton) and the gun's one is hidden. Otherwise it goes where the gun's shape
# says (in front of the pistol grip; a pistol's grip bottom), sized to the gun's length.
const MAG_REF := {"pistol": 0.135, "rifle": 0.174, "shotgun": 0.174}   # a standard magazine's height in the models (m)
const MAG_INSIDE := {"pistol": 0.125, "rifle": 0.038, "shotgun": 0.016}   # of which inside the gun (v0.30.0: shotgun was 0.038, its drum came out through the top)
const MAG_GUN_REF := {"pistol": 0.19, "rifle": 0.85, "shotgun": 0.95}   # the real gun length the models go with
const MAG_SKIP := ["button", "eject", "release", "catch", "well", "magnet", "lock"]  # not the magazine
const MAG_ANIM_FILE := "mag_anims.json"
const REMOTE_RELOAD := {"pistol": 1.6, "rifle": 2.2, "shotgun": 2.6}   # other players' reload, seconds (a guess)
const JAM_TIME := 0.9                   # seconds a jam stops the gun

var hood
var _mod_id := "gun_attachments"
var _mod: Dictionary = {}
var _combat_base: Script = null
var _combat_ext: Script = null
var _flash_ext: Script = null
var _window_script: Script = null
var _shop_ext: Script = null
var _hmu_heists: Script = null
var _hmu_tree: Script = null
var _hmu_dealer: Script = null
var _key_hints: Node = null             # v0.17: key_hints.gd
var _craft_tab_script: Script = null    # v0.17: crafting_tab.gd
var _icon_style: Script = null          # v0.17: guns/icon_style.gd
var _craft_glyph: Texture2D = null
var _craft_check_t := 0.0
var _crafting := {}                     # host: player instance id -> {"row", "end", "player"}
var _my_craft := {}                     # this machine's player: {"id", "start", "end"}
var _zoom_pick := {}                    # v0.17: optic id -> which of its "zooms" is in use
var _heists_base: Script = null
var _npc_base: Script = null
var _tree_base: Script = null
var _shop_base: Script = null
var _models := {}                       # att -> {scene, axis, rear_point, length}
var _items := {}                        # att -> ItemData
var _profiles := {}                     # gun id (String) -> profile
var _guns := {}                         # host: account -> {gun: {slot: att}} (what is on each gun)
var _effective := {}                    # clients: peer -> {gun: {slot: att}}, sent by the host
var _wear := {}                         # host: account -> {gun: {slot: shots left}} (attachments that wear out)
var _wear_seen := {}                    # clients: peer -> {gun: {slot: shots left}}, sent by the host
var _session := ""                      # host: the save and world the fittings in _guns belong to
var _table_sent := ""
var _table_t := 0.0
var _vis_t := 0.0
var _fp_views := {}                     # player instance id -> Array of gun views
var _grip_spots := {}                   # "gun|fp/held" -> where grips go, in the muzzle's parent space
var _shot_cache := {}
var _recoil = Recoil.new()              # v0.18: climb, spread build-up and stance (guns/recoil.gd)
var _rs = ReshapeParts.new()            # v0.23: which guns are Reshape Arms' (left alone)
var ATTACHMENTS: Dictionary = BASE_ATTACHMENTS.duplicate(true)
var _rs_check_t := 0.0
var _rs_asked := {}                     # "gun|slot" -> msec a take-off was asked (no repeats while the host answers)
var _retro_cache := {}
var _window: Control = null
var _window_layer: CanvasLayer = null
var _hmu_ok := {}                       # what was hooked, for the log
var _hold_on := HOLD_BY_GRIP
var _hold_points := {}                  # gun id -> where the hand goes, in the held gun's space (or null)
var _shop_note := ""                    # the last problem logged about the shop window
var _shop_exts := {}                    # script path -> shop_ext.gd built on top of that script
var _refunds := {}                      # account -> {att: count}: fitted attachments that no longer fit (v0.16.1), given back
var _refund_t := 0.0
var _planners: Array = []             # v0.16.2: planner windows (weakrefs) whose UPGRADES tree is watched for
var _planner_t := 0.0
var _tree_exts := {}                    # script path -> unlocks_tree.gd built on top of that script
var _combat_exts := {}                  # v0.17.4: script path -> combat_ext.gd built on top of another mod's Combat script
var _combat_said := {}                  # v0.17.4: Combat scripts already logged
var _own_muzzles := {}                  # v0.16.1: a gun's own muzzle device builds, by file (rel path -> Node3D)
var _mag_models := {}                   # "att|kind" -> magazine model scene
var _mag_spots := {}                    # "gun|fp/held|mount" -> where the magazine goes (gun space)
var _cut_cache := {}                    # "mesh id|region" -> the mesh without the gun's own magazine
var _parts_logged := {}                 # "gun|fp/held" -> true once its parts are in the log
var _mag_anims := {}                    # animation name -> {keys, pivot, shells} (mag_anims.json)
var _playing := {}                      # model instance id -> animation playing on it
var _base_mag := {}                     # gun id -> the gun's own magazine size
var _mag_set := {}                      # gun id -> the size this mod last gave the gun item
var _mag_sync_t := 0.0
var _jungle := {}                       # gun id -> reloads done with a jungle mag (local player)
var _reload_anim := {}                  # the local player's quicker or slower reload: gun, until, wait
var _reload_said := {}                  # gun -> how its first-person reload was sped up (logged once)
var _laser_on := true                   # the local player's laser switch (LASER_KEY)
var _my_live := {"on": true, "aim": false}   # the local player's laser (switch and drop-outs) and aim
var _drop_until := 0.0                  # home-made laser: out until then
var _drop_next := 0.0
var _live := {}                         # host: peer -> {"on", "aim"} (each player's machine says)
var _laser_seen := {}                   # clients: peer -> laser on (sent by the host)
var _colors := {}                       # host: account -> {gun: laser colour}
var _colors_seen := {}                  # clients: peer -> {gun: laser colour}
var _lit_since := {}                    # player instance id -> when their laser came on (seconds)
var _laser_late: Node = null
var _laser_pose := {}                   # player instance id -> how their gun was held (LaserLook.follow)
var _beams := {}                        # player instance id -> what laser_look.gd made
var _was_aiming := false
var _aim_boost_left := 0.0
var _beam_said := ""                    # the local player's beam, as last logged
var _notice_t := 0.0
var _noticed := {}                      # host: npc instance id -> {npc, range, secs, f} (its own values)


const Extras := preload("res://mods/gun_attachments/extras.gd")   # v0.37.0: skins, builds, kills
const PathGuard := preload("res://mods/gun_attachments/path_guard.gd")   # v0.37.0: the upgrade path stays whatever other mods do
var extras: Extras = null
var guard: PathGuard = null


## What the gun range (gun_range.gd) shoots with: this gun's numbers with these attachments on it.
func range_stats(gun: StringName, row: Dictionary) -> Dictionary:
	var item := ItemDB.get_item(gun)
	var full := base_row(gun)
	full.merge(row, true)
	var st := _with_traits(combine(full, gun), traits_of(gun))
	var optic: Dictionary = ATTACHMENTS.get(String(full.get("optic", "")), {})
	var pellets := maxi(1, item.pellet_count)
	return {
		"damage": item.damage * float(st.damage), "pellets": pellets, "head": 1.5 if pellets == 1 else 1.2,
		"gap": maxf(0.05, item.attack_cooldown / maxf(float(st.fire_rate), 0.25) + float(st.fire_delay)),
		"hip": _floored(item, item.spread_degrees * float(st.spread) * float(st.hip_spread)) + maxf(0.0, float(st.get("hip_spread_deg", 0.0))),
		"aimed": _floored(item, item.spread_degrees * float(st.spread) * float(st.aim_spread)),
		"kick": (4.6 if pellets > 1 else 2.2) * float(st.recoil), "aim_speed": float(st.get("aim_speed", 1.0)),
		"reload": (1.33 if pellets > 1 else (2.1 if bool(item.get(&"long_gun")) else 1.87)) * float(st.reload),
		"mag": capacity_for(gun, full) if item.uses_magazine() else 2, "loud": float(st.loudness), "flash": clampf(float(st.flash), 0.0, 1.4),
		"zoom": clampf(float(optic.get("zoom", 1.35)), 1.2, 4.0) if String(full.get("optic", "")) != "" else (4.0 if gun == &"dks501" or gun == &"sniper_rifle" else 1.35),
	}


## range_hands.gd: the node of a gun this mod adds, or null (one of the game's own).
func gun_node_of(id: StringName) -> Node:
	for gid: Variant in _gun_nodes:
		var node: Variant = _gun_nodes[gid]
		var its: Variant = (node as Node).get(&"_item") if is_instance_valid(node) else null
		if its is ItemData and (its as ItemData).id == id:
			return node as Node
	return null


## An optic's settings, with the zoom that is picked now.
func optic_def(att: String) -> Dictionary:
	var def: Dictionary = (ATTACHMENTS.get(att, {}) as Dictionary).duplicate()
	def["zoom"] = _optic_zoom(att)
	return def


func next_zoom(att: String) -> bool:
	var zooms: Array = (ATTACHMENTS.get(att, {}) as Dictionary).get("zooms", [])
	if zooms.size() < 2:
		return false
	_zoom_pick[att] = (int(_zoom_pick.get(att, 0)) + 1) % zooms.size()
	return true


## The view on the gun range: its clips, what is fitted, the skin and the laser's colour, as on the player's own.
func dress_range(stand_in: Node, view: Node3D, item: ItemData, row: Dictionary) -> void:
	if item.id == &"rifle":
		_rifle_clips(view)
	elif item.id == &"shotgun":
		_shotgun_clips(view)
	_apply(view, true, item.id, item, row)
	if extras != null:
		extras.dress_preview(view, item)
	_tint_laser(view, laser_color_of(_local_player(), item.id))
	view.set_meta(&"ga_range_player", stand_in)


## A shot on the range: the gun's own sound, only on this machine.
func range_sound(item: ItemData, st: Dictionary) -> void:
	var me := _local_player()
	if me == null:
		return
	var db := linear_to_db(clampf(float(st.loud), 0.05, 1.5)) - 5.0
	var name_s: StringName = &"shotgun" if item.pellet_count > 1 else (&"rifle" if bool(item.get(&"long_gun")) or item.automatic else &"gunshot")
	Sfx.play_at(name_s, me, -10.0 + db, randf_range(0.93, 1.07), 6.0, 4.0, 1.0 + db)


# What path_guard.gd puts back when it goes missing: this mod's columns and every row in them.
func _guard_path() -> void:
	if guard == null:
		return
	var cols: Array = (PERK_COLUMNS + GUN_PATH_COLUMNS).map(func(c: Dictionary) -> String: return String(c.id))
	var rows: Array = []
	for row: Variant in _hmu_reg().get("perks", []):
		if row is Dictionary and cols.has(String((row as Dictionary).get("column", ""))):
			rows.append(String((row as Dictionary).get("id", "")))
	guard.remember(cols, rows)


func _mod_init(h, mod: Dictionary) -> void:
	hood = h
	_mod = mod
	_mod_id = str(mod.get("id", _mod_id))
	Engine.set_meta(MOD_META, self)
	add_to_group(&"gun_attachments_mod")
	_start_bundled_guns()
	_combat_base = load(COMBAT_SCRIPT) as Script
	_heists_base = load(HEISTS_SCRIPT) as Script
	_npc_base = load(NPC_SCRIPT) as Script
	_tree_base = load(TREE_SCRIPT) as Script
	_shop_base = load(SHOP_SCRIPT) as Script
	_combat_ext = _load_own(COMBAT_EXT)
	_flash_ext = _load_own(FLASH_EXT)
	_window_script = _load_own(WINDOW_SCRIPT)
	_shop_ext = _load_own(SHOP_EXT)
	_hmu_heists = _load_own(HMU_HEISTS)
	_hmu_tree = _load_own(HMU_TREE)
	_hmu_dealer = _load_own(HMU_DEALER)
	_craft_tab_script = _load_own(CRAFT_TAB)
	var over_script := _load_own(CRAFT_OVER) if _craft_tab_script != null else null
	if over_script != null:
		var over := over_script.new() as Node
		over.name = "CraftingOver"
		over.set(&"ga", self)
		add_child(over)
	_craft_glyph = _load_png(CRAFT_GLYPH)
	if _key_hints == null or not is_instance_valid(_key_hints):
		var hints_script := _load_own(KEY_HINTS)
		if hints_script != null:
			_key_hints = hints_script.new() as Node
			_key_hints.name = "GAKeyHints"
			_key_hints.set(&"log_fn", _log)
			add_child(_key_hints)
	for id: String in BUILTIN_PROFILES:
		_profiles[id] = (BUILTIN_PROFILES[id] as Dictionary).duplicate(true)
	var loaded := 0
	for att: String in ATTACHMENTS:
		if _load_attachment_model(att):
			loaded += 1
	var mags := _load_mag_models()
	_load_mag_anims()
	_register_items()
	_register_recipes()
	if not ItemDB.database_loaded.is_connected(_on_items_reloaded):
		ItemDB.database_loaded.connect(_on_items_reloaded)
	if not SaveGame.saved.is_connected(_on_game_saved):
		SaveGame.saved.connect(_on_game_saved)
		SaveGame.household_wiped.connect(_on_household_wiped)
	if not Net.session_started.is_connected(_on_session_started):
		Net.session_started.connect(_on_session_started)
		Net.session_ended.connect(_on_session_ended)
	_register_unlocks()
	_story_homemade()
	extras = Extras.new()
	add_child(extras)
	extras.start(self)
	var look_script := _load_own("guns/inspect.gd")
	if look_script != null:
		inspect = look_script.new() as Node
		inspect.set(&"mod", self)
		add_child(inspect)
	var walk_script := _load_own("walkthrough.gd")
	if walk_script != null:
		walkthrough = walk_script.new() as Node
		walkthrough.set(&"mod", self)
		walkthrough.set(&"keys", [MENU_KEY, LASER_KEY, ZOOM_KEY])
		walkthrough.set(&"file", extras.mine)
		add_child(walkthrough)
	guard = PathGuard.new()
	guard.mod = self
	add_child(guard)
	_guard_path()
	_hook_heists()
	_hook_tree()
	_render_icons.call_deferred()
	_log("Gun Attachments %s ready (U = gunsmith, L = laser on/off) | %d/%d models | %d magazine models, %d animations | combat %s | unlocks %s | shop tab %s" % [
		VERSION, loaded, ATTACHMENTS.size(), mags, _mag_anims.size(), "ok" if _combat_ext != null else "MISSING",
		"ok" if _hmu_heists != null and _hmu_tree != null and _hmu_dealer != null else "MISSING",
		"ok" if _shop_ext != null else "MISSING"])


func _ready() -> void:
	_hook_tree()
	var mp := multiplayer
	if not mp.peer_connected.is_connected(_on_peer_connected):
		mp.peer_connected.connect(_on_peer_connected)
		mp.peer_disconnected.connect(_on_peer_disconnected)


func _exit_tree() -> void:
	if Engine.has_meta(MOD_META) and Engine.get_meta(MOD_META) == self:
		Engine.remove_meta(MOD_META)
	for att: String in _models:
		var scene = (_models[att] as Dictionary).get("scene")
		if scene is Node and is_instance_valid(scene):
			(scene as Node).free()
	_models.clear()
	for key: String in _mag_models:
		if is_instance_valid(_mag_models[key]):
			(_mag_models[key] as Node).free()
	_mag_models.clear()
	_cut_cache.clear()
	_restore_mag_sizes()
	for id: Variant in _noticed.keys():
		_unnotice(id)
	_restore_handling()
	_optic_off()
	for b: Variant in _beams.values():             # the beams are in the game's world, not under this node
		var beam_root: Variant = (b as Dictionary).get("root")
		if is_instance_valid(beam_root):
			(beam_root as Node).queue_free()
	_beams.clear()


func _input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	var key: Key = k.keycode if k.keycode != KEY_NONE else k.physical_keycode
	if key == MENU_KEY:
		if _toggle_menu():
			get_viewport().set_input_as_handled()
	elif key == LASER_KEY and not k.shift_pressed and not k.ctrl_pressed and not k.alt_pressed:
		if _toggle_laser():
			get_viewport().set_input_as_handled()
	elif key == ZOOM_KEY and not k.shift_pressed and not k.ctrl_pressed and not k.alt_pressed:
		if _toggle_optic_zoom():
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	_tick_session()
	_tick_gun_items(delta)
	_tick_table(delta)
	_tick_refunds(delta)
	_tick_death_loss(delta)
	_tick_crafts(delta)
	_tick_planners(delta)
	_tick_made(delta)
	var t1 := Time.get_ticks_usec()
	_tick_visuals(delta)
	var t2 := Time.get_ticks_usec()
	_tick_anims()
	_tick_reload_anim(delta)
	var t3 := Time.get_ticks_usec()
	_tick_lasers(delta)
	_tick_hints()
	_tick_reshape_parts(delta)
	var t4 := Time.get_ticks_usec()
	_mag_sync_t -= delta
	if _mag_sync_t <= 0.0:
		_mag_sync_t = 0.25
		_sync_local_mags()
	_perf_note(delta, [t1 - t0, t2 - t1, t3 - t2, t4 - t3, Time.get_ticks_usec() - t4])


# ---- HOME-MADE KIT (v0.21) -------------------------------------------------------------------------
# The host marks each home-made item (homemade_items) once a player of the crew has it in their bag
# (just crafted, or picked up): the shared add-on (unlocks_heists.gd v3) opens the Home-made Kit goal
# once all are marked, and saves the marks with the unlocks.
var _made_t := 0.0
var _made_all := false                  # every item marked (stops looking)
var _made_said := {}


func _tick_made(delta: float) -> void:
	_made_t -= delta
	if _made_t > 0.0 or _made_all or not _is_host():
		return
	_made_t = 1.0
	var heists := get_node_or_null(^"/root/Heists")
	if heists == null or not heists.has_method(&"hmu_mark_made") or not heists.has_method(&"hmu_craft_missing"):
		return
	var missing: Array = heists.call(&"hmu_craft_missing", &"ga_homemade_kit")
	if missing.is_empty():
		_made_all = _hmu_row_exists(&"ga_homemade_kit")
		return
	for node: Node in get_tree().get_nodes_in_group(&"player"):
		var inv: Variant = node.get(&"inventory") if is_instance_valid(node) else null
		if not (inv is Object) or not is_instance_valid(inv) or not (inv as Object).has_method(&"count_of"):
			continue
		for item: Variant in missing:
			if int((inv as Object).call(&"count_of", StringName(item))) > 0 \
					and bool(heists.call(&"hmu_mark_made", StringName(item))) and not _made_said.has(item):
				_made_said[item] = true
				_log("Home-made Kit: %s made (%d left)" % [String(item),
					(heists.call(&"hmu_craft_missing", &"ga_homemade_kit") as Array).size()])


func _hmu_row_exists(id: StringName) -> bool:
	for row: Variant in _hmu_reg().get("perks", []):
		if row is Dictionary and StringName((row as Dictionary).get("id", &"")) == id:
			return true
	return false


# ---- STORY (v0.22, jo) ------------------------------------------------------------------------------
# The First Job's "Go to the black market" and "Buy a gun from the arms dealer" become one step:
# craft a Home-made Pistol (the gun row keeps its id, heist_guns, so saves and the rows after it still
# work). The quest list is a static var of the game's QuestCatalog, so it is changed in place here. Tino
# hands over what it takes (patches.json: his talk's grant, toast and two lines).
const STORY_QUEST := &"story_heist"
const STORY_GUN_ROW := &"heist_guns"
const STORY_MARKET_ROW := &"heist_market"


func _story_homemade() -> void:
	var quests: Variant = QuestCatalog.QUESTS
	if not (quests is Array):
		return
	for q: Variant in quests:
		if not (q is Dictionary) or StringName((q as Dictionary).get("id", &"")) != STORY_QUEST:
			continue
		var objs: Array = (q as Dictionary).get("objectives", [])
		var gun: Dictionary = {}
		for i in range(objs.size() - 1, -1, -1):
			var row := objs[i] as Dictionary
			if row == null:
				continue
			if StringName(row.get("id", &"")) == STORY_MARKET_ROW:
				objs.remove_at(i)
			elif StringName(row.get("id", &"")) == STORY_GUN_ROW:
				gun = row
		if gun.is_empty():
			_err("story: the First Job's gun step wasn't found: it still asks for a bought gun")
			return
		gun["text"] = "Craft a Home-made Pistol"
		gun["description"] = "Open your bag and use the Crafting tab: 4 Metal Scrap, 2 Screw Bags and a Gear make a " \
			+ "Home-made Pistol. Tino handed you the parts and some rounds. A gun you already own counts once it's on you."
		gun["show_if"] = [&"heist_van"]
		gun.erase("event")
		gun.erase("key")
		gun.erase("waypoint")
		gun.erase("mark")
		gun["when"] = {"any": [{"kind": &"has_item", "item": &"homemade_pistol"}, {"kind": &"crew_gun"},
			{"kind": &"heist_done", "heist": QuestCatalog.FIRST_HEIST}]}
		var rewind: Variant = (q as Dictionary).get("rewind", {})
		if rewind is Dictionary and (rewind as Dictionary).get("fallback") is Dictionary:
			((rewind as Dictionary)["fallback"] as Dictionary)["line"] = "Job's blown, and nobody's holding a gun. Craft another one."
		_log("story: the First Job asks for a crafted Home-made Pistol (no trip to the black market)")
		return


# ---- FRAME TIME (what the mod costs) -----------------------------------------------------------
# Every PERF_EVERY seconds: how long the mod took a frame (average and worst, and in which part),
# next to the game's own frame time, logged when the mod took 2 ms or more in some frame or the game
# had a slow frame (over 50 ms). So frame drops can be told apart: the mod's or the game's.
const PERF_EVERY := 10.0
const PERF_PARTS := ["session/table", "fitting attachments", "magazine anims", "lasers/optics/handling", "magazine sync"]
var _perf_t := 0.0
var _perf_frames := 0
var _perf_sum := 0
var _perf_worst := 0
var _perf_worst_part := 0
var _perf_parts := [0, 0, 0, 0, 0]
var _perf_slow := 0
var _perf_long := 0.0


func _perf_note(delta: float, parts: Array) -> void:
	var total := 0
	for i in parts.size():
		total += int(parts[i])
		_perf_parts[i] = int(_perf_parts[i]) + int(parts[i])
	_perf_sum += total
	_perf_frames += 1
	if total > _perf_worst:
		_perf_worst = total
		var big := 0
		for i in parts.size():
			if int(parts[i]) > int(parts[big]):
				big = i
		_perf_worst_part = big
	if delta > 0.05:
		_perf_slow += 1
		_perf_long = maxf(_perf_long, delta)
	_perf_t += delta
	if _perf_t < PERF_EVERY:
		return
	if _perf_worst >= 2000 or _perf_slow > 0:
		var share: Array[String] = []
		for i in _perf_parts.size():
			share.append("%s %.2f" % [PERF_PARTS[i], float(_perf_parts[i]) / 1000.0 / maxf(1.0, _perf_frames)])
		_log("perf: the mod took %.2f ms a frame on average, %.1f ms at worst (in %s) | %d slow game frame%s (worst %.0f ms) at %d fps | ms a frame: %s" % [
			float(_perf_sum) / 1000.0 / maxf(1.0, _perf_frames), float(_perf_worst) / 1000.0, PERF_PARTS[_perf_worst_part],
			_perf_slow, "" if _perf_slow == 1 else "s", _perf_long * 1000.0, Engine.get_frames_per_second(), ", ".join(share)])
	_perf_t = 0.0
	_perf_frames = 0
	_perf_sum = 0
	_perf_worst = 0
	_perf_parts = [0, 0, 0, 0, 0]
	_perf_slow = 0
	_perf_long = 0.0


# ---- PUBLIC API -----------------------------------------------------------------------------

## Tells the mod how to fit attachments to a gun. Every key is optional:
##   "kind": "pistol", "shotgun" or "rifle" (otherwise worked out from the item)
##   "allowed": {"muzzle": ["silencer", ...]}: only these fit (and only if their "fits" allows)
##   "builtin": {"muzzle": "silencer"}: always counts as fitted, free, and the slot can't change
##   "fp_model" / "held_model": name of the gun's model node in its first-person view / held scene
##   "muzzle_point", "muzzle_axis": the bare barrel's end and direction, in that model's own units
##   "grip_point", "grip_up": where a grip clamps on (under the barrel) and which way is up, in that
##       model's units. Without it the spot is found from the gun's shape (GRIP_AT).
##   "hide": {"muzzle": ["part", ...]}: model parts hidden while a muzzle attachment is fitted
##   "size": multiplier for every attachment on this gun
##   "game_look": false keeps the attachments' own textures (for guns that keep theirs)
func register_gun(id: StringName, profile: Dictionary) -> void:
	_profiles[String(id)] = profile.duplicate(true)
	_refit_all()


func attachments() -> Dictionary:
	return ATTACHMENTS


func slots() -> Array[String]:
	return SLOTS


func layout_slots() -> Array[String]:
	return LAYOUT_SLOTS


func slot_names() -> Dictionary:
	return SLOT_NAMES


func menu_key_name() -> String:
	return OS.get_keycode_string(MENU_KEY)


func item_id_of(att: String) -> StringName:
	return StringName(ITEM_PREFIX + att)


## The dealer's Attachments tab: every attachment item it can sell (crafted ones are not sold).
func shop_item_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for att: String in UNLOCK_ORDER:
		if ATTACHMENTS.has(att) and not is_crafted(att):
			out.append(item_id_of(att))
	for att: String in ATTACHMENTS:
		if not is_crafted(att) and not out.has(item_id_of(att)):
			out.append(item_id_of(att))
	return out


## Which group it is shown in (UPGRADES column, dealer page): its "category", or else its slot.
func category_of(att: String) -> String:
	var def: Dictionary = ATTACHMENTS.get(att, {})
	return String(def.get("category", def.get("slot", "")))


## Made in the inventory's Crafting tab (once unlocked) instead of bought.
func is_crafted(att: String) -> bool:
	return (ATTACHMENTS.get(att, {}) as Dictionary).has("recipe")


## Shots left before the attachment in this slot falls apart, or -1 if it doesn't wear out.
func wear_left(player: Node, gun: StringName, slot: String) -> int:
	var att := String(_row_for(player, gun).get(slot, ""))
	var full := int((ATTACHMENTS.get(att, {}) as Dictionary).get("wear_shots", 0))
	if att == "" or full <= 0 or player == null or not is_instance_valid(player):
		return -1
	var worn: Dictionary = {}
	if _is_host():
		worn = _wear.get(_account_of(player), {})
	else:
		worn = _wear_seen.get(int(player.get(&"peer_id")), {})
	return clampi(int((worn.get(String(gun), {}) as Dictionary).get(slot, full)), 0, full)


## What is on this gun for this player (slot -> attachment), built-in ones included.
func fitted_on(player: Node, gun: StringName) -> Dictionary:
	return _row_for(player, gun)


## The attachments that go on this gun in this slot, in unlock order.
func options_for(gun: StringName, slot: String) -> Array[String]:
	var order: Array[String] = UNLOCK_ORDER.duplicate()
	for att: String in ATTACHMENTS:
		if not order.has(att):
			order.append(att)
	var out: Array[String] = []
	for att: String in order:
		if can_fit(gun, slot, att):
			out.append(att)
	return out


## A grip needs grip tape on this gun first (grip tape fits it and the tape slot is free to use).
func needs_tape(gun: StringName) -> bool:
	return ATTACHMENTS.has("grip_tape") and can_fit(gun, "tape", "grip_tape")


func can_fit(gun: StringName, slot: String, att: String) -> bool:
	if not ATTACHMENTS.has(att) or not SLOTS.has(slot):
		return false
	var def: Dictionary = ATTACHMENTS[att]
	if String(def.get("slot", "")) != slot:
		return false
	var item := ItemDB.get_item(gun)
	if item == null or not item.is_gun():
		return false
	if is_inside_tree() and _rs.is_gun(get_tree(), gun):
		return false                    # v0.23 (jo): nothing of this mod goes on Reshape Arms' guns
	if slot == "muzzle" and not _can_mount_muzzle(gun):
		return false                    # v0.21: nowhere to put one (Reshape's AR-15 pistol)
	var profile := _profile_of(gun)
	if (profile.get("builtin", {}) as Dictionary).has(slot):
		return false                    # the gun's own part, fixed
	if not (def.get("fits", ["pistol", "shotgun", "rifle"]) as Array).has(_kind_of(item, profile)):
		return false
	var allowed: Dictionary = profile.get("allowed", {})
	if allowed.has(slot) and not (allowed[slot] as Array).has(att):
		return false
	return true


## v0.21: a muzzle device can go on this gun: it has a muzzle point in its profile, or its held scene
## has a "Muzzle" node (read from the scene, nothing made), and fitting one hasn't failed for it this
## session. The game's guns and this mod's have one; some of Reshape Arms' don't.
var _muzzle_ok := {}                    # gun -> bool


func _can_mount_muzzle(gun: StringName) -> bool:
	if _muzzle_ok.has(gun):
		return bool(_muzzle_ok[gun])
	var ok := true
	if not _profile_of(gun).has("muzzle_point") and is_inside_tree() and _rs.is_gun(get_tree(), gun):
		ok = false
		var item := ItemDB.get_item(gun)
		for scene: Variant in [item.hand_scene, item.world_scene] if item != null else []:
			var state := (scene as PackedScene).get_state() if scene is PackedScene else null
			if state == null:
				continue
			for i in state.get_node_count():
				if String(state.get_node_name(i)) == "Muzzle":
					ok = true
		if not ok:
			_log("%s: no muzzle point on its model, so no muzzle devices are offered for it" % gun)
	_muzzle_ok[gun] = ok
	return ok


## "builtin" (fixed by the gun), "soon" (not in this version), "none" (nothing fits this gun) or "open".
func slot_state(gun: StringName, slot: String) -> String:
	if not SLOTS.has(slot):
		return "soon"
	if (_profile_of(gun).get("builtin", {}) as Dictionary).has(slot):
		return "builtin"
	if slot == "muzzle" and not _can_mount_muzzle(gun):
		return "none"
	if slot == "grip" and needs_tape(gun):
		var row := _row_for(_local_player(), gun)
		if String(row.get("tape", "")) == "" and String(row.get("grip", "")) == "":
			return "needs_tape"          # grips go on over grip tape
	return "open" if not options_for(gun, slot).is_empty() else "none"


## Asks the host to fit `att` (or take off what is there, att == "") in a slot of the local player's
## gun. The result comes back as a toast.
func request_fit(gun: StringName, slot: String, att: String) -> void:
	var p := _local_player()
	if p == null:
		return
	if _is_host():
		_tell(p, _server_fit(p, gun, slot, att))
	else:
		_rpc_fit.rpc_id(NetUtil.SERVER_ID, String(gun), slot, att)


# ---- ONE MENU WITH RESHAPE ARMS (v0.19) -----------------------------------------------------
# The gunsmith screen asks these. Without Reshape Arms (or on other guns) they give the same as
# attachments(), fitted_on(), options_for() and slot_state().

## The gunsmith screen asks these (0.19-0.22 merged Reshape Arms' parts in here; v0.23 doesn't).
func menu_defs(_gun: StringName) -> Dictionary:
	return ATTACHMENTS


func menu_fitted(player: Node, gun: StringName) -> Dictionary:
	return fitted_on(player, gun).duplicate()


func menu_options(gun: StringName, slot: String) -> Array[String]:
	return options_for(gun, slot) if SLOTS.has(slot) else ([] as Array[String])


func menu_slot_state(gun: StringName, slot: String) -> String:
	return slot_state(gun, slot) if SLOTS.has(slot) else "none"


func menu_fit(gun: StringName, slot: String, att: String) -> void:
	if att != "" or String(fitted_on(_local_player(), gun).get(slot, "")) != "":
		request_fit(gun, slot, att)


func menu_owned(player: Node, _gun: StringName, att: String) -> int:
	return owned_count(player, att)


func menu_bars(gun: StringName, row: Dictionary) -> Array[Dictionary]:
	return stat_bars(gun, row)


func menu_model(_gun: StringName, _row: Dictionary) -> Node3D:
	return null                         # the usual picture


func menu_unlocked(att: String) -> bool:
	return is_unlocked(att)


func menu_icon(att: String) -> Texture2D:
	return icon_of(att)


## v0.23 (jo): "Press U to fit attachments." on the hover text of every gun the gunsmith works on (this
## mod's guns and the game's), not on Reshape Arms' guns (their parts go on with T). Added once, when
## it is known which guns are Reshape's (a player is in the game, and Reshape Arms' gun manager is
## found or Reshape Arms isn't installed).
const RS_ARMS_NODE := ^"/root/HoodModLoader/reshape_arms"
var _hints_tagged := false


func _u_hint() -> String:
	var look: Key = inspect.get(&"key") if inspect != null else KEY_NONE
	return "Press %s to fit attachments%s." % [OS.get_keycode_string(MENU_KEY), ", %s to inspect it" % OS.get_keycode_string(look) if look != KEY_NONE else ""]


## True when the gunsmith (U) works on this gun: not one of Reshape Arms' and something fits it.
func has_gunsmith(gun: StringName) -> bool:
	if _gs_cache.has(gun):
		return bool(_gs_cache[gun])
	var yes := false
	if gun != &"" and not (is_inside_tree() and _rs.is_gun(get_tree(), gun)):
		for slot: String in SLOTS:
			if not options_for(gun, slot).is_empty():
				yes = true
				break
	if _hints_tagged:
		_gs_cache[gun] = yes            # kept once it is known which guns are Reshape's
	return yes


var _gs_cache := {}


func _tag_gun_hints() -> void:
	if _hints_tagged or _local_player() == null:
		return
	if get_node_or_null(RS_ARMS_NODE) != null and _rs.gm(get_tree()) == null:
		return                          # Reshape Arms is installed but its guns aren't known yet
	_hints_tagged = true
	var hint := _u_hint()
	var n := 0
	for v: Variant in ItemDB.items.values():
		var it := v as ItemData
		if it == null or not it.is_gun() or it.description.contains(hint) or not has_gunsmith(it.id):
			continue
		it.description = (it.description + "\n" + hint) if it.description != "" else hint
		n += 1
	_log("\"%s\" added to %d guns' hover text" % [hint, n])


## v0.23: parts that 0.20-0.22 put on this mod's guns from Reshape Arms (its suppressor, duty red
## dot, scout light and vertical grip, using its models) are no longer attachments here. Any still
## on a gun in a save go back to their owner's bag as the Reshape Arms item they were bought as.
const OLD_RS_PARTS := {"rs_supp": "gk_supp", "rs_duty": "gk_duty", "rs_scout": "gk_scout", "rs_vfg": "gk_vfg"}


## Every half second: (host) returns those old parts; and this mod's parts left on a Reshape Arms
## gun (fitted by 0.19-0.22) go back to the bag.
func _tick_reshape_parts(delta: float) -> void:
	_rs_check_t -= delta
	if _rs_check_t > 0.0:
		return
	_rs_check_t = 0.5
	if _is_host():
		_return_old_rs_parts()
	_tag_gun_hints()
	if _rs.gm(get_tree()) == null:
		return
	var me := _local_player()
	var gun := _drawn_gun(me)
	if gun == null or not _rs.is_gun(get_tree(), gun.id):
		return
	var ours := fitted_on(me, gun.id)
	var builtin: Dictionary = base_row(gun.id)
	var now := Time.get_ticks_msec()
	for slot: Variant in ours:
		if String(ours[slot]) == "" or builtin.has(slot) or OLD_RS_PARTS.has(String(ours[slot])):
			continue
		var key := "%s|%s" % [gun.id, slot]
		if now - int(_rs_asked.get(key, -10000)) < 3000:
			continue
		_rs_asked[key] = now
		request_fit(gun.id, String(slot), "")


func _return_old_rs_parts() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"player"):
		if not is_instance_valid(node):
			continue
		var account: String = _account_of(node)
		var mine: Dictionary = _guns.get(account, {})
		for gun: Variant in mine.keys():
			var was: Dictionary = mine[gun]
			var row: Dictionary = was.duplicate()
			var back: Array[String] = []
			for slot: Variant in was.keys():
				var att := String(was[slot])
				if not OLD_RS_PARTS.has(att):
					continue
				row.erase(slot)
				var item_id := StringName(String(OLD_RS_PARTS[att]))
				var it := ItemDB.get_item(item_id)
				if it != null:
					WorldRuntime.give_or_drop(node, item_id, 1)
					back.append(it.display_name)
			if row.size() != was.size():
				_store_row(account, String(gun), row)
				_log("%s: Reshape Arms part(s) taken off the %s and given back: %s" % [account, gun, ", ".join(back)])
				if node == _local_player() and not back.is_empty():
					UIManager.toast("%s back in your bag: Reshape Arms parts go on its own guns now." % ", ".join(back),
						UIManager.ToastKind.INFO, 3.0)


## Attachments of this kind in the player's bag (paid for).
func owned_count(player: Node, att: String) -> int:
	var inv: Variant = player.get(&"inventory") if player != null else null
	if inv == null or not ATTACHMENTS.has(att):
		return 0
	return int(inv.call(&"paid_count", item_id_of(att)))


func is_unlocked(att: String) -> bool:
	var it: Variant = _items.get(att)
	if it == null:
		return false
	var heists := get_node_or_null(^"/root/Heists")
	if heists == null or not heists.has_method(&"hood_mod_unlocks"):
		return true                     # no UPGRADES add-on: nothing is locked
	return not bool(heists.call(&"item_locked", item_id_of(att)))


## The attachment's icon (for the gunsmith screen).
## v0.37.0: an item's real picture: the game's own icon for it; if it has none, one drawn from the item's own model.
var _drawn_icons := {}                  # item id -> texture (null while it is being drawn)


func real_icon(id: StringName) -> Texture2D:
	var it := ItemDB.get_item(id)
	if it == null:
		return null
	if it.icon != null:
		return it.icon
	if not _drawn_icons.has(id):
		_drawn_icons[id] = null
		_draw_icon_of(it)
	return _drawn_icons[id]


func _draw_icon_of(it: ItemData) -> void:
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	var vis: Node3D = null
	for scene: Variant in [it.world_scene, it.hand_scene]:
		if vis == null and scene is PackedScene:
			vis = (scene as PackedScene).instantiate() as Node3D
	if vis == null:
		vis = Placeholder.visual_for(it)
	if vis == null:
		return
	var box := AABB()
	var have := false
	for mi: MeshInstance3D in vis.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var xf := Transform3D.IDENTITY
		var at: Node = mi
		while at != vis and at != null:
			if at is Node3D:
				xf = (at as Node3D).transform * xf
			at = at.get_parent()
		var b := xf * mi.mesh.get_aabb()
		box = box.merge(b) if have else b
		have = true
	if not have:
		vis.free()
		return
	vis.process_mode = Node.PROCESS_MODE_DISABLED
	vis.transform = Transform3D(Basis.IDENTITY, -box.get_center())
	var pivot := Node3D.new()
	pivot.rotation_degrees = Vector3(18.0, -28.0 + (90.0 if box.size.z > box.size.x * 1.3 else 0.0), 0.0)
	pivot.add_child(vis)
	var wide := box.size.length() * 0.92
	var tex := await _shoot(pivot, wide, wide)
	if tex != null:
		_drawn_icons[it.id] = _icon_styled(tex)


func icon_of(att: String) -> Texture2D:
	var it := _items.get(att) as ItemData
	return it.icon if it != null else null


## For the gunsmith screen: fits the attachments on a gun model it shows (a copy of the held gun).
func fit_preview(node: Node3D, gun: StringName, row: Dictionary) -> void:
	var item := ItemDB.get_item(gun)
	if node == null or item == null or not item.is_gun():
		return
	_apply(node, false, gun, item, row)
	if extras != null and node.position.y < 100.0:       # (not the copy the gunsmith tries parts on, out of sight)
		extras.dress_preview(node, item)
	_tint_laser(node, laser_color_of(_local_player(), gun))


# ---- STATS (called by combat_ext.gd) ---------------------------------------------------------

## The gun item with this player's attachment stats, or the item itself if nothing changes.
func shot_item(player: Node, item: ItemData) -> ItemData:
	if item == null:
		return item
	var st := _stats_for(player, item.id)
	# spread from the hip or aiming (lasers): the player's aim as their machine last said
	var aimed := bool(_live_of(player).get("aim", false))
	# v0.18: spread built up by the last shots, moving and crouching (not on guns another mod handles)
	var heat := 0.0
	var stance := 1.0
	if item.is_gun() and not reshape_handles(player, item):
		heat = _recoil.spread_add(player, item, _profile_of(item.id), st, aimed)
		stance = Recoil.spread_mult(player)
	if st.is_empty() and heat == 0.0 and stance == 1.0:
		return item
	if st.is_empty():
		st = combine({}, item.id)
	var sp := float(st.spread) * float(st.aim_spread if aimed else st.hip_spread) * stance
	var add := (0.0 if aimed else maxf(0.0, float(st.get("hip_spread_deg", 0.0)))) + heat * stance   # v0.17: DKS-501, LMG
	var mult := float(st.damage) != 1.0 or float(st.range) != 1.0 or sp != 1.0 or add > 0.0
	if not mult:
		return item
	var key := "%d|%.4f|%.4f|%.4f|%.2f" % [item.get_instance_id(), float(st.damage), float(st.range), sp, add]
	var hit: Variant = _shot_cache.get(key)
	if hit is ItemData:
		return hit
	var copy := item.duplicate() as ItemData
	copy.damage = item.damage * float(st.damage)
	copy.attack_range = item.attack_range * float(st.range)
	var spread := item.spread_degrees * sp
	if item.pellet_count <= 1 and item.spread_degrees > SPREAD_FLOOR and spread < SPREAD_FLOOR:
		spread = SPREAD_FLOOR
	spread += add
	copy.spread_degrees = spread
	if _shot_cache.size() > 64:
		_shot_cache.clear()
	_shot_cache[key] = copy
	return copy


## v0.21 (jo): how much of a shot's spread is kept (combat_ext.gd _round_velocities scales the rounds'
## directions round the shot's axis, after every other rule, Reshape Arms' guns included): every gun but
## shotguns GUN_SPREAD_MULT, and aimed in with an optic (fitted, Reshape's, or the gun's own sight)
## OPTIC_ADS_SPREAD more.
func spread_scale(player: Node, item: ItemData) -> float:
	if item == null or not item.is_gun() or item.pellet_count > 1:
		return 1.0
	if is_inside_tree() and _rs.is_gun(get_tree(), item.id):
		return 1.0                      # v0.23 (jo): Reshape Arms' guns keep their own spread
	var k := GUN_SPREAD_MULT
	var live := _live_of(player)
	if bool(live.get("aim", false)) and bool(live.get("optic", false)):
		k *= OPTIC_ADS_SPREAD
	return k


## v0.21: the local player's gun has an optic on it: one of ours, or
## the gun's own sight ("own_optic": the AR-15's EOTech, the DKS-501's scope).
func has_optic_local(player: Node, gun: StringName) -> bool:
	if gun == &"":
		return false
	if bool(_profile_of(gun).get("own_optic", false)):
		return true
	var row := menu_fitted(player, gun)
	var att := String(row.get("optic", ""))
	return att != "" and not att.ends_with(":none")


## v0.21 (jo): aimed in, the local player's shots leave the barrel they see (combat_ext.gd _muzzle_point):
## the tip of a fitted muzzle device, else the first-person gun's muzzle point or marker, kept close under
## the line of sight (a first-person model is drawn near the camera, so a far-off point is pulled in).
## Vector3.INF when not aimed in or not the local player: the game's own point then.
func ads_muzzle(player: Node, forward: Vector3) -> Vector3:
	if player == null or player != _local_player():
		return Vector3.INF
	var hand: Variant = player.get(&"hand")
	if not is_instance_valid(hand) or not bool((hand as Object).get(&"_aiming")) \
			or float((hand as Object).get(&"_aim_t")) < 0.5:
		return Vector3.INF
	var cam := player.get(&"camera") as Camera3D
	var gun := _drawn_gun(player)
	if cam == null or not cam.is_inside_tree() or gun == null or forward.length_squared() < 0.0001:
		return Vector3.INF
	if _rs.is_gun(get_tree(), gun.id):
		return Vector3.INF              # v0.23 (jo): Reshape Arms' guns: the game's (and Reshape's) own point
	var eye := cam.global_position
	var fwd := forward.normalized()
	var p := _fp_muzzle_point(player, gun.id)
	if not p.is_finite():
		return eye + fwd * ADS_MUZZLE_AHEAD - cam.global_basis.y * ADS_MUZZLE_DROP
	var rel := p - eye
	var along := clampf(rel.dot(fwd), 0.15, 1.2)
	var off := rel - fwd * rel.dot(fwd)
	if off.length() > ADS_MUZZLE_MAX_OFF:
		off = off.normalized() * ADS_MUZZLE_MAX_OFF
	return eye + fwd * along + off


# The muzzle of the local player's first-person view of this gun, in the world, or INF.
func _fp_muzzle_point(player: Node, gun: StringName) -> Vector3:
	for view: Variant in _fp_views.get(player.get_instance_id(), []):
		if not is_instance_valid(view) or not (view is Node3D) or not (view as Node3D).is_visible_in_tree():
			continue
		if not (view as Object).has_method(&"_weapon_id") or StringName((view as Object).call(&"_weapon_id")) != gun:
			continue
		var tip := (view as Node).find_child("GAMuzzle", true, false)
		if tip != null:
			var t := tip.get_node_or_null(^"Tip") as Node3D
			if t != null and t.is_inside_tree():
				return t.global_position
		var mount := _mount(view as Node3D, true, _profile_of(gun))
		if not mount.is_empty() and (mount.parent as Node3D).is_inside_tree():
			return (mount.parent as Node3D).global_transform * (mount.origin as Vector3)
	return Vector3.INF


## v0.18: the local player fired a shot (combat_ext.gd): the aim climbs (guns/recoil.gd).
func recoil_shot(player: Node) -> void:
	var gun := _drawn_gun(player)
	if gun == null or player != _local_player() or reshape_handles(player, gun):
		return
	_recoil.on_shot(gun, _profile_of(gun.id), _stats_for(player, gun.id))


## v0.18: true when another mod gives this gun its own recoil and spread: Reshape Arms' guns (its
## handling.gd handles(item)). Read through the player's Combat node, which Reshape Arms owns then.
func reshape_handles(player: Node, item: ItemData) -> bool:
	if player == null or item == null or not ("combat" in player):
		return false
	var combat: Variant = player.get(&"combat")
	if not (combat is Object) or not is_instance_valid(combat) or not ("mags" in (combat as Object)):
		return false
	var mags: Variant = (combat as Object).get(&"mags")
	if not (mags is Object) or not is_instance_valid(mags) or not ("gm" in (mags as Object)):
		return false
	var gm: Variant = (mags as Object).get(&"gm")
	if not (gm is Object) or not is_instance_valid(gm) or not ("handling" in (gm as Object)):
		return false
	var handling: Variant = (gm as Object).get(&"handling")
	if not (handling is Object) or not is_instance_valid(handling) or not (handling as Object).has_method(&"handles"):
		return false
	return bool((handling as Object).call(&"handles", item))


func recoil_mult(player: Node) -> float:
	var gun := _drawn_gun(player)
	if gun == null:
		return 1.0
	return float(_stats_for(player, gun.id).get("recoil", 1.0))


func fire_delay_add(player: Node) -> float:
	var gun := _drawn_gun(player)
	if gun == null:
		return 0.0
	return maxf(0.0, float(_stats_for(player, gun.id).get("fire_delay", 0.0)))


## x the shots per second.
func fire_rate_mult(player: Node) -> float:
	var gun := _drawn_gun(player)
	if gun == null:
		return 1.0
	return clampf(float(_stats_for(player, gun.id).get("fire_rate", 1.0)), 0.25, 4.0)


## x the reload time.
func reload_mult(player: Node) -> float:
	var gun := _drawn_gun(player)
	if gun == null:
		return 1.0
	return clampf(float(_stats_for(player, gun.id).get("reload", 1.0)), 0.25, RELOAD_MAX)


## {} = heard as normal. Else {"npc": x, "police": y} range multipliers.
func shot_hearing(player: Node, item: ItemData) -> Dictionary:
	if item == null:
		return {}
	var st := _stats_for(player, item.id)
	if st.is_empty():
		return {}
	var npc := float(st.get("npc_hearing", 1.0))
	var cop := float(st.get("police_hearing", 1.0))
	if is_equal_approx(npc, 1.0) and is_equal_approx(cop, 1.0):
		return {}
	return {"npc": npc, "police": cop}


## {} = the game's own shot. Else {"loudness": x, "flash": y}.
func shot_sound(player: Node, gun: StringName) -> Dictionary:
	var st := _stats_for(player, gun)
	if st.is_empty():
		return {}
	var loud := float(st.get("loudness", 1.0))
	var flash := float(st.get("flash", 1.0))
	if is_equal_approx(loud, 1.0) and is_equal_approx(flash, 1.0):
		return {}
	return {"loudness": loud, "flash": flash}


func _drawn_gun(player: Node) -> ItemData:
	if player == null or not is_instance_valid(player) or not player.has_method(&"drawn_weapon"):
		return null
	var item := player.call(&"drawn_weapon") as ItemData
	return item if item != null and item.is_gun() else null


# Combined stats of what the player has on this gun; {} when nothing is fitted.
func _stats_for(player: Node, gun: StringName) -> Dictionary:
	if player == null or gun == &"":
		return {}
	var row := _row_for(player, gun)
	if row.has("laser") and not bool(_live_of(player).get("on", true)):
		row.erase("laser")              # a laser that is off (or dropped out) gives nothing
	var traits := traits_of(gun)
	if row.is_empty() and traits.is_empty():
		return {}
	var st := _with_traits(combine(row, gun), traits)
	var braced := _braced_by(row)
	if not braced.is_empty() and "net_state" in player and int(player.get(&"net_state")) == STILL_CROUCH:
		for key: Variant in braced:         # v0.37.0: a bipod, crouched and still
			st[key] = float(st.get(key, 1.0)) * float(braced[key])
	return st


const STILL_CROUCH := 4                 # Player.MoveState.CROUCH (not walking)

# What a bipod adds while it is down: {} without one.
func _braced_by(row: Dictionary) -> Dictionary:
	return (ATTACHMENTS.get(String(row.get("grip", "")), {}) as Dictionary).get("braced", {})


## "The gun itself: ..." for the menu (its traits, which the lines above leave out), or "".
func _traits_line(gun: StringName) -> String:
	var traits := traits_of(gun)
	var bits: Array[String] = []
	if float(traits.get("jam", 0.0)) > 0.0:
		bits.append("jams 1 shot in %d" % roundi(1.0 / float(traits.jam)))
	for pair: Array in [["recoil", "recoil"], ["aim_speed", "aiming-in speed"], ["move_speed", "walking speed"]]:
		if traits.has(pair[0]) and not is_equal_approx(float(traits[pair[0]]), 1.0):
			bits.append("%s %s" % [String(pair[1]), _pct(float(traits[pair[0]]))])
	return "" if bits.is_empty() else "The gun itself: " + ", ".join(bits)


## The gun's own handling from its profile ("traits"): {} for most guns.
func traits_of(gun: StringName) -> Dictionary:
	var traits: Variant = _profile_of(gun).get("traits", {})
	return traits if traits is Dictionary else {}


# Combined stats with the gun's own traits on top (x for STAT_MULT keys, + for STAT_ADD keys).
func _with_traits(st: Dictionary, traits: Dictionary) -> Dictionary:
	for key: Variant in traits:
		var k := String(key)
		if STAT_ADD.has(k):
			st[k] = float(st.get(k, 0.0)) + float(traits[key])
		elif STAT_MULT.has(k):
			st[k] = float(st.get(k, 1.0)) * float(traits[key])
	return st


## Combined stats of slot -> attachment, on this gun (some attachments differ per kind of gun).
func combine(row: Dictionary, gun: StringName = &"") -> Dictionary:
	var st := {}
	for key: String in STAT_MULT:
		st[key] = 1.0
	for key: String in STAT_ADD:
		st[key] = 0.0
	var kind := ""
	var automatic := false
	if gun != &"":
		var item := ItemDB.get_item(gun)
		kind = _kind_of(item, _profile_of(gun))
		automatic = item != null and item.automatic
	# a grip goes on over grip tape: then the grip's stats count, not the tape's
	var taped := String(row.get("grip", "")) != "" and String(row.get("tape", "")) != ""
	var own: Dictionary = _profile_of(gun).get("att_stats", {}) if gun != &"" else {}
	for slot: Variant in row:
		if taped and String(slot) == "tape":
			continue
		var stats: Dictionary = own[String(row[slot])] if own.has(String(row[slot])) else att_stats(String(row[slot]), kind, automatic)
		for key: Variant in stats:
			var k := String(key)
			if STAT_ADD.has(k):
				st[k] = float(st.get(k, 0.0)) + float(stats[key])
			else:
				st[k] = float(st.get(k, 1.0)) * float(stats[key])
	return st


## Lines for the menu: the gun's numbers now (with what is chosen) against without attachments.
func describe(gun: StringName, row: Dictionary) -> String:
	var item := ItemDB.get_item(gun)
	if item == null:
		return ""
	var st := combine(row, gun)
	var lines: Array[String] = []
	var pellets := " x%d" % item.pellet_count if item.pellet_count > 1 else ""
	lines.append(_line("Damage", "%s%s" % [_num(item.damage), pellets], "%s%s" % [_num(item.damage * float(st.damage)), pellets], float(st.damage)))
	lines.append(_line("Range", _num(item.attack_range), _num(item.attack_range * float(st.range)), float(st.range)))
	var hip := _floored(item, item.spread_degrees * float(st.spread) * float(st.hip_spread))
	var aimed := _floored(item, item.spread_degrees * float(st.spread) * float(st.aim_spread))
	if is_equal_approx(float(st.hip_spread), float(st.aim_spread)):
		lines.append(_line("Spread", "%s deg" % _num(item.spread_degrees), "%s deg" % _num(hip), float(st.spread) * float(st.hip_spread)))
	else:
		lines.append(_line("Spread from the hip", "%s deg" % _num(item.spread_degrees), "%s deg" % _num(hip), float(st.spread) * float(st.hip_spread)))
		lines.append(_line("Spread aiming", "%s deg" % _num(item.spread_degrees), "%s deg" % _num(aimed), float(st.spread) * float(st.aim_spread)))
	var gap := maxf(0.05, item.attack_cooldown)
	var gap2 := maxf(0.05, item.attack_cooldown / maxf(float(st.fire_rate), 0.25) + float(st.fire_delay))
	lines.append(_line("Fire delay", "%.3f s" % gap, "%.3f s" % gap2, gap2 / gap))
	lines.append(_line("Reload time", "100%", _pct(float(st.reload)), float(st.reload)))
	if item.uses_magazine():
		var base := _base_size(item)
		var rounds := capacity_for(gun, row)
		lines.append(_line("Rounds", str(base), str(rounds), float(rounds) / maxf(1.0, float(base))))
	var flip := _flip_of(String(row.get("magazine", "")))
	if flip > 0.0:
		lines.append("Every 2nd reload: %s of the time" % _pct(flip))
	if float(st.get("jam", 0.0)) > 0.0:
		lines.append("Jams: 1 shot in %d" % roundi(1.0 / float(st.jam)))
	lines.append(_line("Recoil", "100%", _pct(float(st.recoil)), float(st.recoil)))
	lines.append(_line("Sound", "100%", _pct(float(st.loudness)), float(st.loudness)))
	var npc := float(st.npc_hearing)
	lines.append(_line("People hear it", "100%", "never" if npc <= 0.001 else _pct(npc), npc))
	lines.append(_line("Police hear it", "100%", "never" if float(st.police_hearing) <= 0.001 else _pct(float(st.police_hearing)), float(st.police_hearing)))
	lines.append(_line("Muzzle flash", "100%", "none" if float(st.flash) <= 0.01 else _pct(float(st.flash)), float(st.flash)))
	if not is_equal_approx(float(st.aim_speed), 1.0):
		lines.append(_line("Aiming in", "100%", _pct(float(st.aim_speed)) + " speed", float(st.aim_speed)))
	if not is_equal_approx(float(st.move_speed), 1.0):
		lines.append(_line("Walking with it out", "100%", _pct(float(st.move_speed)) + " speed", float(st.move_speed)))
	var braced := _braced_by(row)
	if not braced.is_empty():
		lines.append("Crouched and still: recoil %s, spread %s" % [_pct(float(st.recoil) * float(braced.recoil)), _pct(float(st.spread) * float(braced.spread))])
	var own := _traits_line(gun)
	if own != "":
		lines.append(own)
	var optic: Dictionary = ATTACHMENTS.get(String(row.get("optic", "")), {})
	if not optic.is_empty():
		var zoom := float(optic.get("zoom", 0.0))
		var zooms: Array = optic.get("zooms", [])
		if zooms.size() > 1:
			var picks: PackedStringArray = []
			for z: Variant in zooms:
				picks.append("%sx" % _num(float(z)))
			lines.append("Zoom when aiming: %s (%s switches)" % [" / ".join(picks), OS.get_keycode_string(ZOOM_KEY)])
		else:
			lines.append("Zoom when aiming: %s" % ("the game's" if zoom <= 0.0 else ("%sx" % _num(zoom))))
		if float(st.aim_noticed) > 1.0:
			lines.append("Police and gangs notice you %d%% sooner while you aim (glint)" % roundi((float(st.aim_noticed) - 1.0) * 100.0))
	var laser: Dictionary = ATTACHMENTS.get(String(row.get("laser", "")), {})
	if not laser.is_empty():
		if float(st.noticed) > 1.0:
			lines.append("Police and gangs notice you %d%% sooner (while it is on)" % roundi((float(st.noticed) - 1.0) * 100.0))
		var seen_as: String = {"self": "Laser: only you see it", "light": "Light: everyone sees it"}.get(String(laser.get("beam", "")), "Laser: everyone sees the beam")
		lines.append("%s (%s = on / off)" % [seen_as,
			OS.get_keycode_string(LASER_KEY)])
		if bool(laser.get("readout", false)):
			lines.append("Shows the distance to the dot")
	return "\n".join(lines)


func _floored(item: ItemData, spread: float) -> float:
	if item.pellet_count <= 1 and item.spread_degrees > SPREAD_FLOOR and spread < SPREAD_FLOOR:
		return SPREAD_FLOOR
	return spread


## An attachment's stats on a kind of gun ("pistol", "shotgun", "rifle"; "" = its usual ones), with
## its "stats_auto" on top (multiplied, or added for STAT_ADD) when the gun is automatic.
func att_stats(att: String, kind: String = "", automatic: bool = false) -> Dictionary:
	var def: Dictionary = ATTACHMENTS.get(att, {})
	var by_kind: Dictionary = def.get("stats_by_kind", {})
	var stats: Dictionary = by_kind[kind] if kind != "" and by_kind.has(kind) else def.get("stats", {})
	var extra: Dictionary = def.get("stats_auto", {})
	if not automatic or extra.is_empty():
		return stats
	var out := stats.duplicate()
	for key: Variant in extra:
		var k := String(key)
		if STAT_ADD.has(k):
			out[k] = float(out.get(k, 0.0)) + float(extra[key])
		else:
			out[k] = float(out.get(k, 1.0)) * float(extra[key])
	return out


func _line(label: String, base: String, now: String, factor: float) -> String:
	if is_equal_approx(factor, 1.0):
		return "%s: %s" % [label, base]
	return "%s: %s -> %s" % [label, base, now]


func _num(v: float) -> String:
	return str(snappedf(v, 0.01))


func _pct(f: float) -> String:
	return "%d%%" % roundi(f * 100.0)


## What the gun has with nothing fitted (its built-in parts).
func base_row(gun: StringName) -> Dictionary:
	var row := {}
	var builtin: Dictionary = _profile_of(gun).get("builtin", {})
	for slot: Variant in builtin:
		row[String(slot)] = String(builtin[slot])
	return row


## The gunsmith screen's bars, 0..1 (longer is better), for the gun with these attachments.
## v0.19.1: [param extra] multiplies stats on top (Reshape Arms' parts on its guns, menu_bars).
func stat_bars(gun: StringName, row: Dictionary, extra: Dictionary = {}) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var item := ItemDB.get_item(gun)
	if item == null:
		return out
	var st := _with_traits(combine(row, gun), traits_of(gun))   # the gun's own handling counts in the bars
	if not extra.is_empty():
		st = st.duplicate()
		for key: Variant in extra:
			st[key] = float(st.get(key, 1.0)) * float(extra[key])
	var spread := _floored(item, item.spread_degrees * float(st.spread) * float(st.hip_spread))
	var aimed := _floored(item, item.spread_degrees * float(st.spread) * float(st.aim_spread))
	var hit := item.damage * float(st.damage) * maxi(1, item.pellet_count)
	var gap := maxf(0.05, item.attack_cooldown / maxf(float(st.fire_rate), 0.25) + float(st.fire_delay))
	var kick := (4.6 if item.pellet_count > 1 else 2.2) * float(st.recoil)   # the game's camera kick, degrees
	out.append({"name": "Accuracy", "value": clampf(1.0 - spread / 4.0, 0.0, 1.0)})            # from the hip
	out.append({"name": "Aimed", "value": clampf(1.0 - aimed / 4.0, 0.0, 1.0)})
	out.append({"name": "Damage", "value": clampf(hit / 180.0, 0.0, 1.0)})
	out.append({"name": "Range", "value": clampf(item.attack_range * float(st.range) / 80.0, 0.0, 1.0)})
	out.append({"name": "Fire rate", "value": clampf(1.0 / gap / 14.0, 0.0, 1.0)})
	out.append({"name": "Control", "value": clampf(1.0 - kick / 6.0, 0.0, 1.0)})
	out.append({"name": "Reload", "value": clampf(0.5 / maxf(float(st.reload), 0.25), 0.0, 1.0)})
	if item.uses_magazine():
		out.append({"name": "Rounds", "value": clampf(float(capacity_for(gun, row)) / 100.0, 0.0, 1.0)})
	out.append({"name": "Stealth", "value": clampf(1.0 - float(st.loudness) * 0.8, 0.0, 1.0)})
	return out


# ---- NPC AND POLICE HEARING (host, called by combat_ext.gd around the game's shot) -----------
# The game tells every NPC about a shot (WorldRuntime.report_combat). Each NPC checks its own
# hearing range (26 m for guns, 34 m for shotguns) and the police chase notes gunfire during a job.
# Quieter: NPCs further than their range x the multiplier are left out of the "npc" group for the
# moment of the shot, so they never hear it. If no officer could hear a quieter shot, the chase
# doesn't note it either (a silenced job can stay quiet). Louder: after the shot, NPCs between their
# range and range x the multiplier hear it too.

func mute_begin(origin: Vector3, kind: StringName, hearing: Dictionary) -> Array:
	var muted: Array = []
	var npc_f := float(hearing.get("npc", 1.0))
	var cop_f := float(hearing.get("police", 1.0))
	if npc_f >= 1.0 and cop_f >= 1.0:
		return muted
	var radius := Npc.hear_radius(kind)
	var cop_hears := false
	for node: Node in get_tree().get_nodes_in_group(Npc.GROUP):
		var npc := node as Npc
		if npc == null:
			continue
		var cop := npc is PoliceNpc
		var f := cop_f if cop else npc_f
		var near := f > 0.0 and _hear_distance(npc, origin) <= radius * minf(f, 1.0)
		if cop and near:
			cop_hears = true
		if f < 1.0 and not near:
			npc.remove_from_group(Npc.GROUP)
			muted.append([npc, Npc.GROUP])
	if cop_f < 1.0 and not cop_hears:
		for node: Node in get_tree().get_nodes_in_group(PoliceChaseDirector.GROUP):
			node.remove_from_group(PoliceChaseDirector.GROUP)
			muted.append([node, PoliceChaseDirector.GROUP])
	return muted


func mute_end(muted: Array, origin: Vector3, kind: StringName, hearing: Dictionary, fired: bool) -> void:
	for pair: Variant in muted:
		var node: Variant = (pair as Array)[0]
		var group := StringName((pair as Array)[1])
		if is_instance_valid(node) and not (node as Node).is_in_group(group):
			(node as Node).add_to_group(group)
	if not fired:
		return
	var npc_f := float(hearing.get("npc", 1.0))
	var cop_f := float(hearing.get("police", 1.0))
	if npc_f <= 1.0 and cop_f <= 1.0:
		return
	var radius := Npc.hear_radius(kind)
	for node: Node in get_tree().get_nodes_in_group(Npc.GROUP):
		var npc := node as Npc
		if npc == null:
			continue
		var f := cop_f if npc is PoliceNpc else npc_f
		if f <= 1.0:
			continue
		var d := _hear_distance(npc, origin)
		if d <= radius or d > radius * f:
			continue                    # heard it already, or too far even now
		if kind == &"gun" and d <= Npc.SHOTGUN_HEAR_RANGE:
			npc.hear_combat(origin, &"shotgun")     # a gunshot, heard as far as a shotgun's
		elif npc.get_script() == _npc_base:
			# plain people only use the spot to measure and to run from: bring it into their range
			var at := npc.global_position
			var flat := Vector3(origin.x - at.x, 0.0, origin.z - at.z)
			var spot := at + flat.normalized() * (radius * 0.98)
			npc.hear_combat(Vector3(spot.x, origin.y, spot.z), kind)


func _hear_distance(npc: Npc, origin: Vector3) -> float:
	var from := npc.global_position
	if npc is PoliceNpc and bool(npc.get(&"_seated")):
		var car: Variant = npc.get(&"chase_car")
		if is_instance_valid(car) and car is Node3D:
			from = (car as Node3D).global_position
	return Vector2(from.x - origin.x, from.z - origin.z).length()


# ---- WHO HAS WHAT ----------------------------------------------------------------------------
# The host keeps what is on everyone's guns (_guns, by account) and sends each player the table of
# everyone's (by peer). Single player is the host.

# gun -> {slot: att} fitted on this player's guns.
func _effective_for(player: Node) -> Dictionary:
	if player == null or not is_instance_valid(player):
		return {}
	if _is_host():
		return _guns.get(_account_of(player), {})
	return _effective.get(int(player.get(&"peer_id")), {})


# What is on this gun for this player, built-in attachments included.
func _row_for(player: Node, gun: StringName) -> Dictionary:
	if player != null and is_instance_valid(player) and player.has_meta(RangeHands.ROW_META):
		return (player.get_meta(RangeHands.ROW_META) as Dictionary).duplicate()      # v0.37.0: the stand-in on the gun range
	var row: Dictionary = (_effective_for(player).get(String(gun), {}) as Dictionary).duplicate()
	var builtin: Dictionary = _profile_of(gun).get("builtin", {})
	for slot: Variant in builtin:
		row[String(slot)] = String(builtin[slot])
	return row


func _account_of(player: Node) -> String:
	var peer := int(player.get(&"peer_id"))
	var account := SaveGame.account_id_for(peer)
	return account if account != "" else "peer:%d" % peer


func _player_of_peer(peer: int) -> Node:
	if not is_inside_tree():
		return null
	for node: Node in get_tree().get_nodes_in_group(&"player"):
		if is_instance_valid(node) and int(node.get(&"peer_id")) == peer:
			return node
	return null


# gun -> laser colour name, only known colours.
func _clean_colors(data: Variant) -> Dictionary:
	var out := {}
	if not (data is Dictionary):
		return out
	for gun: Variant in data:
		var c := str((data as Dictionary)[gun])
		if LASER_COLORS.has(c) and ItemDB.get_item(StringName(str(gun))) != null:
			out[str(gun)] = c
		if out.size() >= 64:
			break
	return out


func row_has_laser(guns: Dictionary) -> bool:
	for gun: Variant in guns:
		if guns[gun] is Dictionary and String((guns[gun] as Dictionary).get("laser", "")) != "":
			return true
	return false


# gun -> {slot: att}, only real guns and attachments that fit them.
func _clean(data: Variant) -> Dictionary:
	var out := {}
	if not (data is Dictionary):
		return out
	for gun: Variant in data:
		var row: Variant = (data as Dictionary)[gun]
		if not (row is Dictionary):
			continue
		var keep := {}
		for slot: Variant in row:
			var att := str((row as Dictionary)[slot])
			var where := str(slot)
			if ATTACHMENTS.has(att) and String(ATTACHMENTS[att].get("slot", "")) != where \
					and not (row as Dictionary).has(String(ATTACHMENTS[att].slot)):
				where = String(ATTACHMENTS[att].slot)   # saved before it moved slot (grip tape, v0.7)
			if can_fit(StringName(str(gun)), where, att):
				keep[where] = att
		if not keep.is_empty():
			out[str(gun)] = keep
		if out.size() >= 64:
			break
	return out


# gun -> {slot: shots left}, only for what is fitted (guns: gun -> {slot: att}) and wears out.
func _clean_wear(data: Variant, guns: Dictionary) -> Dictionary:
	var out := {}
	if not (data is Dictionary):
		return out
	for gun: Variant in data:
		var row: Variant = (data as Dictionary)[gun]
		var fitted: Dictionary = guns.get(str(gun), {})
		if not (row is Dictionary) or fitted.is_empty():
			continue
		var keep := {}
		for slot: Variant in row:
			var att := String(fitted.get(str(slot), ""))
			var full := int((ATTACHMENTS.get(att, {}) as Dictionary).get("wear_shots", 0))
			var left := int((row as Dictionary)[slot]) if (row as Dictionary)[slot] is float or (row as Dictionary)[slot] is int else full
			if full > 0:
				keep[str(slot)] = clampi(left, 1, full)
		if not keep.is_empty():
			out[str(gun)] = keep
	return out


# ---- FITTING ON THE HOST ---------------------------------------------------------------------------

# Fits (att != "") or takes off (att == "") an attachment on one of the player's guns. Returns what
# to tell the player: "" when nothing happened, "+text" when it worked, "-text" when it didn't.
func _server_fit(player: Node, gun: StringName, slot: String, att: String) -> String:
	if player == null or not is_instance_valid(player):
		return ""
	var inv: Variant = player.get(&"inventory")
	var item := ItemDB.get_item(gun)
	if inv == null or item == null or not item.is_gun() or not SLOTS.has(slot):
		return "-That can't be changed."
	if slot_state(gun, slot) == "builtin":
		return "-The %s has that built in." % item.display_name
	if int(inv.call(&"count_of", gun)) <= 0:
		return "-You don't have a %s." % item.display_name
	if att != "" and not can_fit(gun, slot, att):
		return "-That doesn't fit the %s." % item.display_name
	var account := _account_of(player)
	var mine: Dictionary = _guns.get(account, {})
	var row: Dictionary = (mine.get(String(gun), {}) as Dictionary).duplicate()
	var old := String(row.get(slot, ""))
	if old == att:
		return ""
	if slot == "grip" and att != "" and needs_tape(gun) and String(row.get("tape", "")) == "":
		return "-Put grip tape on the %s first: grips go on over it." % item.display_name
	var also := ""
	if slot == "tape" and att == "" and String(row.get("grip", "")) != "":
		var grip := String(row.grip)       # the grip sits on the tape: it comes off too
		row.erase("grip")
		if ATTACHMENTS.has(grip):
			WorldRuntime.give_or_drop(player, item_id_of(grip), 1)
			also = " The %s came off with it." % String(ATTACHMENTS[grip].name)
	if att != "":
		if not bool(inv.call(&"remove_paid", item_id_of(att), 1)):
			return "-No %s in your bag." % String(ATTACHMENTS[att].name)
		row[slot] = att
	else:
		row.erase(slot)
	var note := ""
	if old != "" and ATTACHMENTS.has(old):
		if _is_used(account, String(gun), slot, old):
			note = " It was used, so it went in the bin."    # worn attachments don't go back as new
		else:
			WorldRuntime.give_or_drop(player, item_id_of(old), 1)
	_set_wear(account, String(gun), slot, int((ATTACHMENTS.get(att, {}) as Dictionary).get("wear_shots", 0)))
	_store_row(account, String(gun), row)
	if slot == "magazine":
		note += _unload_extra(player, item)
	if att == "":
		return "+%s taken off the %s.%s%s" % [String(ATTACHMENTS[old].name) if ATTACHMENTS.has(old) else "Attachment", item.display_name, note, also]
	if old != "" and ATTACHMENTS.has(old) and note != "":
		note = " The %s was used, so it went in the bin." % String(ATTACHMENTS[old].name)
	return "+%s fitted to the %s.%s" % [String(ATTACHMENTS[att].name), item.display_name, note]


# ---- DEATH (host, v0.17 jo): a gun lost when its owner dies takes its attachments with it ----------
# The game strips the bag on death (MEDIUM: contraband and cash; HARD: everything; EASY: nothing). The
# attachments fitted to a gun are kept per account and gun type, so without this they would come back
# on the next gun of that type. Every DEATH_POLL seconds the host notes which of each player's guns
# with attachments are in their bag; when the player's death time changes, a gun noted that is no
# longer in the bag has its row cleared (not refunded). Never on EASY, and never when the game kept
# the player's gear (heists that keep items: the guns are still in the bag).
const DEATH_POLL := 0.25
var _death_t := 0.0
var _death_seen := {}                   # player instance id -> {"died": int, "guns": [gun id, ...]}


func _tick_death_loss(delta: float) -> void:
	_death_t -= delta
	if _death_t > 0.0 or not _is_host() or not is_inside_tree():
		return
	_death_t = DEATH_POLL
	var alive := {}
	for node: Node in get_tree().get_nodes_in_group(&"player"):
		if not is_instance_valid(node) or not ("_died_msec" in node):
			continue
		var key := node.get_instance_id()
		alive[key] = true
		var inv: Variant = node.get(&"inventory")
		if inv == null or not (inv is Object) or not (inv as Object).has_method(&"count_of"):
			continue
		var died := int(node.get(&"_died_msec"))
		var seen: Dictionary = _death_seen.get(key, {})
		var account := _account_of(node)
		var mine: Dictionary = _guns.get(account, {})
		if not seen.is_empty() and died != int(seen.died) and died > 0 \
				and int(GameState.difficulty) != Difficulty.Level.EASY:
			var gone: Array[String] = []
			for gun: Variant in seen.guns:
				var id := String(gun)
				if not mine.has(id) or int((inv as Object).call(&"count_of", StringName(id))) > 0:
					continue
				for slot: Variant in (mine[id] as Dictionary):
					_set_wear(account, id, String(slot), 0)
				_store_row(account, id, {})
				var it := ItemDB.get_item(StringName(id))
				gone.append(it.display_name if it != null else id)
			if not gone.is_empty():
				_log("death: %s lost %s with its attachments" % [account, ", ".join(gone)])
				_tell(node, "-Your attachments were lost with your %s." % ", ".join(gone))
			mine = _guns.get(account, {})
		var guns: Array[String] = []
		for gun: Variant in mine:
			if int((inv as Object).call(&"count_of", StringName(String(gun)))) > 0:
				guns.append(String(gun))
		_death_seen[key] = {"died": died, "guns": guns}
	for key: Variant in _death_seen.keys():
		if not alive.has(key):
			_death_seen.erase(key)


# ---- CRAFTING TAB (v0.17, jo's approved mockup) -----------------------------------------------
# The inventory gets a third tab tile and page (crafting_tab.gd) next to Pockets and Character. It
# lists the shared "hood_mod_unlocks" list's "crafts" rows (this mod's home-made gear, the Home-made
# Pistol, and any other mod's): {"id", "name", "item", "count", "inputs": {item: n}, "time", "perk",
# "group", "order"}. A row with a "perk" is LOCKED until that is bought in UPGRADES. Crafting is done
# by the host: it checks the unlock and the bag, takes the inputs at once, and after "time" seconds
# puts the item in the bag (or at the player's feet if the bag is full). One craft at a time.

func craft_rows() -> Array:
	var reg := _hmu_reg()
	var out: Array = []
	for r: Variant in reg.get("crafts", []):
		if r is Dictionary and ItemDB.get_item(StringName((r as Dictionary).get("item", &""))) != null:
			out.append(r)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ga := 0 if String(a.get("group", "")) == "Guns" else 1
		var gb := 0 if String(b.get("group", "")) == "Guns" else 1
		if ga != gb:
			return ga < gb
		return int(a.get("order", 100)) < int(b.get("order", 100)))
	return out


func craft_serial() -> int:
	return int(_hmu_reg().get("serial", 0))


func _craft_row(id: String) -> Dictionary:
	for r: Variant in _hmu_reg().get("crafts", []):
		if r is Dictionary and String((r as Dictionary).get("id", "")) == id:
			return r
	return {}


## The unlock a craft row waits for, as {"locked": bool, "price": int}.
func craft_lock(row: Dictionary) -> Dictionary:
	var perk := StringName(row.get("perk", &""))
	if perk == &"":
		return {"locked": false, "price": 0}
	var heists := get_node_or_null(^"/root/Heists")
	if heists == null or not heists.has_method(&"perk_unlocked"):
		return {"locked": false, "price": 0}
	var price := 0
	for p: Variant in _hmu_reg().get("perks", []):
		if p is Dictionary and StringName((p as Dictionary).get("id", &"")) == perk:
			price = int((p as Dictionary).get("price", 0))
	return {"locked": not bool(heists.call(&"perk_unlocked", perk)), "price": price}


## This machine's craft in progress: [id, share done 0..1, seconds left], or [] if none.
func craft_progress() -> Array:
	if _my_craft.is_empty():
		return []
	var now := Time.get_ticks_msec() / 1000.0
	var start := float(_my_craft.start)
	var end := float(_my_craft.end)
	if now >= end + 0.5:
		_my_craft = {}
		return []
	return [String(_my_craft.id), clampf((now - start) / maxf(end - start, 0.01), 0.0, 1.0), maxf(end - now, 0.0)]


func request_craft(id: String) -> void:
	var p := _local_player()
	if p == null or not craft_progress().is_empty():
		return
	if _is_host():
		_server_craft(p, id)
	else:
		_rpc_craft.rpc_id(NetUtil.SERVER_ID, id)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_craft(id: String) -> void:
	if not _is_host():
		return
	var player := _player_of_peer(multiplayer.get_remote_sender_id())
	if player != null:
		_server_craft(player, id)


@rpc("authority", "call_remote", "reliable")
func _rpc_craft_started(id: String, time: float) -> void:
	if NetUtil.from_server(self):
		_craft_started_here(id, time)


func _craft_started_here(id: String, time: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	_my_craft = {"id": id, "start": now, "end": now + time}


func _server_craft(player: Node, id: String) -> void:
	if player == null or not is_instance_valid(player):
		return
	var row := _craft_row(id)
	var inv: Variant = player.get(&"inventory")
	var item := ItemDB.get_item(StringName(row.get("item", &""))) if not row.is_empty() else null
	if item == null or inv == null:
		_tell(player, "-That can't be crafted.")
		return
	if _crafting.has(player.get_instance_id()):
		_tell(player, "-You are already crafting something.")
		return
	if bool(craft_lock(row).locked):
		_tell(player, "-Unlock the %s in UPGRADES first." % String(row.get("name", item.display_name)))
		return
	var inputs := {}
	var short: Array[String] = []
	for k: Variant in (row.get("inputs", {}) as Dictionary):
		var need := int((row.inputs as Dictionary)[k])
		inputs[StringName(String(k))] = need
		var have := int(inv.call(&"count_of", StringName(String(k))))
		if have < need:
			var it := ItemDB.get_item(StringName(String(k)))
			short.append("%d more %s" % [need - have, it.display_name if it != null else String(k)])
	if not short.is_empty():
		_tell(player, "-You need %s." % ", ".join(short))
		return
	if not bool(inv.call(&"consume_all", inputs)):
		_tell(player, "-That can't be crafted right now.")
		return
	var time := clampf(float(row.get("time", 2.0)), 0.2, 60.0)
	_crafting[player.get_instance_id()] = {"row": row, "end": Time.get_ticks_msec() / 1000.0 + time, "player": player}
	if bool(player.get(&"is_local")):
		_craft_started_here(id, time)
	elif _online():
		_rpc_craft_started.rpc_id(int(player.get(&"peer_id")), id, time)


func _tick_crafts(delta: float) -> void:
	if _is_host() and not _crafting.is_empty():
		var now := Time.get_ticks_msec() / 1000.0
		for key: Variant in _crafting.keys():
			var job: Dictionary = _crafting[key]
			if now < float(job.end):
				continue
			_crafting.erase(key)
			var player: Variant = job.get("player")
			if not is_instance_valid(player):
				continue                # left the game: the inputs are gone with them
			var row: Dictionary = job.row
			var item := ItemDB.get_item(StringName(row.get("item", &"")))
			if item == null:
				continue
			WorldRuntime.give_or_drop(player as Node, item.id, maxi(1, int(row.get("count", 1))))
			_tell(player as Node, "+Crafted: %s." % String(row.get("name", item.display_name)))
	_craft_check_t -= delta
	if _craft_check_t <= 0.0:
		_craft_check_t = 0.5
		_install_craft_tab()


# The Crafting page and its tab tile in the inventory window (once per window; nothing of the game's
# window is replaced: a page is added to its SheetTabs and a tile to its TabTiles row).
## v0.23: a new crafting list page (crafting_tab.gd), for another screen to show (Reshape Link puts
## one in Reshape UI's inventory, which has no Crafting tab of its own). Null if it can't be made.
func new_craft_page() -> Control:
	if _craft_tab_script == null:
		return null
	var page := _craft_tab_script.new() as Control
	page.set(&"ga", self)
	return page


func _install_craft_tab() -> void:
	if _craft_tab_script == null or not UIManager.has_method(&"find_window"):
		return
	var win: Variant = UIManager.call(&"find_window", &"inventory")
	if not (win is Node) or not is_instance_valid(win):
		return
	var node := win as Node
	var tabs := node.get(&"sheet_tabs") as TabContainer
	var body := node.get(&"inventory_body") as Control
	if tabs == null or body == null or tabs.get_node_or_null(^"Crafting") != null:
		return
	var tiles_row := body.get_node_or_null(^"TabTiles") as HBoxContainer
	var tiles: Variant = node.get(&"_tab_tiles")
	if tiles_row == null or not (tiles is Array) or (tiles as Array).is_empty():
		return                          # the window hasn't built its tiles yet: next time
	var first := (tiles as Array)[0] as Control
	var tile_script := first.get_script() as Script
	if tile_script == null or not tile_script.can_instantiate():
		return
	var page := _craft_tab_script.new() as Control
	page.name = "Crafting"
	page.set(&"ga", self)
	tabs.add_child(page)
	var index := page.get_index()
	var tile := tile_script.new() as Control     # a TabTile like the game's own two
	tile.custom_minimum_size = first.custom_minimum_size
	tile.size_flags_horizontal = first.size_flags_horizontal
	tile.name = "Tab_Crafting"
	tile.set(&"picture", _craft_glyph)
	tile.tooltip_text = "Crafting"
	tile.connect(&"pressed", func() -> void:
		if tabs.current_tab != index:
			tabs.current_tab = index
			Sfx.play_ui(&"ui_click", -14.0))
	tiles_row.add_child(tile)
	(tiles as Array).append(tile)
	if node.has_method(&"_sync_tab_tiles"):
		node.call(&"_sync_tab_tiles")
	_log("inventory: Crafting tab added (%d recipes)" % craft_rows().size())


func _load_png(file: String) -> Texture2D:
	for dir: String in _mod_dirs():
		var path := dir.path_join(file)
		if not FileAccess.file_exists(path):
			continue
		var img := Image.load_from_file(path)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	_err("%s not found next to main.gd" % file)
	return null


# Puts a gun's row (slot -> att) in _guns and tells everyone.
func _store_row(account: String, gun: String, row: Dictionary) -> void:
	var mine: Dictionary = _guns.get(account, {})
	if row.is_empty():
		mine.erase(gun)
	else:
		mine[gun] = row
	if mine.is_empty():
		_guns.erase(account)
	else:
		_guns[account] = mine
	_shot_cache.clear()
	_table_sent = ""
	_refit_all()
	_write_held(account, gun)


# ---- ATTACHMENTS ON EACH GUN (v0.24, jo) ---------------------------------------------------------
# Each gun item keeps its own attachments in its inventory row, under FIT_KEY: {"f": {slot: att},
# "w": {slot: shots left}}. patches.json adds FIT_KEY to the game's Inventory.INSTANCE_KEYS, so the game
# itself saves it with the gun and carries it when the gun is dropped, stored or handed over: every gun
# and every save keeps its own (0.23 and older kept one set per gun type, in SAVE_FILE).
# The host's _guns / _wear hold, for each account, only the gun in that player's selected hotbar slot:
# loaded from the gun item when the selection (or the item's FIT_KEY) changes, and written back to it
# when a part goes on or comes off (wear: within a second). Without the patch (a game update moved the
# line), everything works as in 0.23.

const FIT_KEY := "ga_fit"
var _legacy := {}                       # host: account -> {gun: {slot: att}} from SAVE_FILE (0.23 and older)
var _legacy_wear := {}                  # host: account -> {gun: {slot: shots left}} from SAVE_FILE
var _held_seen := {}                    # host: account -> {"key": "slot|gun", "fit": FIT_KEY value last read or written}
var _fit_dirty := {}                    # host: account -> gun whose wear changed since it was written
var _items_t := 0.0
var _flush_t := 0.0
var _items_patched := -1


func _items_ok() -> bool:
	if _items_patched < 0:
		_items_patched = 1 if Inventory.INSTANCE_KEYS.has(FIT_KEY) else 0
		_log("attachments kept on %s" % ("each gun (saved with the game)" if _items_patched == 1
			else "each gun type (the game's item patch didn't apply: as in 0.23)"))
	return _items_patched == 1


func _tick_gun_items(delta: float) -> void:
	if not _is_host() or not _items_ok() or not is_inside_tree():
		return
	_flush_t -= delta
	if _flush_t <= 0.0:
		_flush_t = 1.0
		_flush_wear()
	_items_t -= delta
	if _items_t > 0.0:
		return
	_items_t = 0.2
	for node: Node in get_tree().get_nodes_in_group(&"player"):
		if is_instance_valid(node):
			_sync_held(node)


## The inventory slot of the player's selected gun, or -1.
func _held_index(player: Node) -> int:
	var inv := player.get(&"inventory") as Inventory
	if inv == null:
		return -1
	var idx := inv.selected_index
	var item := ItemDB.get_item(inv.slot_id(idx)) if idx >= 0 and idx < inv.slots.size() else null
	return idx if item != null and item.is_gun() else -1


func _sync_held(player: Node) -> void:
	var account := _account_of(player)
	var idx := _held_index(player)
	if idx < 0:
		return                          # no gun selected: the last one's parts stay as they are
	var inv := player.get(&"inventory") as Inventory
	var row := inv.get_slot(idx)
	var gun := String(row.get("id", ""))
	var key := "%d|%s" % [idx, gun]
	var fit: Variant = row.get(FIT_KEY, {})
	var seen: Dictionary = _held_seen.get(account, {})
	if String(seen.get("key", "")) == key and seen.get("fit") == fit:
		return
	if String(seen.get("key", "")) != "" and String(seen.get("key", "")) != key and _fit_dirty.has(account):
		_flush_wear()                   # wear of the gun put away goes onto it first (if still there)
		row = inv.get_slot(idx)
		fit = row.get(FIT_KEY, {})
	var parts := {}
	var worn := {}
	if fit is Dictionary:
		parts = _clean({gun: (fit as Dictionary).get("f", {})}).get(gun, {})
		worn = _clean_wear({gun: (fit as Dictionary).get("w", {})}, {gun: parts}).get(gun, {})
	if parts.is_empty() and (_legacy.get(account, {}) as Dictionary).has(gun):
		# 0.23 and older: this account's parts for this gun type go onto this gun, once
		parts = (_legacy[account] as Dictionary)[gun]
		worn = (_legacy_wear.get(account, {}) as Dictionary).get(gun, {})
		(_legacy[account] as Dictionary).erase(gun)
		(_legacy_wear.get(account, {}) as Dictionary).erase(gun)
		_log("%s: the %s's attachments from before 0.24 are now on the gun itself" % [account, gun])
	_guns.erase(account)
	_wear.erase(account)
	if not parts.is_empty():
		_guns[account] = {gun: parts}
		if not worn.is_empty():
			_wear[account] = {gun: worn}
	_fit_dirty.erase(account)
	_held_seen[account] = {"key": key, "fit": fit}
	_write_held(account, gun)           # (only writes if it differs: a moved legacy row, a cleaned one)
	_shot_cache.clear()
	_table_sent = ""
	_refit_all()


## Puts the account's parts (and wear) for [param gun] on that player's selected gun item.
func _write_held(account: String, gun: String) -> void:
	if not _is_host() or not _items_ok() or not is_inside_tree():
		return
	for node: Node in get_tree().get_nodes_in_group(&"player"):
		if not is_instance_valid(node) or _account_of(node) != account:
			continue
		var idx := _held_index(node)
		var inv := node.get(&"inventory") as Inventory
		if idx < 0 or String(inv.slot_id(idx)) != gun:
			return
		var parts: Dictionary = (_guns.get(account, {}) as Dictionary).get(gun, {})
		var worn: Dictionary = (_wear.get(account, {}) as Dictionary).get(gun, {})
		var fit := {}
		if not parts.is_empty():
			fit = {"f": parts.duplicate(), "w": worn.duplicate()}
		var had: Variant = inv.get_slot(idx).get(FIT_KEY, {})
		if had != fit:
			inv.patch_slot(idx, {FIT_KEY: fit})
		_held_seen[account] = {"key": "%d|%s" % [idx, gun], "fit": fit}
		return


func _flush_wear() -> void:
	for account: Variant in _fit_dirty.keys():
		_write_held(str(account), str(_fit_dirty[account]))
	_fit_dirty.clear()


## patches.json (npc.gd _server_sell): a player sells the item in [param slot_index] to [param npc], a
## dealer that buys. A gun with parts on it: they come off into the bag first (a used part that wears
## out goes in the bin, as when it is taken off), so the gun sells bare.
func before_sell(npc: Node, peer: int, slot_index: int) -> void:
	if not _is_host() or not _items_ok():
		return
	var player := _player_of_peer(peer)
	if player == null or npc == null or not npc.has_method(&"can_sell_item"):
		return
	var inv := player.get(&"inventory") as Inventory
	if inv == null or slot_index < 0 or slot_index >= inv.slots.size():
		return
	var row := inv.get_slot(slot_index)
	var gun := String(row.get("id", ""))
	var item := ItemDB.get_item(StringName(gun))
	if item == null or not item.is_gun() or not bool(npc.call(&"can_sell_item", item)):
		return
	var account := _account_of(player)
	if slot_index == _held_index(player):
		_flush_wear()
		row = inv.get_slot(slot_index)
	var fit: Variant = row.get(FIT_KEY, {})
	if not (fit is Dictionary) or ((fit as Dictionary).get("f", {}) as Dictionary).is_empty():
		return
	var parts: Dictionary = (fit as Dictionary).get("f", {})
	var worn: Dictionary = (fit as Dictionary).get("w", {})
	var back: Array[String] = []
	var binned: Array[String] = []
	var builtin: Dictionary = _profile_of(StringName(gun)).get("builtin", {})
	for slot: Variant in parts:
		var att := String(parts[slot])
		if not ATTACHMENTS.has(att) or builtin.has(slot):
			continue
		var full := int((ATTACHMENTS[att] as Dictionary).get("wear_shots", 0))
		if full > 0 and int(worn.get(slot, full)) < full:
			binned.append(String(ATTACHMENTS[att].name))
			continue
		WorldRuntime.give_or_drop(player, item_id_of(att), 1)
		back.append(String(ATTACHMENTS[att].name))
	inv.patch_slot(slot_index, {FIT_KEY: {}})
	if slot_index == _held_index(player):
		_held_seen.erase(account)       # reloaded (bare) on the next tick, if it is still there
	var said := ""
	if not back.is_empty():
		said = "%s back in your bag." % ", ".join(back)
	if not binned.is_empty():
		said += (" " if said != "" else "") + "%s used, so binned." % ", ".join(binned)
	if said != "":
		_tell(player, "+Parts off the %s before selling: %s" % [item.display_name, said])
	_log("%s sold a %s: parts taken off first (%s)" % [account, gun, said])


# ---- WEAR (host): attachments with "wear_shots" fall apart after that many shots ---------------

func _wear_of(account: String, gun: String, slot: String, full: int) -> int:
	var guns: Dictionary = _wear.get(account, {})
	return int((guns.get(gun, {}) as Dictionary).get(slot, full))


# Shots left (n > 0), or n <= 0 to forget the slot (nothing that wears out is on it).
func _set_wear(account: String, gun: String, slot: String, n: int) -> void:
	var guns: Dictionary = _wear.get(account, {})
	var row: Dictionary = guns.get(gun, {})
	if n > 0:
		row[slot] = n
	else:
		row.erase(slot)
	if row.is_empty():
		guns.erase(gun)
	else:
		guns[gun] = row
	if guns.is_empty():
		_wear.erase(account)
	else:
		_wear[account] = guns
	_table_sent = ""
	if _items_ok():
		_fit_dirty[account] = gun       # v0.24: written to the gun item within a second


func _is_used(account: String, gun: String, slot: String, att: String) -> bool:
	var full := int((ATTACHMENTS.get(att, {}) as Dictionary).get("wear_shots", 0))
	return full > 0 and _wear_of(account, gun, slot, full) < full


## Host: a shot really went off with this gun (combat_ext.gd). Wears down what wears out.
func note_shot(player: Node, item: ItemData) -> void:
	if not _is_host() or player == null or not is_instance_valid(player) or item == null:
		return
	var account := _account_of(player)
	var gun := String(item.id)
	var row: Dictionary = ((_guns.get(account, {}) as Dictionary).get(gun, {}) as Dictionary).duplicate()
	if row.is_empty():
		return
	var broke: Array[String] = []
	for slot: Variant in row.keys():
		var att := String(row[slot])
		var full := int((ATTACHMENTS.get(att, {}) as Dictionary).get("wear_shots", 0))
		if full <= 0:
			continue
		var left := _wear_of(account, gun, String(slot), full) - 1
		if left > 0:
			_set_wear(account, gun, String(slot), left)
			continue
		_set_wear(account, gun, String(slot), 0)
		row.erase(slot)
		broke.append(String(ATTACHMENTS[att].name))
	if broke.is_empty():
		return
	_store_row(account, gun, row)
	for what: String in broke:
		_tell(player, "-Your %s fell apart." % what)


func _tell(player: Node, text: String) -> void:
	if text == "" or player == null:
		return
	if bool(player.get(&"is_local")):
		_toast(text)
	elif _online():
		_rpc_told.rpc_id(int(player.get(&"peer_id")), text)


func _toast(text: String) -> void:
	var good := text.begins_with("+")
	if good and extras != null and Time.get_ticks_msec() < extras.quiet_until:
		return                          # a saved build going on: one message for all of it
	UIManager.toast(text.substr(1), UIManager.ToastKind.GOOD if good else UIManager.ToastKind.WARN, 1.8)


# ---- CO-OP --------------------------------------------------------------------------------------

func _online() -> bool:
	return NetUtil.in_session() and multiplayer.has_multiplayer_peer() \
			and not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer)


func _is_host() -> bool:
	return NetUtil.is_server(self)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_fit(gun: String, slot: String, att: String) -> void:
	if not _is_host():
		return
	var peer := multiplayer.get_remote_sender_id()
	var player := _player_of_peer(peer)
	if player == null:
		return
	_tell(player, _server_fit(player, StringName(gun), slot, att))


@rpc("authority", "call_remote", "reliable")
func _rpc_told(text: String) -> void:
	if NetUtil.from_server(self):
		_toast(text)


@rpc("authority", "call_remote", "reliable")
func _rpc_table(table: Dictionary, wear: Dictionary, extra: Dictionary) -> void:
	if not NetUtil.from_server(self):
		return
	var lasers := {}
	var on_data: Variant = extra.get("lasers", {})
	if on_data is Dictionary:
		for peer: Variant in on_data:
			lasers[int(peer)] = bool((on_data as Dictionary)[peer])
	_laser_seen = lasers
	var colors := {}
	var c_data: Variant = extra.get("colors", {})
	if c_data is Dictionary:
		for peer: Variant in c_data:
			colors[int(peer)] = _clean_colors((c_data as Dictionary)[peer])
	_colors_seen = colors
	var next := {}
	for peer: Variant in table:
		next[int(peer)] = _clean(table[peer])
	_effective = next
	var seen := {}
	for peer: Variant in wear:
		seen[int(peer)] = _clean_wear(wear[peer], next.get(int(peer), {}))
	_wear_seen = seen
	_shot_cache.clear()
	_refit_all()


# The host sends everyone's fittings (by peer) twice a second when they change.
func _tick_table(delta: float) -> void:
	if not _online() or not _is_host():
		return
	_table_t -= delta
	if _table_t > 0.0 and _table_sent != "":
		return
	_table_t = 0.5
	var table := {}
	var wear := {}
	var lasers := {}
	var colors := {}
	for node: Node in get_tree().get_nodes_in_group(&"player"):
		var peer := int(node.get(&"peer_id"))
		var row := _effective_for(node)
		if peer > 0 and not row.is_empty():
			table[peer] = row
			var worn: Dictionary = _wear.get(_account_of(node), {})
			if not worn.is_empty():
				wear[peer] = worn
			if row_has_laser(row):
				lasers[peer] = bool(_live_of(node).get("on", true))
				var picked: Dictionary = _colors.get(_account_of(node), {})
				if not picked.is_empty():
					colors[peer] = picked
	var extra := {"lasers": lasers, "colors": colors}
	var text := var_to_str([table, wear, extra])
	if text == _table_sent:
		return
	_table_sent = text
	_rpc_table.rpc(table, wear, extra)


func _on_peer_connected(_peer: int) -> void:
	_table_sent = ""
	if extras != null:
		extras.peer_came()


func _on_peer_disconnected(peer: int) -> void:
	_effective.erase(peer)
	_wear_seen.erase(peer)
	_live.erase(peer)
	_laser_seen.erase(peer)
	_colors_seen.erase(peer)
	_table_sent = ""
	if extras != null:
		extras.peer_left(peer)


# ---- SAVING (host) -------------------------------------------------------------------------------
# SAVE_FILE: {"version": 3, "saves": {save path: {"guns": {account: {gun: {slot: att}}},
# "wear": {account: {gun: {slot: shots left}}}}}} (v2: save path -> the "guns" part). Written only when
# the game saves, so the fittings always match the bags in the game's save (an attachment can't be
# both in the bag and on the gun after loading an older save).

# The game loads the save when a game is hosted (single player too) and then starts the session.
func _on_session_started() -> void:
	_effective = {}
	_session = ""
	if _is_host():
		_session = String(SaveGame.path)
		_load_guns()


func _on_session_ended(_reason: String = "") -> void:
	_guns = {}
	_wear = {}
	_legacy = {}
	_legacy_wear = {}
	_held_seen = {}
	_fit_dirty = {}
	_wear_seen = {}
	_effective = {}
	_session = ""
	_colors = {}
	_refunds = {}
	_colors_seen = {}
	_live = {}
	_laser_seen = {}
	_shot_cache.clear()
	if extras != null:
		extras.session_over()


# In case the session started before this mod was listening.
func _tick_session() -> void:
	if _session == "" and _is_host() and _local_player() != null:
		_session = String(SaveGame.path)
		_load_guns()


func _load_guns() -> void:
	_guns = {}
	_wear = {}
	_legacy = {}
	_legacy_wear = {}
	_held_seen = {}
	_fit_dirty = {}
	var saves := _read_saves()
	var data: Dictionary = saves.get(String(SaveGame.path), {})
	var guns_data: Variant = data.get("guns", {})
	var wear_data: Variant = data.get("wear", {})
	_colors = {}
	var color_data: Variant = data.get("colors", {})
	if color_data is Dictionary:
		for account: Variant in color_data:
			var picked := _clean_colors((color_data as Dictionary)[account])
			if not picked.is_empty():
				_colors[str(account)] = picked
	_refunds = _clean_refunds(data.get("refunds", {}))
	if guns_data is Dictionary:
		for account: Variant in guns_data:
			_note_refunds(str(account), (guns_data as Dictionary)[account])
			var guns := _clean((guns_data as Dictionary)[account])
			if guns.is_empty():
				continue
			var worn := {}
			if wear_data is Dictionary and (wear_data as Dictionary).has(account):
				worn = _clean_wear((wear_data as Dictionary)[account], guns)
			if _items_ok():
				# v0.24: kept on each gun item now; these (0.23 and older) go onto the first matching gun held
				_legacy[str(account)] = guns
				if not worn.is_empty():
					_legacy_wear[str(account)] = worn
				continue
			_guns[str(account)] = guns
			if not worn.is_empty():
				_wear[str(account)] = worn
	_shot_cache.clear()
	_table_sent = ""
	_refit_all()


# ---- REFUNDS (v0.16.1) ---------------------------------------------------------------------------
# An attachment that was fitted but no longer fits its gun (v0.16.1 took optics off shotguns) comes off
# when the save loads; it goes back to its owner's bag (or at their feet) the next time they are in the
# world, kept in the save until then. Worn ones too: they were paid for.

func _note_refunds(account: String, rows: Variant) -> void:
	if not (rows is Dictionary):
		return
	for gun: Variant in rows:
		var row: Variant = (rows as Dictionary)[gun]
		var item := ItemDB.get_item(StringName(str(gun)))
		if not (row is Dictionary) or item == null or not item.is_gun():
			continue                    # an unknown gun (its mod is gone): its row is kept out, as before
		for slot: Variant in row:
			var att := str((row as Dictionary)[slot])
			if not ATTACHMENTS.has(att) or String(ATTACHMENTS[att].get("slot", "")) != str(slot):
				continue
			if can_fit(StringName(str(gun)), str(slot), att):
				continue
			var mine: Dictionary = _refunds.get(account, {})
			mine[att] = int(mine.get(att, 0)) + 1
			_refunds[account] = mine
			_log("%s no longer fits the %s: it comes off and goes back to its owner" % [String(ATTACHMENTS[att].name), item.display_name])


func _clean_refunds(data: Variant) -> Dictionary:
	var out := {}
	if not (data is Dictionary):
		return out
	for account: Variant in data:
		var row: Variant = (data as Dictionary)[account]
		if not (row is Dictionary):
			continue
		var keep := {}
		for att: Variant in row:
			if ATTACHMENTS.has(str(att)) and int((row as Dictionary)[att]) > 0:
				keep[str(att)] = mini(int((row as Dictionary)[att]), 20)
		if not keep.is_empty():
			out[str(account)] = keep
	return out


func _tick_refunds(delta: float) -> void:
	if _refunds.is_empty() or not _is_host():
		return
	_refund_t -= delta
	if _refund_t > 0.0:
		return
	_refund_t = 1.0
	for node: Node in get_tree().get_nodes_in_group(&"player"):
		if not is_instance_valid(node) or node.get(&"inventory") == null:
			continue
		var account := _account_of(node)
		if not _refunds.has(account):
			continue
		var names: Array[String] = []
		var mine: Dictionary = _refunds[account]
		for att: String in mine:
			WorldRuntime.give_or_drop(node, item_id_of(att), int(mine[att]))
			names.append("%s x%d" % [String(ATTACHMENTS[att].name), int(mine[att])] if int(mine[att]) > 1 else String(ATTACHMENTS[att].name))
		_refunds.erase(account)
		_tell(node, "+Taken off (no longer fits that gun) and given back: %s." % ", ".join(names))


# save path -> {"guns": ..., "wear": ...}, from a v3 or v2 file.
func _read_saves() -> Dictionary:
	if not FileAccess.file_exists(SAVE_FILE):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_FILE))
	if not (data is Dictionary):
		return {}
	var version := int((data as Dictionary).get("version", 0))
	var saves: Variant = (data as Dictionary).get("saves", {})
	if not (saves is Dictionary) or (version != SAVE_VERSION and version != 2):
		return {}                       # v0.1 kept only choices (nothing was taken from bags)
	var out := {}
	for path: Variant in saves:
		var entry: Variant = (saves as Dictionary)[path]
		if not (entry is Dictionary):
			continue
		if version == 2:
			out[str(path)] = {"guns": entry, "wear": {}}
		else:
			out[str(path)] = {"guns": (entry as Dictionary).get("guns", {}), "wear": (entry as Dictionary).get("wear", {}),
				"colors": (entry as Dictionary).get("colors", {}), "refunds": (entry as Dictionary).get("refunds", {})}
	return out


func _on_game_saved() -> void:
	if not _is_host():
		return
	var saves := _read_saves()
	_flush_wear()
	var guns_out := _legacy.duplicate(true) if _items_ok() else _guns.duplicate(true)
	var wear_out := _legacy_wear.duplicate(true) if _items_ok() else _wear.duplicate(true)
	saves[String(SaveGame.path)] = {"guns": guns_out, "wear": wear_out, "colors": _colors.duplicate(true),
		"refunds": _refunds.duplicate(true)}
	var f := FileAccess.open(SAVE_FILE, FileAccess.WRITE)
	if f == null:
		_err("could not save the fitted attachments (%s)" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify({"version": SAVE_VERSION, "saves": saves}, "\t"))
	f.close()


func _on_household_wiped() -> void:
	if _is_host():
		_guns = {}
		_wear = {}
		_legacy = {}                    # v0.24: a new game in this slot gets none of the old fittings
		_legacy_wear = {}
		_held_seen = {}
		_fit_dirty = {}
		_colors = {}
		_refunds = {}
		_shot_cache.clear()
		_table_sent = ""
		_refit_all()


# ---- ITEMS, UPGRADES AND DEALER -------------------------------------------------------------------

func _on_items_reloaded() -> void:
	_shot_cache.clear()
	_register_items()
	_register_recipes()
	_register_gun_paths.call_deferred()  # v0.17: after the guns have put their rows back; game gun prices again


func _register_items() -> void:
	for att: String in ATTACHMENTS:
		var def: Dictionary = ATTACHMENTS[att]
		var it := _items.get(att) as ItemData
		if it == null:
			it = ItemData.new()
			it.id = item_id_of(att)
			it.resource_name = String(def.name)
			it.display_name = String(def.name)
			it.description = "Gun attachment (%s). %s\nWith a gun in hand, press %s to fit it to the gun." % [
				String(SLOT_NAMES.get(String(def.slot), def.slot)).to_lower(), String(def.blurb),
				OS.get_keycode_string(MENU_KEY)]
			it.category = ItemData.Category.COMPONENT
			it.max_stack = 5
			it.buy_price = int(def.get("buy_price", 0))
			it.sell_value = int(def.get("sell_value", maxi(1, roundi(float(it.buy_price) * 0.4))))
			if is_crafted(att):
				it.description += "\nCrafted in your inventory (Crafting tab) once unlocked in UPGRADES."
			it.unlock_tier = 0
			it.illegal = false
			it.tint = Color(0.22, 0.23, 0.25)
			it.icon_shape = ItemData.IconShape.BAR
			it.mesh_kind = ItemData.MeshKind.CYLINDER
			it.mesh_size = Vector3(0.04, 0.04, 0.12)
			var scene := _build_world_scene(att)
			if scene != null:
				it.world_scene = scene
				it.hand_scene = scene
			_items[att] = it
		_add_item(it)


# Crafted attachments ("recipe"), v0.17: made in the inventory's Crafting tab once their unlock is
# bought, so each is a row in the shared "hood_mod_unlocks" list ("crafts"; other mods add theirs).
# The crafting bench recipes of v0.8-v0.16 are gone (taken out if an older copy put them in).
func _register_recipes() -> void:
	var by_station: Variant = ItemDB.get(&"_by_station")
	var order := 10
	for att: String in UNLOCK_ORDER:
		var def: Dictionary = ATTACHMENTS.get(att, {})
		if not def.has("recipe"):
			continue
		var old_id := RECIPE_PREFIX + att
		if ItemDB.recipes.has(old_id):
			ItemDB.recipes.erase(old_id)
		if by_station is Dictionary:
			var bucket: Array = (by_station as Dictionary).get(String(RECIPE_STATION), [])
			for old: Variant in bucket.duplicate():
				if old is RecipeData and String((old as RecipeData).id) == old_id:
					bucket.erase(old)
		var spec: Dictionary = def.recipe
		var inputs: Dictionary = spec.get("inputs", {})
		var missing: Array[String] = []
		var ins := {}
		for id: Variant in inputs:
			if ItemDB.get_item(StringName(id)) == null:
				missing.append(str(id))
			ins[String(id)] = int(inputs[id])
		if inputs.is_empty() or not missing.is_empty():
			_err("%s: not craftable (unknown items: %s)" % [att, ", ".join(missing)])
			continue
		_hmu_put("crafts", {"id": RECIPE_PREFIX + att, "name": String(def.name), "item": item_id_of(att), "count": 1,
			"inputs": ins, "time": float(spec.get("time", 2.0)), "perk": StringName("attachment_" + att),
			"group": "Attachments", "order": order}, "id")
		order += 1


func _add_item(it: ItemData) -> void:
	ItemDB.items[String(it.id)] = it
	var by_cat: Variant = ItemDB.get(&"_by_category")
	if by_cat is Dictionary:
		var bucket: Array = (by_cat as Dictionary).get(it.category, [])
		for old: Variant in bucket.duplicate():
			if old != null and StringName(old.get(&"id")) == it.id:
				bucket.erase(old)
		bucket.append(it)
		(by_cat as Dictionary)[it.category] = bucket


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
	_register_gun_paths()               # first, so the attachment columns can follow them
	for col: Dictionary in PERK_COLUMNS:
		_hmu_put("columns", {"id": col.id, "name": col.name, "kind": &"unlock", "after": col.after}, "id")
		var prev := &""
		for att: String in UNLOCK_ORDER:
			var def: Dictionary = ATTACHMENTS.get(att, {})
			if def.is_empty() or category_of(att) != String(col.slot):
				continue
			var perk := StringName("attachment_" + att)
			var row := {
				"id": perk,
				"name": String(def.name),
				"item": item_id_of(att),
				"price": int(def.get("unlock_price", 0)),
				"blurb": "%s %s" % [String(def.blurb), "Craft it in your inventory (Crafting tab)." if is_crafted(att)
					else "Sold at the black market."],
				"column": col.id,
				"after": prev,
			}
			if bool(def.get("unlocked", false)) or is_crafted(att):
				row["default"] = true    # unlocked from the start (v0.21: every crafted part too)
			_hmu_put("perks", row, "id")
			prev = perk
	for att: String in UNLOCK_ORDER:
		if ATTACHMENTS.has(att) and not is_crafted(att):
			_hmu_put("stock", {"vendor": String(DEALER), "item": item_id_of(att), "after": STOCK_AFTER}, "item")


# v0.17: the HOOD and MILITARY columns, the game's guns taken over into MILITARY, and every gun row put
# in path order with its path and price (the rows are put again in order, so each lands after the one
# before it whichever gun registered first). Runs again after the guns have registered.
func _register_gun_paths() -> void:
	var reg := _hmu_reg()
	var old_cols: Array = reg.get("columns", [])
	for i in range(old_cols.size() - 1, -1, -1):
		if old_cols[i] is Dictionary and StringName((old_cols[i] as Dictionary).get("id", &"")) == &"modded_guns":
			old_cols.remove_at(i)       # v0.16's MODDED GUNS column
	for col: Dictionary in GUN_PATH_COLUMNS:
		_hmu_put("columns", col.duplicate(), "id")
	var have := {}
	for row: Variant in reg.get("perks", []):
		if row is Dictionary:
			have[StringName((row as Dictionary).get("id", &""))] = row
	for path: StringName in GUN_PATHS:
		var prev := &""
		for spec: Dictionary in GUN_PATHS[path]:
			var id := StringName(spec.id)
			var row: Dictionary
			if bool(spec.get("kit", false)):
				var kit: Dictionary = HOMEMADE_KIT.duplicate(true)
				kit["id"] = id
				kit["craft"] = homemade_items()
				kit["price"] = 0
				kit["column"] = path
				kit["after"] = prev
				if (kit["craft"] as Array).is_empty():
					continue            # nothing home-made started: no goal
				_hmu_put("perks", kit, "id")
				prev = id
				continue
			if bool(spec.get("game", false)):
				row = {"id": id, "name": String(spec.name), "item": StringName(spec.item), "blurb": String(spec.blurb)}
			elif have.has(id):
				row = (have[id] as Dictionary).duplicate(true)
			else:
				continue                # that gun didn't start (its old stand-alone mod is in use)
			row["price"] = int(spec.price)
			row["column"] = path
			row["path"] = path
			row["after"] = prev
			row.erase("requires")
			row.erase("default")
			if bool(spec.get("default", false)):
				row["default"] = true   # v0.21: free from the start; taking it doesn't pick a path
				row.erase("path")
			if StringName(spec.get("requires", &"")) != &"" and _has_kit():
				row["requires"] = StringName(spec.requires)
			_hmu_put("perks", row, "id")
			prev = id
	var reset: Dictionary = GUN_PATH_RESET.duplicate(true)
	reset["after"] = &""
	_hmu_put("perks", reset, "id")
	_set_game_gun_prices()
	_guard_path.call_deferred()


## v0.21: the items to craft for the Home-made Kit: the crafted guns and the crafted attachments.
func homemade_items() -> Array[StringName]:
	var out: Array[StringName] = []
	for gid: Variant in _gun_nodes:
		var node: Variant = _gun_nodes[gid]
		if is_instance_valid(node) and (node as Object).has_method(&"config") and (node as Object).has_method(&"item"):
			var cfg: Dictionary = (node as Object).call(&"config")
			if cfg.has("recipe") and (node as Object).call(&"item") != null:
				out.append(StringName(cfg.get("id", "")))
	for att: String in UNLOCK_ORDER:
		if ATTACHMENTS.has(att) and is_crafted(att) and ItemDB.get_item(item_id_of(att)) != null:
			out.append(item_id_of(att))
	return out


func _has_kit() -> bool:
	return not homemade_items().is_empty()


func _set_game_gun_prices() -> void:
	for id: StringName in GAME_GUN_PRICES:
		var it := ItemDB.get_item(id)
		if it == null:
			continue
		var price := roundi(float(GAME_GUN_PRICES[id]) * GUN_BUY_SHARE / 10.0) * 10
		it.buy_price = price
		if it.sell_value > price / 2:
			it.sell_value = price / 2   # never worth more sold on than half what it costs


# ---- ADD-ON SCRIPTS --------------------------------------------------------------------------------
# Gives a game node an add-on script (which extends the node's own script), keeping every value and
# every signal connection it has.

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


# The shared unlocks add-on goes on a node unless one is there already (from this mod or another).
func _install_hmu(node: Object, base: Script, addon: Script, what: String) -> void:
	if node == null or addon == null:
		return
	if node.has_method(&"hood_mod_unlocks"):
		_upgrade_hmu(node, addon, what)
		return
	if node.get_script() != base:
		_err("%s already has another mod's script - attachments can't be added there" % what)
		return
	if _swap_script(node, addon):
		if node.has_method(&"hmu_attach") and node is Node and (node as Node).is_node_ready():
			node.call(&"hmu_attach")
		if not _hmu_ok.has(what):
			_hmu_ok[what] = true
			_log("%s: shared unlocks add-on installed" % what)
	else:
		_err("could not extend %s - attachments are missing there" % what)


func _hook_heists() -> void:
	var heists := get_node_or_null(^"/root/Heists")
	if heists == null:
		_err("UPGRADES: Heists not found - attachments are never locked")
		return
	_install_hmu(heists, _heists_base, _hmu_heists, "UPGRADES")


func _hook_tree() -> void:
	if not is_inside_tree():
		return
	if not get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.connect(_on_node_added)
		for node: Node in get_tree().root.find_children("*", "", true, false):
			_on_node_added(node)


func _on_node_added(node: Node) -> void:
	var s: Variant = node.get_script()
	if s == null:
		return
	if s == _combat_base and _combat_ext != null and node.name == "Combat":
		if not _swap_script(node, _combat_ext):
			_err("could not extend a player's combat - attachments don't change that player's shots")
		else:
			node.set_process(true)          # quicker reloads speed up the reload animation
	elif s == _npc_base and StringName(node.get(&"archetype")) == DEALER:
		_install_hmu(node, _npc_base, _hmu_dealer, "black market dealer")
	elif s == _shop_base and _shop_ext != null:
		if _swap_script(node, _shop_ext):
			_log("dealer: Attachments tab added to the shop window")
		else:
			_err("could not extend the shop window - attachments stay on the dealer's Tools tab")
	elif _tree_kind(s as Script) == 1:
		_hook_perk_tree(node, s as Script)
	elif node is Control and (s as Script).resource_path.ends_with("_window.gd") and "_perk_view" in node:
		_watch_planner(node)
	elif node is Control and (s as Script).resource_path.get_file().contains("planner"):
		_note_tree("UPGRADES: a planner screen without a perk view (%s) - the mod can't find its UPGRADES tree" %
			(s as Script).resource_path)
	elif node is Control and node.has_signal(&"perk_pressed"):
		_check_perk_tree.call_deferred(node, 0)      # once its window has it in _perk_view
	elif node is Control and (s as Script).resource_path.get_file().contains("perk"):
		_note_tree("UPGRADES: a perk screen with an unknown script (%s, base %s) was left as it is" % [
			(s as Script).resource_path, String((s as Script).get_instance_base_type())])


# The planner's UPGRADES tree (v0.15.2, v0.16.1): 1 = the game's PerkTreeView itself (what the
# planner's _build_perks makes, hooked straight away as the other mods do), 2 = a script built on it
# (ShopPerkTreeView, the stores' upgrade trees, and anything else), 0 = other. Kind 2 is only hooked by
# _check_perk_tree, for the planner's own tree. (jo's 0.15.2 log named shop_perk_tree_view.gd: that one
# is StoreManagerWindow's store upgrades, built at start; the family tree is built when UPGRADES opens.)
func _tree_kind(s: Script) -> int:
	if s == null:
		return 0
	if s == _tree_base:
		return 1
	if String(s.get_global_name()) == "ShopPerkTreeView" or s.resource_path.ends_with("/shop_perk_tree_view.gd"):
		return 2
	var base: Script = s
	for depth in 16:
		if base == null:
			return 0
		var gname := String(base.get_global_name())
		if base == _tree_base or gname == "PerkTreeView":
			return 1 if base == s else 2
		base = base.get_base_script()
	return 0


# v0.16.1: a perk tree that isn't the game's plain PerkTreeView (a ShopPerkTreeView or any other class
# built on it) gets the add-on only if it is the planner's own UPGRADES tree: the one its window keeps
# in _perk_view (MissionPlannerWindow._build_perks). A store's upgrade tree (StoreManagerWindow's
# _upgrade_tree, the ShopPerkTreeView jo's log named) is left exactly as the game made it.
func _check_perk_tree(node: Node, tries: int) -> void:
	if not is_instance_valid(node) or not node.is_inside_tree() or node.has_method(&"hood_mod_unlocks"):
		return
	var s := node.get_script() as Script
	var win := node.get_parent()
	while win != null and not ("_perk_view" in win):
		win = win.get_parent()
	if win != null and win.get(&"_perk_view") == node:
		_hook_perk_tree(node, s)
		return
	if win != null and win.get(&"_perk_view") == null and tries < 4:
		get_tree().create_timer(0.5).timeout.connect(_check_perk_tree.bind(node, tries + 1))
		return
	var where: Script = win.get_script() as Script if win != null else null
	_note_tree("UPGRADES: a perk tree that isn't the planner's (%s, in %s) was left as it is" % [
		s.resource_path if s != null else "?", where.resource_path if where != null else "no planner window"], false)


# v0.17: another mod's older copy of a shared add-on (hood_mod_unlocks() lower than ours) is swapped for
# this mod's newer copy, keeping every value, when both are built on the same script. v2 adds the gun
# paths (HOOD / MILITARY), game perks moved into them, the path lock and the reset.
func _upgrade_hmu(node: Object, addon: Script, what: String) -> bool:
	var have := int(node.call(&"hood_mod_unlocks"))
	var ours := _addon_version(addon)
	if have >= ours:
		return true
	var cur := node.get_script() as Script
	if cur == null or cur == addon or cur.get_base_script() != addon.get_base_script():
		_note_tree("%s: another mod's older shared unlocks add-on (v%d) is on it and could not be upgraded to v%d" % [what, have, ours])
		return false
	if not _swap_script(node, addon):
		_note_tree("%s: could not upgrade the shared unlocks add-on (v%d to v%d)" % [what, have, ours])
		return false
	if node.has_method(&"hmu_attach") and node is Node and (node as Node).is_node_ready():
		node.call(&"hmu_attach")
	_log("%s: shared unlocks add-on upgraded from v%d to v%d (another mod's older copy)" % [what, have, ours])
	return true


func _addon_version(addon: Script) -> int:
	if addon == null or not addon.can_instantiate():
		return 0
	var src := addon.source_code
	var at := src.find("func hood_mod_unlocks() -> int:")
	if at < 0:
		return 0
	var ret := src.find("return ", at)
	return src.substr(ret + 7, 4).to_int() if ret >= 0 else 0


# v0.16.2: the planner window (MissionPlannerWindow, or a window built on it) is watched from when it
# appears: its UPGRADES tree (_perk_view) is hooked as soon as it exists, whatever its script, even if
# it was made before this mod started or without passing the checks above. Each window is logged once.
func _watch_planner(win: Node) -> void:
	for w: Variant in _planners:
		if (w as WeakRef).get_ref() == win:
			return
	_planners.append(weakref(win))
	var ws := win.get_script() as Script
	_note_tree("UPGRADES: planner window found (%s, %s), watching for its UPGRADES tree" % [
		ws.resource_path if ws != null else "?", String(win.get(&"window_id")) if "window_id" in win else "?"], false)
	_planner_t = 0.0


func _tick_planners(delta: float) -> void:
	if _planners.is_empty():
		return
	_planner_t -= delta
	if _planner_t > 0.0:
		return
	_planner_t = 0.5
	var keep: Array = []
	for w: Variant in _planners:
		var win := (w as WeakRef).get_ref() as Node
		if win == null or not is_instance_valid(win):
			continue
		keep.append(w)
		var tree: Variant = win.get(&"_perk_view")
		if not (tree is Node) or not is_instance_valid(tree) or not (tree as Node).is_inside_tree():
			continue
		var t := tree as Node
		if t.has_method(&"hood_mod_unlocks"):
			if not _hmu_ok.has("UPGRADES tree (family perks): shared unlocks add-on installed") and \
					not _hmu_ok.has("planner tree seen hooked"):
				_hmu_ok["planner tree seen hooked"] = true
				_log("UPGRADES tree (family perks): has the shared unlocks add-on (installed by this or another mod)")
			continue
		var ts := t.get_script() as Script
		if ts == null:
			_note_tree("UPGRADES tree (family perks): it has no script - the mod columns can't be added", true)
			continue
		_hook_perk_tree(t, ts)
	_planners = keep


func _hook_perk_tree(node: Node, s: Script) -> void:
	var what := "UPGRADES tree (family perks)"
	if node.has_method(&"hood_mod_unlocks"):
		_note_tree("%s: already has the shared unlocks add-on (installed by another mod)" % what, false)
		if _tree_kind(node.get_script() as Script) > 0 and _hmu_tree != null:
			_upgrade_hmu(node, _hmu_tree, what)
		return
	var kind := _tree_kind(s)
	if kind == 1:
		_install_hmu(node, s, _hmu_tree, what)
	else:
		var ext := _ext_for(s, HMU_TREE, _tree_exts)
		if ext == null:
			_note_tree("%s: its script (%s) could not be extended - the mod columns are not shown there" % [what, s.resource_path])
			return
		if not _swap_script(node, ext):
			_note_tree("%s: could not extend it (%s) - the mod columns are not shown there" % [what, s.resource_path])
			return
		if node.has_method(&"hmu_attach") and node.is_node_ready():
			node.call(&"hmu_attach")
		if not _hmu_ok.has(what):
			_hmu_ok[what] = true
			_log("%s: shared unlocks add-on installed (on top of %s)" % [what, s.resource_path])
	if node.has_method(&"hood_mod_unlocks") and node.has_method(&"refresh") and node.is_node_ready():
		node.call(&"refresh")


func _note_tree(text: String, warn := true) -> void:
	if not _hmu_ok.has(text):
		_hmu_ok[text] = true
		if warn:
			_err(text)
		else:
			_log(text)


# One of this mod's add-on files (whose first line is "extends ...") rebuilt to extend `s`.
# DECLARED in mod.json ("hidden_code"): this builds a script at run time from unlocks_tree.gd's text,
# changing only its extends line (used only for the planner's own UPGRADES tree, when its script is one
# built on PerkTreeView rather than PerkTreeView itself; see _check_perk_tree).
func _ext_for(s: Script, file: String, cache: Dictionary) -> Script:
	if s == null or s.resource_path == "":
		return null
	if cache.has(s.resource_path):
		return cache[s.resource_path]
	var text := ""
	for dir: String in _mod_dirs():
		var path := dir.path_join(file)
		if FileAccess.file_exists(path):
			text = FileAccess.get_file_as_string(path)
			break
	var lines := text.split("\n")
	if lines.is_empty() or not lines[0].begins_with("extends "):
		return null
	lines[0] = "extends \"%s\"" % s.resource_path
	var script := GDScript.new()
	script.source_code = "\n".join(lines)
	if script.reload() != OK or not script.can_instantiate():
		return null
	cache[s.resource_path] = script
	return script


# v0.17.4: every player's Combat node, checked twice a second. Another mod can give it its own script
# (Reshape Arms puts rs_combat.gd on it, which threw away combat_ext.gd: no silencer, no attachment
# stats, recoil, magazines or hearing). If that script is built on the game's CombatController, this
# mod's combat_ext.gd is rebuilt on top of it (_ext_for: only the extends line changes), so both work.
func _check_combat() -> void:
	if _combat_ext == null or _combat_base == null:
		return
	for p: Node in get_tree().get_nodes_in_group(&"player"):
		if not is_instance_valid(p):
			continue
		var c: Variant = p.get(&"combat")
		if not (c is Node) or not is_instance_valid(c) or (c as Node).has_method(&"gun_attachments_combat"):
			continue
		var node := c as Node
		var s := node.get_script() as Script
		var ext: Script = null
		if s == _combat_base:
			ext = _combat_ext
		elif _built_on(s, _combat_base):
			# DECLARED in mod.json ("hidden_code", v0.17.4): combat_ext.gd rebuilt to extend that script.
			ext = _ext_for(s, COMBAT_EXT, _combat_exts)
		var path := s.resource_path if s != null else "none"
		if ext == null:
			if not _combat_said.has(path):
				_combat_said[path] = true
				_err("%s's combat has a script this mod can't build on (%s) - attachments don't change their shots" % [p.name, path])
			continue
		var proc := node.is_processing()
		var phys := node.is_physics_processing()
		if not _swap_script(node, ext):
			if not _combat_said.has(path):
				_combat_said[path] = true
				_err("could not extend %s's combat (%s) - attachments don't change their shots" % [p.name, path])
			continue
		node.set_process(true)          # quicker reloads speed up the reload animation
		node.set_physics_process(phys or proc)
		if ext != _combat_ext and not _combat_said.has(path):
			_combat_said[path] = true
			_log("combat: attachments work on top of another mod's combat script (%s)" % path)


func _built_on(s: Script, base: Script) -> bool:
	var at := s.get_base_script() if s != null else null
	while at != null:
		if at == base:
			return true
		at = at.get_base_script()
	return false


# The dealer's Attachments tab, checked twice a second: whenever the game has a shop window that
# isn't extended yet (made before this mod loaded, made again later, or given another mod's script
# that itself extends the game's shop window), it gets shop_ext.gd.
func _check_shop() -> void:
	if _shop_ext == null or _shop_base == null:
		return
	var w: Node = UIManager.find_window(&"shop")
	if w == null or not is_instance_valid(w) or w.has_method(&"gun_attachments_shop"):
		return
	var s := w.get_script() as Script
	var ext: Script = _shop_ext if s == _shop_base else _shop_ext_for(s)
	if ext == null:
		_note_shop("the shop window has a script that isn't the game's shop window (%s) - attachments stay on the dealer's Tools tab" % (s.resource_path if s != null else "none"))
		return
	if not _swap_script(w, ext):
		_note_shop("could not extend the shop window - attachments stay on the dealer's Tools tab")
		return
	_log("dealer: Attachments tab added to the shop window%s" % ("" if ext == _shop_ext else " (on top of %s)" % s.resource_path))
	if w.is_node_ready() and bool(w.get(&"is_open")) and w.has_method(&"_rebuild"):
		w.call(&"_rebuild")


func _note_shop(text: String) -> void:
	if text != _shop_note:
		_shop_note = text
		_err(text)


# shop_ext.gd rebuilt to extend `s` (another mod's script on the shop window), if `s` extends the
# game's shop window. Null otherwise.
# DECLARED in mod.json ("hidden_code"): this builds a script at run time from shop_ext.gd's text,
# changing only its extends line.
func _shop_ext_for(s: Script) -> Script:
	if s == null or s.resource_path == "":
		return null
	var base := s
	while base != null and base != _shop_base:
		base = base.get_base_script()
	if base == null:
		return null
	if _shop_exts.has(s.resource_path):
		return _shop_exts[s.resource_path]
	var text := ""
	for dir: String in _mod_dirs():
		var path := dir.path_join(SHOP_EXT)
		if FileAccess.file_exists(path):
			text = FileAccess.get_file_as_string(path)
			break
	var lines := text.split("\n")
	if lines.is_empty() or not lines[0].begins_with("extends "):
		return null
	lines[0] = "extends \"%s\"" % s.resource_path
	var script := GDScript.new()
	script.source_code = "\n".join(lines)
	if script.reload() != OK or not script.can_instantiate():
		return null
	_shop_exts[s.resource_path] = script
	return script


# ---- MODELS -------------------------------------------------------------------------------------

func _load_attachment_model(att: String) -> bool:
	var def: Dictionary = ATTACHMENTS[att]
	var scene: Node3D = null
	if String(def.get("model", "")) != "":
		scene = _load_glb(String(def.model))
	elif def.has("shape"):
		scene = _build_shape(att, def.shape as Dictionary)
	else:
		return true                     # nothing to show (grip tape)
	if scene == null:
		return false
	if def.has("up"):
		var g := _measure_grip(scene, (def.up as Vector3).normalized(), (def.forward as Vector3).normalized())
		if g.is_empty():
			_err("%s: the model has no mesh" % String(def.model))
			scene.free()
			return false
		g["scene"] = scene
		_models[att] = g
		return true
	var axis: Vector3 = (def.get("axis", Vector3.BACK) as Vector3).normalized()
	var m := _measure(scene, axis)
	if m.is_empty():
		_err("%s: the model has no mesh" % String(def.model))
		scene.free()
		return false
	m["scene"] = scene
	_models[att] = m
	return true


func _load_glb(rel: String) -> Node3D:
	for dir: String in _mod_dirs():
		var file := dir.path_join(rel)
		if not FileAccess.file_exists(file):
			continue
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		var err := doc.append_from_buffer(FileAccess.get_file_as_bytes(file), file.get_base_dir(), state)
		if err != OK:
			_err("glb parse failed (%d) at %s" % [err, file])
			continue
		var scene := doc.generate_scene(state) as Node3D
		if scene == null:
			_err("glb produced no scene: " + file)
			continue
		scene.name = rel.get_file().get_basename()
		for mi: Node in scene.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return scene
	_err("%s not found next to main.gd" % rel)
	return null


# Length along the axis, the back end's centre (on the bore line) and the axis, in the model's space.
func _measure(scene: Node3D, axis: Vector3) -> Dictionary:
	var u := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := axis.cross(u).normalized()
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	var have := false
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		var xf := _xf_to(scene, mi)
		for p: Vector3 in mi.mesh.get_faces():
			var q := xf * p
			var c := Vector3(q.dot(axis), q.dot(u), q.dot(v))
			lo = Vector3(minf(lo.x, c.x), minf(lo.y, c.y), minf(lo.z, c.z))
			hi = Vector3(maxf(hi.x, c.x), maxf(hi.y, c.y), maxf(hi.z, c.z))
			have = true
	if not have or hi.x - lo.x <= 0.0:
		return {}
	var mid_u := (lo.y + hi.y) * 0.5
	var mid_v := (lo.z + hi.z) * 0.5
	return {
		"axis": axis,
		"length": hi.x - lo.x,
		"width": maxf(hi.y - lo.y, hi.z - lo.z),
		"rear_point": axis * lo.x + u * mid_u + v * mid_v,
	}


# A model made here, for attachments with no .glb yet: a tube along +Y, 1 long.
func _build_shape(att: String, shape: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = att
	var mesh := CylinderMesh.new()
	var r := float(shape.get("radius", 0.3))
	mesh.top_radius = r
	mesh.bottom_radius = r
	mesh.height = 1.0
	mesh.radial_segments = 16
	mesh.rings = 1
	var mi := MeshInstance3D.new()
	mi.name = "Tube"
	mi.mesh = mesh
	mi.position = Vector3(0.0, 0.5, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = shape.get("color", Color(0.12, 0.12, 0.13))
	mat.metallic = 0.6
	mat.roughness = 0.45
	mi.material_override = mat
	root.add_child(mi)
	return root


# A grip: its height (along up), and its top's middle (where it clamps on), in the model's space.
func _measure_grip(scene: Node3D, up: Vector3, forward: Vector3) -> Dictionary:
	var fwd := (forward - up * forward.dot(up)).normalized()
	var side := up.cross(fwd).normalized()
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	var have := false
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		var xf := _xf_to(scene, mi)
		for p: Vector3 in mi.mesh.get_faces():
			var q := xf * p
			var c := Vector3(q.dot(side), q.dot(up), q.dot(fwd))
			lo = Vector3(minf(lo.x, c.x), minf(lo.y, c.y), minf(lo.z, c.z))
			hi = Vector3(maxf(hi.x, c.x), maxf(hi.y, c.y), maxf(hi.z, c.z))
			have = true
	if not have or hi.y - lo.y <= 0.0:
		return {}
	return {
		"up": up,
		"forward": fwd,
		"side": side,
		"height": hi.y - lo.y,
		"length": hi.z - lo.z,
		"width": hi.x - lo.x,
		"top_point": side * ((lo.x + hi.x) * 0.5) + up * hi.y + fwd * ((lo.z + hi.z) * 0.5),
		"axis": fwd,
		"rear_point": side * ((lo.x + hi.x) * 0.5) + up * ((lo.y + hi.y) * 0.5) + fwd * lo.z,
	}


func _xf_to(root: Node, node: Node) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var n := node
	while n != null and n != root:
		if n is Node3D:
			xf = (n as Node3D).transform * xf
		n = n.get_parent()
	return xf


func _gun_kind(item: ItemData) -> String:
	if item == null:
		return "rifle"
	if item.pellet_count > 1:
		return "shotgun"
	return "rifle" if item.long_gun else "pistol"


# The gun's kind for "fits" and sizes: the profile's "kind", or worked out from the item.
func _kind_of(item: ItemData, profile: Dictionary) -> String:
	var kind := String(profile.get("kind", ""))
	return kind if kind in ["pistol", "shotgun", "rifle"] else _gun_kind(item)


func _length_of(att: String, item: ItemData, profile: Dictionary) -> float:
	var def: Dictionary = ATTACHMENTS[att]
	if def.has("height"):                # grips: their length follows their height
		var m: Dictionary = _models.get(att, {})
		var ratio := float(m.get("length", 1.0)) / maxf(float(m.get("height", 1.0)), 0.000001)
		return _height_of(att, item, profile) * ratio
	var sizes: Dictionary = def.get("length", {})
	var base := float(sizes.get(_kind_of(item, profile), sizes.get("rifle", 0.07)))
	return base * SIZE_MULT * float(profile.get("size", 1.0))


func _height_of(att: String, item: ItemData, profile: Dictionary) -> float:
	var sizes: Dictionary = (ATTACHMENTS[att] as Dictionary).get("height", {})
	var base := float(sizes.get(_kind_of(item, profile), sizes.get("rifle", 0.06)))
	return base * SIZE_MULT * float(profile.get("size", 1.0))


# Model placed in a unit-scale holder whose +Z runs along the barrel, its back end `insert` of its
# length behind the holder's origin (the muzzle).
func _model_xf(m: Dictionary, length_m: float, insert: float) -> Transform3D:
	var k := length_m / maxf(float(m.length), 0.000001)
	var b := _arc(m.axis as Vector3, Vector3.BACK).scaled(Vector3.ONE * k)
	var origin := Vector3(0.0, 0.0, -insert * length_m) - b * (m.rear_point as Vector3)
	return Transform3D(b, origin)


# The turn that takes direction `from` onto `to`.
func _arc(from: Vector3, to: Vector3) -> Basis:
	var f := from.normalized()
	var t := to.normalized()
	var d := f.dot(t)
	if d > 0.99999:
		return Basis.IDENTITY
	if d < -0.99999:
		var side := Vector3.UP if absf(f.y) < 0.9 else Vector3.RIGHT
		return Basis(f.cross(side).normalized(), PI)
	return Basis(f.cross(t).normalized(), acos(clampf(d, -1.0, 1.0)))


func _style(model: Node, game_look: bool) -> void:
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if not game_look or mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var src := mi.get_active_material(i) as BaseMaterial3D
			if src != null and src.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				continue                # see-through parts (the bottle) keep their own material
			var tex: Texture2D = src.albedo_texture if src != null else null
			if tex == null:
				tex = _game_texture(src.resource_name if src != null else "")
			var mat := _retro(tex, src.albedo_color if src != null else Color.WHITE)
			if mat != null:
				mi.set_surface_override_material(i, mat)


# Untextured parts get one of the game's own 64 px textures, picked by the material's name ending
# (the home-made models name them *_metal, *_poly, *_tape), so they look like the rest of the game.
func _game_texture(mat_name: String) -> Texture2D:
	var n := mat_name.to_lower()
	if n.contains("metal"):
		return RetroStyle.texture(RetroStyle.TextureKind.METAL)
	if n.contains("tape"):
		return RetroStyle.texture(RetroStyle.TextureKind.FABRIC)
	if n.contains("poly"):
		return RetroStyle.texture(RetroStyle.TextureKind.NOISE)
	return null


# The game's gun shading (RetroStyle) with the attachment's own texture. RetroStyle.textured_material
# keys its cache by the texture's file, which runtime-loaded textures don't have, so it is built here.
func _retro(tex: Texture2D, tint: Color) -> Material:
	var key := "%d|%s" % [tex.get_instance_id() if tex != null else 0, tint.to_html()]
	if _retro_cache.has(key):
		return _retro_cache[key]
	var shader := RetroStyle.get_surface_shader()
	if shader == null:
		return null
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter(&"albedo_color", tint)
	mat.set_shader_parameter(&"albedo_texture", tex if tex != null else RetroStyle.texture(RetroStyle.TextureKind.FLAT))
	mat.set_shader_parameter(&"uv_tiling", Vector2.ONE)
	mat.set_shader_parameter(&"emission_strength", 0.0)
	mat.set_shader_parameter(&"emission_color", tint)
	mat.set_shader_parameter(&"ambient_floor", 0.18)
	_retro_cache[key] = mat
	return mat


# The attachment lying on the ground: ITEM_WORLD_SCALE x its rifle size, centred.
func _build_world_scene(att: String) -> PackedScene:
	var m: Dictionary = _models.get(att, {})
	if m.is_empty():
		return null
	var root := Node3D.new()
	root.name = "Attachment_" + att
	var holder := Node3D.new()
	holder.name = "Holder"
	var length := _length_of(att, null, {}) * ITEM_WORLD_SCALE
	holder.position = Vector3(0.0, 0.0, -length * 0.5)
	root.add_child(holder)
	var model := (m.scene as Node3D).duplicate() as Node3D
	model.name = "Model"
	model.transform = _model_xf(m, length, 0.0)
	holder.add_child(model)
	_style(model, false)
	_own_all(root, root)
	var packed := PackedScene.new()
	var err := packed.pack(root)
	root.free()
	if err != OK:
		_err("%s: world scene pack failed (%d)" % [att, err])
		return null
	return packed


func _own_all(node: Node, owner_node: Node) -> void:
	for c: Node in node.get_children():
		c.owner = owner_node
		_own_all(c, owner_node)


# ---- FITTING ------------------------------------------------------------------------------------
# Every frame: each player's held gun (other players, third person), and the local player's
# first-person gun views. A gun is refitted only when what it should show changes.

func _tick_visuals(delta: float) -> void:
	if not is_inside_tree():
		return
	_vis_t -= delta
	var rescan := _vis_t <= 0.0
	if rescan:
		_vis_t = 0.5
	if rescan:
		_check_shop()
		_check_combat()
	for node: Node in get_tree().get_nodes_in_group(&"player"):
		if not is_instance_valid(node):
			continue
		_fit_held(node)
		if rescan:
			_fit_stowed(node)
		if bool(node.get(&"is_local")):
			_fit_views(node, rescan)
			_fit_hand(node)


# v0.37.0: the player's skin on the gun (skins.gd). Looked over twice a second; not on Reshape Arms' guns.
func _dress(player: Node, host: Node3D, item: ItemData) -> void:
	if extras != null and not _rs.is_gun(get_tree(), item.id):
		extras.dress(player, host, item, _vis_t == 0.5)


func _refit_all() -> void:
	_vis_t = 0.0
	if not is_inside_tree():
		return
	for node: Node in get_tree().get_nodes_in_group(&"player"):
		var ch: Variant = node.get(&"character")
		if is_instance_valid(ch) and (ch as Object).has_method(&"held_visual"):
			var vis: Variant = (ch as Object).call(&"held_visual")
			if is_instance_valid(vis):
				(vis as Node).set_meta(TRIES_META, 0)
	for list: Variant in _fp_views.values():
		for view: Variant in list:
			if is_instance_valid(view):
				(view as Node).set_meta(TRIES_META, 0)


func _fit_held(player: Node) -> void:
	var ch: Variant = player.get(&"character")
	if not is_instance_valid(ch) or not (ch as Object).has_method(&"held_visual"):
		return
	var vis := (ch as Object).call(&"held_visual") as Node3D
	if vis == null:
		return
	var held: Variant = (ch as Object).get(&"_held_id")
	var gun := StringName(held) if held != null else StringName(player.get(&"held_item_id"))
	var item := ItemDB.get_item(gun)
	if item == null or not item.is_gun():
		return
	_hold_by_grip(vis, gun, item)
	_apply(vis, false, gun, item, _effective_for(player).get(String(gun), {}))
	_dress(player, vis, item)


# Third person: moves the gun in the hand so the hand's grip point (the game's "Grip" marker, which
# the gun hangs on) is on the gun's pistol grip. Only the position changes, never the gun's turn or
# size. The game's own transform is kept, to put back when this is switched off.
func _hold_by_grip(vis: Node3D, gun: StringName, item: ItemData) -> void:
	var placed: Variant = vis.get_meta(HOLD_META) if vis.has_meta(HOLD_META) else null
	if not _hold_on:
		if placed is Array:
			if vis.transform.is_equal_approx(placed[1]):
				vis.transform = placed[0]
			vis.remove_meta(HOLD_META)
		return
	var game_xf := vis.transform
	if placed is Array:
		if vis.transform.is_equal_approx(placed[1]):
			return                      # still where we put it
		game_xf = vis.transform         # the game placed it again (a new stance)
	if not vis.is_inside_tree():
		return
	if not _hold_points.has(String(gun)):
		_hold_points[String(gun)] = _find_hold_point(vis, gun, item)
	var point: Variant = _hold_points[String(gun)]
	if not (point is Vector3):
		return
	var xf := Transform3D(game_xf.basis, -(game_xf.basis * (point as Vector3)))
	vis.set_meta(HOLD_META, [game_xf, xf])
	vis.transform = xf


# Where the hand goes on a held gun, in the gun's own space, or null if it can't be told. The gun's
# underside is followed from the muzzle back: the parts that hang down are the magazine, the pistol
# grip and the stock. The hand takes the rearmost one that isn't the stock (on a pistol: the grip),
# at its upper middle. A long gun with no pistol grip is left as the game holds it.
# (Tried offline on the AR-15 and Colt M4 models: both land on the pistol grip.)
func _find_hold_point(vis: Node3D, gun: StringName, item: ItemData) -> Variant:
	var profile := _profile_of(gun)
	if profile.has("hold_point"):
		return profile.hold_point as Vector3
	if item.tp_hold_offset != Vector3.ZERO or item.hand_offset != Vector3.ZERO:
		return null                     # its maker already placed it in the hand: keep that
	var marker := vis.get_node_or_null(^"Muzzle") as Node3D
	if marker == null:
		marker = vis.find_child("Muzzle", true, false) as Node3D
	if marker == null:
		return null
	var to_vis := vis.global_transform.affine_inverse()
	var m := to_vis * marker.global_position
	var f := (to_vis.basis * (marker.global_transform.basis * Vector3.BACK)).normalized()
	var down := -(Vector3.UP - f * Vector3.UP.dot(f))
	if f.length() < 0.5 or down.length() < 0.5:
		return null
	down = down.normalized()
	var side := f.cross(down).normalized()
	var pts := _gun_points(vis, false, vis)
	if pts.size() < 32:
		return null
	var length := 0.0
	for p: Vector3 in pts:
		length = maxf(length, -(p - m).dot(f))
	if length <= 0.0:
		return null
	const BINS := 48
	var bottom: Array[float] = []
	for i in BINS:
		bottom.append(-INF)
	for p: Vector3 in pts:
		var q := p - m
		var i := clampi(int(-q.dot(f) / length * BINS), 0, BINS - 1)
		bottom[i] = maxf(bottom[i], q.dot(down))
	for i in range(1, BINS):
		if bottom[i] == -INF:
			bottom[i] = bottom[i - 1]
	var first := int(BINS * 0.15)
	var rear: Array[float] = []
	for i in range(first, BINS):
		if bottom[i] != -INF:
			rear.append(bottom[i])
	if rear.size() < 4:
		return null
	rear.sort()
	var base: float = rear[rear.size() / 4]          # the gun's underside (receiver, slide)
	var deep: float = rear[rear.size() - 1]
	if deep - base < length * 0.05:
		return null                     # nothing hangs down: no grip to hold
	var span := deep - base
	# the parts that hang down: low points of the underside that stand out from what is around them
	var peaks: Array[int] = []
	for i in range(first, BINS):
		var left := bottom[i - 1] if i > first else -INF
		var right := bottom[i + 1] if i < BINS - 1 else -INF
		if not (bottom[i] > left and bottom[i] >= right):
			continue
		var lm := bottom[i]
		var j := i - 1
		while j >= first and bottom[j] <= bottom[i]:
			lm = minf(lm, bottom[j])
			j -= 1
		var rm := bottom[i]
		j = i + 1
		while j < BINS and bottom[j] <= bottom[i]:
			rm = minf(rm, bottom[j])
			j += 1
		var stand := bottom[i] - maxf(lm if i > first else -INF, rm if i < BINS - 1 else -INF)
		if stand >= span * 0.2 and bottom[i] - base >= span * 0.25:
			peaks.append(i)
	var pick := -1
	if item.long_gun:
		for i: int in peaks:
			if i < BINS - 2 and i >= int(BINS * 0.35):
				pick = i                    # the rearmost one that isn't the stock: the pistol grip
	elif not peaks.is_empty():
		pick = peaks[peaks.size() - 1]      # a pistol's grip is its rearmost hanging part
	if pick < 0:
		return null
	var h := bottom[pick] - base
	var v0 := first                         # from the dip in front of the grip...
	var v1 := BINS - 1                      # ...to the dip behind it
	for i: int in peaks:
		if i < pick:
			v0 = i
	var low := INF
	for i in range(v0, pick + 1):
		if bottom[i] < low:
			low = bottom[i]
			v0 = i
	for i: int in peaks:
		if i > pick:
			low = INF
			for k in range(pick, i + 1):
				if bottom[k] < low:
					low = bottom[k]
					v1 = k
			break
	v0 = maxi(v0, pick - 2)
	# the middle of the grip's upper part (where the palm goes), from the gun's points there
	var ts: Array[float] = []
	var s_sum := 0.0
	for p: Vector3 in pts:
		var q := p - m
		var d := q.dot(down)
		if d < base + h * 0.2 or d > base + h * 0.6:
			continue
		var i := clampi(int(-q.dot(f) / length * BINS), 0, BINS - 1)
		if i >= v0 and i <= v1:
			ts.append(-q.dot(f))
			s_sum += q.dot(side)
	if ts.size() < 4:
		return null
	ts.sort()
	var t: float = ts[ts.size() / 2]
	var depth := base + h * 0.4
	var point := m - f * t + down * depth + side * (s_sum / ts.size())
	if point.length() > length * HOLD_MAX_SHIFT:
		_log("%s: grip found %.2f m from where the game holds it - left as the game has it" % [gun, point.length()])
		return null
	_log("%s: held by its grip (moved %.3f m)" % [gun, point.length()])
	return point


# Guns on the player's back or hip (the game shows the guns in the bag there).
func _fit_stowed(player: Node) -> void:
	var ch: Variant = player.get(&"character")
	if not is_instance_valid(ch) or not (ch is Node):
		return
	var socket := (ch as Node).get_node_or_null(^"StowSocket")
	if socket == null:
		return
	var mine := _effective_for(player)
	for holder: Node in socket.get_children():
		var name_s := String(holder.name)
		if not name_s.begins_with("Stowed_") or holder.get_child_count() == 0 or _is_ours(holder, socket):
			continue
		var gun := StringName(name_s.substr(7))
		var item := ItemDB.get_item(gun)
		var vis := holder.get_child(0) as Node3D
		if item == null or not item.is_gun() or vis == null:
			continue
		_apply(vis, false, gun, item, mine.get(String(gun), {}))
		_dress(player, vis, item)


# The gun in the first-person hand, for guns the game shows without a gun view of their own.
func _fit_hand(player: Node) -> void:
	var hand: Variant = player.get(&"hand")
	if not is_instance_valid(hand) or not (hand is Node):
		return
	var vis: Variant = (hand as Node).get(&"_visual")
	if not is_instance_valid(vis) or not (vis is Node3D) or not (vis as Node3D).visible:
		return
	var gun := StringName((hand as Node).get(&"current_id"))
	var item := ItemDB.get_item(gun)
	if item == null or not item.is_gun():
		return
	_apply(vis as Node3D, false, gun, item, _effective_for(player).get(String(gun), {}))
	_dress(player, vis as Node3D, item)


func _fit_views(player: Node, rescan: bool) -> void:
	var key := player.get_instance_id()
	if rescan or not _fp_views.has(key):
		var views: Array = []
		if player.has_method(&"_fp_guns"):
			for view: Variant in player.call(&"_fp_guns"):   # the game's views and mod guns' views
				if is_instance_valid(view) and not views.has(view):
					views.append(view)
		var cam: Variant = player.get(&"camera")
		if is_instance_valid(cam):
			for node: Node in (cam as Node).get_children():
				if node is PistolViewmodel and not views.has(node):
					views.append(node)
		_fp_views = {key: views}
	var mine := _effective_for(player)
	for view: Variant in _fp_views.get(key, []):
		if not is_instance_valid(view):
			continue
		var gun := StringName((view as Object).call(&"_weapon_id"))
		var item := ItemDB.get_item(gun)
		if item == null or not item.is_gun():
			continue
		if gun == &"rifle" and view == player.get(&"rifle_view"):
			_rifle_clips(view as Node3D)
		elif gun == &"shotgun":
			_shotgun_clips(view as Node3D)
		_apply(view as Node3D, true, gun, item, mine.get(String(gun), {}))
		_dress(player, view as Node3D, item)


# v0.26.0: the game's own Rifle gets its own reload and draw too (guns/rifle/rifle_clips.json), in this
# player's view of it only. Once per view, and not in the middle of a reload, draw or shot.
const RIFLE_CLIPS_META := &"ga_rifle_clips"

func _rifle_clips(view: Node3D) -> void:
	if view.has_meta(RIFLE_CLIPS_META) or bool(view.get(&"_busy")):
		return
	view.set_meta(RIFLE_CLIPS_META, true)
	var path := String(get_script().resource_path).get_base_dir().path_join("guns/rifle/rifle_clips.json")
	OwnClips.install(view, path, "Rifle", null, _log, _err)


# v0.30.0: the game's own Shotgun, only while a shell holder or a drum is on it (guns/shotgun/shotgun_clips_<attachment>.json).
func _shotgun_clips(view: Node3D) -> void:
	if view.has_meta(RIFLE_CLIPS_META) or bool(view.get(&"_busy")):
		return
	view.set_meta(RIFLE_CLIPS_META, true)
	OwnClips.install_by_mag(view, String(get_script().resource_path).get_base_dir().path_join("guns/shotgun/shotgun_clips.json"), "Shotgun", _log, _err)


func _signature(gun: StringName, row: Dictionary) -> String:
	var parts: Array[String] = [String(gun)]
	for slot: String in SLOTS:
		parts.append("%s=%s" % [slot, String(row.get(slot, ""))])
	return "|".join(parts)


func _apply(host: Node3D, fp: bool, gun: StringName, item: ItemData, row: Dictionary) -> void:
	var shown_parts: Array = _profile_of(gun).get("builtin_shown", [])
	if not shown_parts.is_empty():      # v0.17: built-in parts that are drawn (the LMG's heavy stock)
		row = row.duplicate()
		var parts: Dictionary = _profile_of(gun).get("builtin", {})
		for slot: Variant in shown_parts:
			if parts.has(slot):
				row[String(slot)] = String(parts[slot])
	var sig := _signature(gun, row)
	if String(host.get_meta(FIT_META, "")) == sig:
		var whole := true
		for n: Variant in host.get_meta(NODES_META, []):
			if not is_instance_valid(n) or not (n as Node).is_inside_tree():
				whole = false               # the game rebuilt part of the gun: fit again
				break
		if whole:
			return
		host.remove_meta(FIT_META)
	var tries := int(host.get_meta(TRIES_META, 0))
	if tries >= 3:
		return
	_clear(host)
	var ok := true
	var att := String(row.get("muzzle", ""))
	var builtin: Dictionary = _profile_of(gun).get("builtin", {})
	if builtin.has("muzzle"):
		_quiet_builtin(host, fp, String(builtin["muzzle"]))   # the gun's own part, no model
	elif att != "":
		ok = _fit_muzzle(host, fp, gun, item, att)
	var grip := String(row.get("grip", ""))
	if grip != "" and not builtin.has("grip") and _models.has(grip):
		if not _fit_grip(host, fp, gun, item, grip):
			ok = false
			att = grip
	var mag := String(row.get("magazine", ""))
	if mag != "" and not builtin.has("magazine") and ATTACHMENTS.has(mag):
		if not _fit_mag(host, fp, gun, item, mag):
			ok = false
			att = mag
	var laser := String(row.get("laser", ""))
	if laser != "" and not builtin.has("laser") and _models.has(laser):
		if not _fit_laser(host, fp, gun, item, laser):
			ok = false
			att = laser
	var stock := String(row.get("stock", ""))
	var shown: Array = _profile_of(gun).get("builtin_shown", [])
	if stock != "" and (not builtin.has("stock") or shown.has("stock")) and _models.has(stock):
		if not _fit_stock(host, fp, gun, item, stock):
			ok = false
			att = stock
	var optic := String(row.get("optic", ""))
	if optic != "" and not builtin.has("optic") and _models.has(optic):
		if not _fit_optic(host, fp, gun, item, optic):
			ok = false
			att = optic
	if ok:
		host.set_meta(FIT_META, sig)
		host.set_meta(TRIES_META, 0)
	else:
		host.set_meta(TRIES_META, tries + 1)
		if tries + 1 >= 3:
			_err("could not fit the %s to the %s (%s) - see the lines above" % [att, gun, "first person" if fp else "in the hand"])


func _clear(host: Node) -> void:
	for n: Variant in host.get_meta(NODES_META, []):
		if is_instance_valid(n):
			(n as Node).queue_free()
	for n: Variant in host.get_meta(HIDDEN_META, []):
		if is_instance_valid(n):
			var keep := Callable(self, &"_keep_hidden").bind(n, host)
			if (n as Node3D).visibility_changed.is_connected(keep):
				(n as Node3D).visibility_changed.disconnect(keep)
			(n as Node3D).visible = true
	var flash: Variant = host.get_meta(FLASH_META) if host.has_meta(FLASH_META) else null   # (a null default errors)
	if flash != null and "_flash" in host and host.get(&"_flash") == flash:
		host.set(&"_flash", null)       # the game makes its own again at the next shot
	var smoke: Array = host.get_meta(SMOKE_META, [])
	if smoke.size() == 2 and is_instance_valid(smoke[0]):
		(smoke[0] as Node3D).position = smoke[1]
	var pairs: Array = host.get_meta(MESH_META, [])
	for i in range(pairs.size() - 1, -1, -1):       # last cut first: a mesh can be cut twice (magazine, stock)
		var pair: Variant = pairs[i]
		if pair is Array and (pair as Array).size() == 2 and is_instance_valid(pair[0]):
			(pair[0] as MeshInstance3D).mesh = pair[1] as Mesh    # the gun's own magazine / stock back
	for key: StringName in [FIT_META, NODES_META, HIDDEN_META, FLASH_META, SMOKE_META, MAG_META, MESH_META, LASER_META, OPTIC_META]:
		if host.has_meta(key):
			host.remove_meta(key)


func _profile_of(gun: StringName) -> Dictionary:
	return _profiles.get(String(gun), {})


# Where the muzzle is: {parent, origin, axis} with origin and axis in the parent's space.
func _mount(host: Node3D, fp: bool, profile: Dictionary) -> Dictionary:
	if profile.has("muzzle_point"):
		var model_name := String(profile.get("fp_model" if fp else "held_model", ""))
		var model: Node3D = host.find_child(model_name, true, false) as Node3D if model_name != "" else null
		if model != null:
			return {"parent": model, "origin": profile.muzzle_point, "axis": profile.get("muzzle_axis", Vector3.FORWARD), "model": model}
	var marker: Node3D = null
	if fp and host.has_method(&"_muzzle"):
		marker = host.call(&"_muzzle") as Node3D
	if marker == null:
		marker = host.get_node_or_null(^"Muzzle") as Node3D
	if marker == null:
		marker = host.find_child("Muzzle", true, false) as Node3D
	if marker == null:
		return {}
	# The game's guns: barrel along -Z of the marker in first person, +Z in the hand (MuzzleFlash.attach).
	var axis := _fp_axis(host, marker) if fp else Vector3.BACK
	return {"parent": marker, "origin": Vector3.ZERO, "axis": axis, "model": null}


func _fit_muzzle(host: Node3D, fp: bool, gun: StringName, item: ItemData, att: String) -> bool:
	var m: Dictionary = _models.get(att, {})
	if m.is_empty():
		return false
	var def: Dictionary = ATTACHMENTS[att]
	var profile := _profile_of(gun)
	var mount := _mount(host, fp, profile)
	if mount.is_empty():
		if not _muzzle_ok.has(gun) or bool(_muzzle_ok[gun]):
			_err("%s: no muzzle found on the %s: no muzzle devices for it from now on" % [gun, "first-person view" if fp else "held gun"])
		_muzzle_ok[gun] = false         # v0.21: not offered again this session
		return false
	var parent: Node3D = mount.parent
	if not parent.is_inside_tree():
		return false
	if mount.model == null:
		mount.origin = _barrel_end(host, fp, gun, parent, mount.axis as Vector3)
	var length := _length_of(att, item, profile)
	# the share that sits over the barrel: bigger attachments don't reach further back onto the gun
	var insert := float(def.get("insert", 0.0)) / maxf(SIZE_MULT, 1.0)
	var holder := _holder(parent, mount.origin as Vector3, mount.axis as Vector3)
	holder.name = "GAMuzzle"
	var tip := Node3D.new()
	tip.name = "Tip"
	# v0.16.1: a gun with its own build of this attachment (the Sawn-Off's twin barrels: one device
	# on each barrel, made to the barrels' size in the gun model's own space) uses that model as it is
	var own: Dictionary = (profile.get("muzzle_models", {}) as Dictionary).get(att, {})
	var model: Node3D = null
	if not own.is_empty():
		var scene := _own_muzzle(String(own.get("model", "")))
		if scene != null:
			model = scene.duplicate() as Node3D
			model.transform = holder.transform.affine_inverse()        # the parent's (gun model's) space
			tip.position = holder.transform.affine_inverse() * (own.get("tip", Vector3.ZERO) as Vector3)
	if model == null:
		model = (m.scene as Node3D).duplicate() as Node3D
		model.transform = _model_xf(m, length, insert)
		tip.position = Vector3(0.0, 0.0, length * (1.0 - insert))
	model.name = "Model"
	holder.add_child(model)
	_style(model, GAME_LOOK and bool(profile.get("game_look", true)))
	holder.add_child(tip)
	parent.add_child(holder)
	_own(host, holder)
	# built-in parts the attachment replaces (the AR-15's suppressor)
	var hidden: Array = []
	var hide_root: Variant = mount.get("model")
	var hide: Array = (profile.get("hide", {}) as Dictionary).get("muzzle", [])
	if hide_root is Node and not hide.is_empty():
		for node: Node in (hide_root as Node).find_children("*", "Node3D", true, false):
			var part := String(node.name).to_lower()
			for word: Variant in hide:
				if part.contains(String(word).to_lower()) and (node as Node3D).visible:
					(node as Node3D).visible = false
					hidden.append(node)
					break
	_set_hidden(host, hidden)
	# the game's muzzle flash and smoke, moved to the front of the attachment
	if "_flash" in host and _flash_ext != null:
		var old: Variant = host.get(&"_flash")
		if is_instance_valid(old):
			(old as Node).queue_free()
		var flash := _flash_ext.new() as Node3D
		if flash != null:
			flash.name = "MuzzleFlash"
			var size: Variant = host.get(&"flash_scale")
			flash.set(&"size", float(size) if size != null else 1.0)
			flash.set(&"strength", float((def.get("stats", {}) as Dictionary).get("flash", 1.0)))
			tip.add_child(flash)
			host.set(&"_flash", flash)
			host.set_meta(FLASH_META, flash)
	var smoke: Variant = host.get(&"_smoke") if "_smoke" in host else null
	if is_instance_valid(smoke) and smoke is Node3D and (smoke as Node3D).get_parent() is Node3D:
		var s := smoke as Node3D
		host.set_meta(SMOKE_META, [s, s.position])
		s.position = (s.get_parent() as Node3D).to_local(tip.global_position)
	return true


# v0.33.0: the marker the game's guns have for the flash can be a little way in front of the barrel, and a muzzle
# device put there floats. Where the barrel really ends, on the marker's line (in its space); the marker itself if
# the gun's shape can't be read or the two are far apart. Measured once per gun and view.
const BARREL_GAP_MAX := 0.12              # metres
const BARREL_WIDE := 0.03
var _barrel_ends := {}

func _barrel_end(host: Node3D, fp: bool, gun: StringName, marker: Node3D, axis: Vector3) -> Vector3:
	var key := "%s|%s" % [gun, "fp" if fp else "held"]
	if _barrel_ends.has(key):
		return _barrel_ends[key]
	var space := marker.get_parent() as Node3D
	if space == null or not space.is_inside_tree():
		return Vector3.ZERO
	var inv := marker.transform.affine_inverse()
	var gs := marker.global_transform.basis.get_scale()
	var sc := maxf((absf(gs.x) + absf(gs.y) + absf(gs.z)) / 3.0, 0.000001)
	var a := axis.normalized()
	var front := -INF
	for p: Vector3 in _gun_points(host, fp, space):
		var q := inv * p
		var along := q.dot(a)
		if (q - a * along).length() * sc <= BARREL_WIDE:
			front = maxf(front, along)
	var gap := -front * sc
	var out := Vector3.ZERO
	if gap > 0.001 and gap <= BARREL_GAP_MAX:
		out = a * front
		_log("%s: muzzle devices sit on the end of the barrel, %.0f mm behind the game's marker (%s)" % [gun, gap * 1000.0, "first person" if fp else "held"])
	_barrel_ends[key] = out
	return out


# A gun's own build of a muzzle device (profile "muzzle_models"), loaded once.
func _own_muzzle(rel: String) -> Node3D:
	if rel == "":
		return null
	if not _own_muzzles.has(rel):
		_own_muzzles[rel] = _load_glb(rel)
	return _own_muzzles[rel] as Node3D


# A gun whose own model has the attachment (the AR-15's suppressor): only its flash changes.
func _quiet_builtin(host: Node3D, fp: bool, att: String) -> void:
	var strength := float(((ATTACHMENTS.get(att, {}) as Dictionary).get("stats", {}) as Dictionary).get("flash", 1.0))
	if strength >= 0.99 or _flash_ext == null or not ("_flash" in host):
		return
	var marker: Node3D = null
	if fp and host.has_method(&"_muzzle"):
		marker = host.call(&"_muzzle") as Node3D
	if marker == null:
		marker = host.get_node_or_null(^"Muzzle") as Node3D
	if marker == null or not marker.is_inside_tree():
		return
	var old: Variant = host.get(&"_flash")
	if is_instance_valid(old):
		(old as Node).queue_free()
	var flash := _flash_ext.new() as Node3D
	if flash == null:
		return
	flash.name = "MuzzleFlash"
	var size: Variant = host.get(&"flash_scale")
	flash.set(&"size", float(size) if size != null else 1.0)
	flash.set(&"strength", strength)
	if fp:
		flash.rotation = Vector3(0.0, PI, 0.0)  # first-person barrels run along the marker's -Z
	marker.add_child(flash)
	host.set(&"_flash", flash)
	host.set_meta(FLASH_META, flash)
	_own(host, flash)


# Remembers a node this mod added to a gun (freed when the gun is refitted).
func _own(host: Node, node: Node) -> void:
	node.set_meta(&"ga_part", true)
	var nodes: Array = host.get_meta(NODES_META, [])
	nodes.append(node)
	host.set_meta(NODES_META, nodes)


func _fit_grip(host: Node3D, fp: bool, gun: StringName, item: ItemData, att: String) -> bool:
	var m: Dictionary = _models.get(att, {})
	if m.is_empty():
		return true
	var profile := _profile_of(gun)
	var height := _height_of(att, item, profile)
	var k0 := height / maxf(float(m.height), 0.000001)
	var size := Vector3(float(m.get("width", 0.0)) * k0, height, float(m.get("length", 0.0)) * k0)
	var spot := _grip_mount(host, fp, gun, profile, att, size)
	if spot.is_empty():
		_err("%s: no place for a grip found on the %s" % [gun, "first-person view" if fp else "held gun"])
		return false
	var parent: Node3D = spot.parent
	if not parent.is_inside_tree():
		return false
	var holder := _holder(parent, spot.origin as Vector3, spot.forward as Vector3, spot.up as Vector3)
	holder.name = "GAGrip"
	var model := (m.scene as Node3D).duplicate() as Node3D
	model.name = "Model"
	var k := height / maxf(float(m.height), 0.000001)
	var turn := Basis(m.side as Vector3, m.up as Vector3, m.forward as Vector3).transposed()
	var b := turn.scaled(Vector3.ONE * k)
	model.transform = Transform3D(b, Vector3(0.0, height * 0.03, 0.0) - b * (m.top_point as Vector3))
	holder.add_child(model)
	_style(model, GAME_LOOK and bool(profile.get("game_look", true)))
	parent.add_child(holder)
	_own(host, holder)
	if (ATTACHMENTS[att] as Dictionary).has("braced"):
		host.set_meta(BIPOD_META, Bipod.new(model))
	if profile.has("grip_hide"):
		_hide_named(host, parent, profile.grip_hide as Array)
	return true


# Where a grip goes: {parent, origin, forward, up} in the parent's space. A profile can give it in
# its model's units ("grip_point", "grip_up"); otherwise it is found from the gun's own shape: under
# the barrel, GRIP_AT of the gun's length behind the muzzle, on the bottom of what is there.
func _grip_mount(host: Node3D, fp: bool, gun: StringName, profile: Dictionary, att: String = "", size: Vector3 = Vector3.ZERO) -> Dictionary:
	if profile.has("grip_point"):
		var model_name := String(profile.get("fp_model" if fp else "held_model", ""))
		var model: Node3D = host.find_child(model_name, true, false) as Node3D if model_name != "" else null
		if model == null:
			return {}
		return {"parent": model, "origin": profile.grip_point, "forward": profile.get("muzzle_axis", Vector3.FORWARD),
			"up": profile.get("grip_up", Vector3.UP)}
	var marker: Node3D = null
	if fp and host.has_method(&"_muzzle"):
		marker = host.call(&"_muzzle") as Node3D
	if marker == null:
		marker = host.get_node_or_null(^"Muzzle") as Node3D
	if marker == null:
		marker = host.find_child("Muzzle", true, false) as Node3D
	if marker == null or not (marker.get_parent() is Node3D):
		return {}
	var parent := marker.get_parent() as Node3D
	var key := "%s|%s" % [gun, "fp" if fp else "held"]
	if not _grip_spots.has(key):
		var spot := _find_grip_spot(host, fp, marker, parent)
		if spot.is_empty():
			return {}
		_grip_spots[key] = spot
	var found: Dictionary = _grip_spots[key]
	if att != "" and size.y > 0.0:
		var key2 := "%s|%s|%.4f" % [key, att, size.y]
		if not _grip_spots.has(key2):
			var it := ItemDB.get_item(gun)
			var tilt := GRIP_TILT_SHOTGUN and it != null and _kind_of(it, profile) == "shotgun"
			# v0.34.0: a pistol's too (only corners were looked at, so the hand stop went inside the gun)
			var short := it != null and _kind_of(it, profile) == "pistol"
			var flush := (bool(profile.get("grip_flush", false)) or short) and not tilt
			var tris := _gun_points(host, fp, parent, true) if tilt or flush else PackedVector3Array()
			_grip_spots[key2] = _clear_grip_spot(found, size, tris, flush) if not short else _pistol_grip_spot(found, size, tris)
			if tilt and not _hmu_ok.has("grip tilt " + key2):
				_hmu_ok["grip tilt " + key2] = true
				var fw: Vector3 = (_grip_spots[key2] as Dictionary).forward
				var deg := rad_to_deg(fw.angle_to(found.forward as Vector3))
				_log("%s: %s %s (%s)" % [gun, att, "follows the underside's slope, %.1f deg" % deg if deg > 0.1
					else "stays on the barrel line (the underside there is level or not straight)", "first person" if fp else "held"])
		found = _grip_spots[key2]
	return {"parent": parent, "origin": found.origin, "forward": found.forward, "up": found.up}


func _find_grip_spot(host: Node3D, fp: bool, marker: Node3D, parent: Node3D) -> Dictionary:
	var m := marker.position
	var f: Vector3 = (marker.basis * (_fp_axis(host, marker) if fp else Vector3.BACK)).normalized()
	var pts := _gun_points(host, fp, parent)
	if pts.size() < 8:
		return {}
	var length := 0.0
	for p: Vector3 in pts:
		length = maxf(length, -(p - m).dot(f))
	if length <= 0.0:
		return {}
	var down := Vector3.ZERO
	if fp:
		# the side the magazine and pistol grip hang down on: the furthest from the barrel line
		var best := -1.0
		for axis: Vector3 in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
			var e := axis - f * axis.dot(f)
			if e.length() < 0.5:
				continue
			e = e.normalized()
			for sgn: float in [1.0, -1.0]:
				var reach := 0.0
				for p: Vector3 in pts:
					reach = maxf(reach, (p - m).dot(e * sgn))
				if reach > best:
					best = reach
					down = e * sgn
	else:
		down = -(Vector3.UP - f * Vector3.UP.dot(f)).normalized()
	if down == Vector3.ZERO:
		return {}
	var t0 := -(GRIP_AT + 0.07) * length
	var t1 := -(GRIP_AT - 0.07) * length
	var bottom := -INF
	for p: Vector3 in pts:
		var t := (p - m).dot(f)
		if t >= t0 and t <= t1:
			bottom = maxf(bottom, (p - m).dot(down))
	if bottom == -INF:
		bottom = length * 0.04
	return {"origin": m + f * (-GRIP_AT * length) + down * bottom, "forward": f, "up": -down,
		"m": m, "down": down, "length": length, "bottom": bottom, "pts": pts}


# A grip (size: width, height, length) clamps on where nothing of the gun (a magazine, a trigger
# guard, a pump) hangs lower than the barrel's underside along the grip's whole top. The spot is
# moved along the barrel, a little at a time (forward first), until that is so. {origin, forward, up}.
func _clear_grip_spot(spot: Dictionary, size: Vector3, tris: PackedVector3Array = PackedVector3Array(), flush := false) -> Dictionary:
	var out := {"origin": spot.origin, "forward": spot.forward, "up": spot.up}
	var pts: PackedVector3Array = spot.get("pts", PackedVector3Array())
	if pts.is_empty() or size.z <= 0.0:
		return out
	var m: Vector3 = spot.m
	var f: Vector3 = spot.forward
	var down: Vector3 = spot.down
	var length := float(spot.length)
	var base := float(spot.bottom)
	var side := f.cross(down).normalized()
	var half_l := size.z * 0.5 * 1.05
	var half_w := maxf(size.x * 0.5, size.y * 0.1)
	var tol := size.y * 0.12
	# the gun's points beside the grip's top, as (distance behind the muzzle, depth below it)
	var near := PackedVector2Array()
	var stride := maxi(1, pts.size() / 8000)
	for i in range(0, pts.size(), stride):
		var q := pts[i] - m
		if absf(q.dot(side)) <= half_w:
			near.append(Vector2(-q.dot(f), q.dot(down)))
	var offsets: Array[float] = [0.0]
	for i in range(1, 16):
		offsets.append(0.02 * i)        # towards the muzzle
		offsets.append(-0.02 * i)       # towards the stock
	var fallback := {}
	for off: float in offsets:
		var c := (GRIP_AT - off) * length
		if c - half_l < 0.0 or c + half_l > length:
			continue                    # would stick out past the muzzle or the gun's back
		var low := -INF
		for v: Vector2 in near:
			if absf(v.x - c) <= half_l:
				low = maxf(low, v.y)
		if low == -INF or low > base + tol:
			continue
		out["origin"] = m - f * c + down * low
		if flush and not tris.is_empty():
			# v0.17 (LMG): only where the underside is flat along the grip's whole top, so the grip sits
			# flush under it (not hung lower by something it only half covers, like a folded bipod)
			var at := _flat_underside(tris, m, f, down, half_w, c, half_l, low, size.y)
			if at == -INF:
				if fallback.is_empty():
					fallback = out.duplicate()
				continue
			out["origin"] = m - f * c + down * at
			return out
		if not tris.is_empty():
			# v0.16.1: shotguns' forends slope a little up towards the muzzle; the grip's top follows
			# that slope (flush along its whole length) instead of the barrel line
			var line := _underside_line(tris, m, f, down, half_w, near, c, half_l, tol)
			if not line.is_empty():
				var b := float(line.b)
				var fwd := (f - down * b).normalized()
				var up := -down - fwd * (-down).dot(fwd)
				out["origin"] = m - f * c + down * (float(line.a) + b * c)
				out["forward"] = fwd
				out["up"] = up.normalized()
		return out
	if not fallback.is_empty():
		return fallback
	return out


# The gun's underside under a grip as a straight line, depth = a + b * (distance behind the muzzle),
# touching its lowest points: {a, b}, or {} if it is level (under 0.5 degrees), too steep (over
# GRIP_TILT_MAX_DEG) or not straight enough there (a step, a trigger guard) to follow. The underside is
# cut from the gun's triangles (tris, corners in threes) at UNDERSIDE_CUTS places along the grip's top,
# since a long forend or barrel has corners only at its ends.
func _underside_line(tris: PackedVector3Array, m: Vector3, f: Vector3, down: Vector3, half_w: float,
		near: PackedVector2Array, c: float, half_l: float, tol: float) -> Dictionary:
	var cut := _underside_cuts(tris, m, f, down, half_w, c, half_l)
	var xs: Array[float] = cut[0]
	var lows: Array[float] = cut[1]
	var cuts := xs.size()
	var fx: Array[float] = []
	var fy: Array[float] = []
	for i in cuts:
		if lows[i] > -INF:
			fx.append(xs[i])
			fy.append(lows[i])
	if fx.size() < int(cuts * 0.75):
		return {}
	var mx := 0.0
	var my := 0.0
	for i in fx.size():
		mx += fx[i]
		my += fy[i]
	mx /= fx.size()
	my /= fx.size()
	var sxx := 0.0
	var sxy := 0.0
	for i in fx.size():
		sxx += (fx[i] - mx) * (fx[i] - mx)
		sxy += (fx[i] - mx) * (fy[i] - my)
	if sxx <= 0.0:
		return {}
	var b := sxy / sxx
	var deg := rad_to_deg(atan(absf(b)))
	if deg < 0.5 or deg > GRIP_TILT_MAX_DEG:
		return {}
	for i in fx.size():
		if absf(fy[i] - (my + b * (fx[i] - mx))) > tol * 0.5:
			return {}
	# the line touches the lowest point (cuts and corners), so nothing of the gun pokes through the grip
	var a := -INF
	for i in fx.size():
		a = maxf(a, fy[i] - b * fx[i])
	for v: Vector2 in near:
		if absf(v.x - c) <= half_l:
			a = maxf(a, v.y - b * v.x)
	return {"a": a, "b": b} if a > -INF else {}


# v0.17: the depth a grip's top goes at to sit flush under the gun, or -INF if the underside isn't flat
# there (cut depths spread over more than 4% of the grip's height, a cut missing, or a corner hanging
# lower). `low`: the lowest of the gun's corners over the grip's top.
# v0.34.0: on a pistol: under the front of the frame, where it is about flat (the teeth of a rail are).
func _pistol_grip_spot(spot: Dictionary, size: Vector3, tris: PackedVector3Array) -> Dictionary:
	var m: Vector3 = spot.m
	var f: Vector3 = spot.forward
	var down: Vector3 = spot.down
	var length := float(spot.length)
	var half_l := size.z * 0.525
	for i in 41:
		var c := (GRIP_AT + 0.01 * (ceilf(i * 0.5) * (1.0 if i % 2 == 1 else -1.0))) * length
		if c - half_l < length * 0.08 or c + half_l > length * 0.55:
			continue
		var lo := INF
		var hi := -INF
		for v: float in _underside_cuts(tris, m, f, down, size.x * 0.5, c, half_l)[1]:
			lo = minf(lo, v)
			hi = maxf(hi, v)
		if lo > -INF and hi - lo <= size.y * 0.3:
			return {"origin": m - f * c + down * hi, "forward": f, "up": -down}
	return _clear_grip_spot(spot, size)


func _flat_underside(tris: PackedVector3Array, m: Vector3, f: Vector3, down: Vector3, half_w: float,
		c: float, half_l: float, low: float, height: float) -> float:
	var cut := _underside_cuts(tris, m, f, down, half_w, c, half_l)
	var lows: Array[float] = cut[1]
	var lo := INF
	var hi := -INF
	for v: float in lows:
		if v == -INF:
			return -INF
		lo = minf(lo, v)
		hi = maxf(hi, v)
	var flat := height * 0.04
	if hi - lo > flat or low - hi > flat:
		return -INF
	return maxf(hi, low)


# The gun's underside cut at UNDERSIDE_CUTS places along a grip's top (centre c, half-length half_l,
# distances behind the muzzle): [xs, lows], lows -INF where nothing of the gun is cut there.
func _underside_cuts(tris: PackedVector3Array, m: Vector3, f: Vector3, down: Vector3, half_w: float,
		c: float, half_l: float) -> Array:
	var side := f.cross(down).normalized()
	var cuts := UNDERSIDE_CUTS
	var xs: Array[float] = []
	var lows: Array[float] = []
	for i in cuts:
		xs.append(c - half_l + (float(i) + 0.5) / cuts * 2.0 * half_l)
		lows.append(-INF)
	for t in range(0, tris.size() - 2, 3):
		var p := [tris[t] - m, tris[t + 1] - m, tris[t + 2] - m]
		var x := [-(p[0] as Vector3).dot(f), -(p[1] as Vector3).dot(f), -(p[2] as Vector3).dot(f)]
		var x_lo := minf(minf(x[0], x[1]), x[2])
		var x_hi := maxf(maxf(x[0], x[1]), x[2])
		if x_hi < c - half_l or x_lo > c + half_l:
			continue
		var s_lo := INF
		var s_hi := -INF
		for k in 3:
			var sv := (p[k] as Vector3).dot(side)
			s_lo = minf(s_lo, sv)
			s_hi = maxf(s_hi, sv)
		if s_hi < -half_w or s_lo > half_w:
			continue
		for i in cuts:
			var xc := xs[i]
			if xc < x_lo or xc > x_hi:
				continue
			# where the cut crosses the triangle: a segment between two of its edges
			var ends: Array[Vector2] = []    # (side, depth)
			for k in 3:
				var xa: float = x[k]
				var xb: float = x[(k + 1) % 3]
				if (xa - xc) * (xb - xc) > 0.0 or is_equal_approx(xa, xb):
					continue
				var q: Vector3 = (p[k] as Vector3).lerp(p[(k + 1) % 3], (xc - xa) / (xb - xa))
				ends.append(Vector2(q.dot(side), q.dot(down)))
			if ends.size() < 2:
				continue
			var e0 := ends[0]
			var e1 := ends[1]
			# the part of it within the grip's width; it is straight, so its lowest point is an end
			var lo_s := maxf(minf(e0.x, e1.x), -half_w)
			var hi_s := minf(maxf(e0.x, e1.x), half_w)
			if lo_s > hi_s:
				continue
			for sv: float in [lo_s, hi_s]:
				var w := 0.0 if is_equal_approx(e0.x, e1.x) else (sv - e0.x) / (e1.x - e0.x)
				lows[i] = maxf(lows[i], lerpf(e0.y, e1.y, clampf(w, 0.0, 1.0)))
	return [xs, lows]


# The gun's points (no arms, nothing this mod added) in `parent`'s space. Rest pose for skinned
# first-person guns (the space of the gun bone the muzzle hangs on).
func _gun_points(host: Node3D, fp: bool, parent: Node3D, whole_tris: bool = false) -> PackedVector3Array:
	var out := PackedVector3Array()
	var root: Node = host
	var bone := -1
	var bone_name := ""
	if fp:
		var model := host.get(&"_model") as Node3D
		if model != null:
			root = model
		if parent is BoneAttachment3D:
			bone_name = String((parent as BoneAttachment3D).bone_name)
			var skel: Skeleton3D = host.call(&"gun_skeleton") as Skeleton3D if host.has_method(&"gun_skeleton") else null
			if skel != null:
				bone = skel.find_bone(bone_name)
	var inv := parent.global_transform.affine_inverse()
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null or not mi.visible or _is_ours(mi, host):
			continue
		if fp and String(mi.name).to_lower().contains("arm") or String(mi.name).begins_with("Bow_"):
			continue                    # (v0.38.0: a bow reaches further out than the grip hangs down)
		var xf := inv * mi.global_transform
		if mi.skin != null:
			var found := false
			for i in mi.skin.get_bind_count():
				if (bone >= 0 and mi.skin.get_bind_bone(i) == bone) or String(mi.skin.get_bind_name(i)) == bone_name:
					xf = mi.skin.get_bind_pose(i)
					found = true
					break
			if not found:
				continue
		var faces := mi.mesh.get_faces()
		var step := 1 if whole_tris else maxi(1, faces.size() / 30000)   # whole_tris: every corner, in threes
		for i in range(0, faces.size(), step):
			out.append(xf * faces[i])
	return out


func _is_ours(node: Node, host: Node) -> bool:
	var n := node
	while n != null and n != host:
		if n.has_meta(&"ga_part") or n.is_queued_for_deletion():
			return true
		n = n.get_parent()
	return false


# A unit-scale node at `origin` in `parent`, its +Z along `axis` and its +Y as close to the parent's
# up as possible.
func _holder(parent: Node3D, origin: Vector3, axis: Vector3, want_up: Vector3 = Vector3.UP) -> Node3D:
	var z := axis.normalized()
	var up := want_up - z * want_up.dot(z)
	if up.length() < 0.001:
		up = Vector3.BACK - z * Vector3.BACK.dot(z)
	var y := up.normalized()
	var x := y.cross(z).normalized()
	var sc := parent.global_transform.basis.get_scale()
	var s := maxf((absf(sc.x) + absf(sc.y) + absf(sc.z)) / 3.0, 0.000001)
	var holder := Node3D.new()
	holder.transform = Transform3D(Basis(x, y, z).scaled(Vector3.ONE / s), origin)
	return holder


# First person: the barrel's direction in the muzzle marker's space. The game's views mount the
# marker on the gun bone, so the gun's longest side in that bone's space is the barrel (measured
# once per view). Falls back to the marker's -Z, which the game's flash uses.
func _fp_axis(view: Node3D, marker: Node3D) -> Vector3:
	var fallback := Vector3.FORWARD
	if view.has_meta(AXIS_META):
		return view.get_meta(AXIS_META)
	var axis := fallback
	var mount := marker.get_parent() as BoneAttachment3D
	var skel: Skeleton3D = view.call(&"gun_skeleton") as Skeleton3D if view.has_method(&"gun_skeleton") else null
	var model := view.get(&"_model") as Node3D
	if mount != null and skel != null and model != null:
		var bone_name := String(mount.bone_name)
		var bone := skel.find_bone(bone_name)
		if bone >= 0:
			var bone_inv := (skel.global_transform * skel.get_bone_global_pose(bone)).affine_inverse()
			var box := AABB()
			var have := false
			for node: Node in model.find_children("*", "MeshInstance3D", true, false):
				var mi := node as MeshInstance3D
				if mi.mesh == null or String(mi.name).to_lower().contains("arm"):
					continue
				var to_bone := Transform3D.IDENTITY
				var found := false
				if mi.skin != null:
					for i in mi.skin.get_bind_count():
						if mi.skin.get_bind_bone(i) == bone or String(mi.skin.get_bind_name(i)) == bone_name:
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
			if have:
				var i := box.get_longest_axis_index()
				var dir := Vector3.ZERO
				dir[i] = 1.0 if marker.position[i] >= box.get_center()[i] else -1.0
				var measured := (marker.transform.basis.inverse() * dir).normalized()
				if measured.angle_to(fallback) <= deg_to_rad(25.0):
					axis = measured
	view.set_meta(AXIS_META, axis)
	return axis


# ---- MENU ------------------------------------------------------------------------------------------

func _toggle_menu() -> bool:
	if _window != null and is_instance_valid(_window) and bool(_window.get(&"is_open")):
		_window.call(&"close")
		return true
	if not UIManager.gameplay_has_focus():
		return false
	var p := _local_player()
	if p == null:
		return false
	var gun := _drawn_gun(p)
	if gun == null:
		if not _ensure_window():         # v0.37.0: no gun in hand: the upgrade path
			return false
		_window.call(&"show_path")
		if UIManager.find_window(WINDOW_ID) != _window:
			UIManager.call(&"register_window", _window)
		UIManager.open(WINDOW_ID)
		return true
	if is_inside_tree() and _rs.is_gun(get_tree(), gun.id):
		return false                    # v0.37.0 (user): U does nothing at all with one of Reshape Arms' guns
	if not _ensure_window():
		return false
	_window.call(&"show_gun", gun.id)
	if UIManager.find_window(WINDOW_ID) != _window:
		UIManager.call(&"register_window", _window)   # another window took the id: ours again
	UIManager.open(WINDOW_ID)
	return true


func _ensure_window() -> bool:
	if _window != null and is_instance_valid(_window):
		return true
	if _window_script == null:
		_err("menu: %s did not load" % WINDOW_SCRIPT)
		return false
	_window_layer = CanvasLayer.new()
	_window_layer.name = "GunAttachmentsLayer"
	_window_layer.layer = 20
	add_child(_window_layer)
	_window = _window_script.new() as Control
	if _window == null:
		_err("menu: could not build the window")
		return false
	_window.set(&"mod", self)
	_window_layer.add_child(_window)
	return true


## For the menu: the local player.
var walkthrough: Node = null             # v0.38.0: walkthrough.gd
var inspect: Node = null                 # v0.37.0: guns/inspect.gd


func views_of(player: Node) -> Array:
	return _fp_views.get(player.get_instance_id(), []) if player != null else []


func local_player() -> Node:
	return _local_player()


# ---- ICONS ---------------------------------------------------------------------------------------
# Each attachment drawn once in a small off-screen viewport, side on. v0.17: front end to the left and
# a little down, then ICON_STYLE (small sharp pixels, muted colours), like the game's gun icons.

func _render_icons() -> void:
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	for att: String in ATTACHMENTS:
		var m: Dictionary = _models.get(att, {})
		var it := _items.get(att) as ItemData
		if m.is_empty() or it == null:
			continue
		var length := float(m.length)
		var width := maxf(float(m.width), length * 0.05)
		var model := (m.scene as Node3D).duplicate() as Node3D
		_style(model, false)
		# along -X (front to the left), centred
		var turn := _arc(m.axis as Vector3, Vector3.LEFT)
		var mid := (m.rear_point as Vector3) + (m.axis as Vector3) * length * 0.5
		model.transform = Transform3D(turn, -(turn * mid))
		var pivot := Node3D.new()
		pivot.rotation_degrees = Vector3(0.0, 0.0, ICON_ANGLE_DEG)
		pivot.add_child(model)
		var tex := await _shoot(pivot, _span(length, width, ICON_ANGLE_DEG), length)
		if tex != null:
			it.icon = _icon_styled(tex)
		else:
			_err("icon: %s did not render" % att)


	# grip tape has no model of its own: a roll of it
	var tape := _items.get("grip_tape") as ItemData
	if tape != null and tape.icon == null:
		var roll := Node3D.new()
		for part: Array in [[0.30, 0.50, 0.30, Color(0.10, 0.10, 0.11)], [0.26, 0.31, 0.32, Color(0.55, 0.42, 0.27)]]:
			for k in 24:
				var bit := MeshInstance3D.new()
				var b := BoxMesh.new()
				b.size = Vector3(float(part[1]) - float(part[0]), float(part[1]) * TAU / 24.0 * 1.06, part[2])
				bit.mesh = b
				var m := StandardMaterial3D.new()
				m.albedo_color = part[3]
				m.roughness = 0.95
				bit.material_override = m
				bit.rotation.z = k * TAU / 24.0
				bit.position = Vector3.RIGHT.rotated(Vector3.BACK, k * TAU / 24.0) * (float(part[0]) + float(part[1])) * 0.5
				roll.add_child(bit)
		roll.rotation_degrees = Vector3(24.0, 38.0, 0.0)
		var tex := await _shoot(roll, 1.05, 1.2)
		if tex != null:
			tape.icon = _icon_styled(tex)


func _icon_styled(tex: Texture2D) -> Texture2D:
	if tex == null:
		return tex
	if _icon_style == null:
		_icon_style = _load_own(ICON_STYLE)
	var out: Variant = _icon_style.call(&"styled", tex, false) if _icon_style != null else null
	return out as Texture2D if out is Texture2D else tex


func _span(length: float, height: float, deg: float) -> float:
	var a := absf(deg_to_rad(deg))
	return maxf(length * cos(a) + height * sin(a), length * sin(a) + height * cos(a))


func _shoot(subject: Node3D, span: float, depth: float) -> Texture2D:
	var vp := SubViewport.new()
	vp.name = "GAIconStudio"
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


# ---- MAGAZINES ------------------------------------------------------------------------------------
# Rounds: the game keeps the magazine size on the shared gun item (ItemData.magazine_size), which
# the game reads when it reloads, tops up and clamps the rounds. Each machine gives the gun items
# its own player's size (_sync_local_mags); the host gives them each player's size around that
# player's reload and shots (combat_ext.gd _ga_size_push / _ga_size_pop).

func _load_mag_models() -> int:
	var by_path := {}
	for att: String in ATTACHMENTS:
		var models: Dictionary = (ATTACHMENTS[att] as Dictionary).get("models", {})
		for kind: Variant in models:
			var rel := String(models[kind])
			if not by_path.has(rel):
				by_path[rel] = _load_glb(rel)
			if by_path[rel] != null:
				_mag_models["%s|%s" % [att, String(kind)]] = by_path[rel]
	# v0.17: a gun's own model of a magazine ("mag_models" in its profile: the Sawn-Off's shell card)
	for gun: Variant in _profiles:
		var own: Dictionary = (_profiles[gun] as Dictionary).get("mag_models", {})
		for att: Variant in own:
			var rel := String(own[att])
			if not by_path.has(rel):
				by_path[rel] = _load_glb(rel)
			if by_path[rel] != null:
				_mag_models["%s|@%s" % [String(att), String(gun)]] = by_path[rel]
	var n := 0
	for rel: Variant in by_path:
		if by_path[rel] != null:
			n += 1
	return n


# mag_anims.json: {name: {"keys": [[t, [x, y, z], [rx, ry, rz], shown], ...], "pivot": [x, y, z],
# "shells": [[t, share shown], ...]}}. t runs 0..1 over the reload; x, y, z are metres of the
# magazine model (y up out of the gun, z forward); rx, ry, rz are degrees, turned about the pivot.
func _load_mag_anims() -> void:
	_mag_anims.clear()
	for dir: String in _mod_dirs():
		var path := dir.path_join(MAG_ANIM_FILE)
		if not FileAccess.file_exists(path):
			continue
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not (data is Dictionary):
			_err("%s could not be read" % path)
			return
		for name: Variant in data:
			var src: Variant = (data as Dictionary)[name]
			if not (src is Dictionary):
				continue
			var keys: Array[Dictionary] = []
			for k: Variant in (src as Dictionary).get("keys", []):
				if k is Array and (k as Array).size() >= 4:
					keys.append({"t": float(k[0]), "p": _vec(k[1]), "r": _vec(k[2]), "v": bool(k[3])})
			var shells: Array[Vector2] = []
			for k: Variant in (src as Dictionary).get("shells", []):
				if k is Array and (k as Array).size() >= 2:
					shells.append(Vector2(float(k[0]), float(k[1])))
			if keys.is_empty() and shells.is_empty():
				continue
			_mag_anims[String(name)] = {"keys": keys, "pivot": _vec((src as Dictionary).get("pivot", [0, 0, 0])), "shells": shells}
		return
	_err("%s not found next to main.gd: magazines won't animate" % MAG_ANIM_FILE)


func _vec(v: Variant) -> Vector3:
	if v is Array and (v as Array).size() >= 3:
		return Vector3(float(v[0]), float(v[1]), float(v[2]))
	return Vector3.ZERO


# The gun's own magazine size (the item as the game made it).
func _base_size(item: ItemData) -> int:
	var id := String(item.id)
	var now := item.magazine_size
	if not _base_mag.has(id) or (now != int(_mag_set.get(id, -1)) and now != int(_base_mag[id])):
		_base_mag[id] = now             # first look, or the game made its items again
	return int(_base_mag[id])


## Rounds a magazine of this gun holds with these attachments (0 = the gun has no magazine).
func capacity_for(gun: StringName, row: Dictionary) -> int:
	var item := ItemDB.get_item(gun)
	if item == null or not item.is_gun() or item.magazine_size <= 0:
		return 0
	var base := _base_size(item)
	var def: Dictionary = ATTACHMENTS.get(String(row.get("magazine", "")), {})
	if def.is_empty():
		return base
	var rounds: Dictionary = def.get("rounds", {})
	var kind := _kind_of(item, _profile_of(gun))
	if rounds.has(kind):
		return maxi(1, int(rounds[kind]))
	return maxi(1, ceili(float(base) * float(def.get("mag", 1.0)) - 0.0001))


## This player's magazine size for this gun.
func mag_capacity(player: Node, gun: StringName) -> int:
	var row := _row_for(player, gun) if player != null and is_instance_valid(player) else {}
	return capacity_for(gun, row)


# Gives every gun item the local player's magazine size.
func _sync_local_mags() -> void:
	var p := _local_player()
	for id: Variant in ItemDB.items:
		var it := ItemDB.items[id] as ItemData
		if it == null or not it.is_gun() or it.magazine_size <= 0:
			continue
		var want := mag_capacity(p, it.id) if p != null else _base_size(it)
		if want > 0 and it.magazine_size != want:
			it.magazine_size = want
		_mag_set[String(it.id)] = it.magazine_size


func _restore_mag_sizes() -> void:
	for id: Variant in _base_mag:
		var it := ItemDB.get_item(StringName(id))
		if it != null and it.magazine_size == int(_mag_set.get(id, -1)):
			it.magazine_size = int(_base_mag[id])
	_mag_set.clear()


# Host, after a magazine change: rounds over the new size go back in the bag.
func _unload_extra(player: Node, item: ItemData) -> String:
	if item == null or not item.uses_magazine() or item.ammo_item_id == &"" or not player.has_method(&"set_magazine_rounds"):
		return ""
	var cap := mag_capacity(player, item.id)
	var have := int(player.call(&"magazine_rounds", item.id))
	if cap <= 0 or have <= cap:
		return ""
	var prev := item.magazine_size
	item.magazine_size = cap
	player.call(&"set_magazine_rounds", item.id, cap)
	item.magazine_size = prev
	WorldRuntime.give_or_drop(player, item.ammo_item_id, have - cap)
	_mag_sync_t = 0.0
	return " %d rounds that no longer fit went back in your bag." % (have - cap)


## Chance that a shot jams (home-made magazine).
func jam_chance(player: Node, gun: StringName) -> float:
	var st := _stats_for(player, gun)
	return clampf(float(st.get("jam", 0.0)), 0.0, 0.9)


func _flip_of(att: String) -> float:
	return float((ATTACHMENTS.get(att, {}) as Dictionary).get("flip_reload", 0.0))


## combat_ext.gd, when the local player starts a reload that takes `wait` seconds as the game has
## it: x the reload time for this reload (attachments, and a jungle magazine's flip every second
## reload). Starts the magazine's reload animation.
func begin_reload(player: Node, item: ItemData, wait: float) -> float:
	if player == null or item == null:
		return 1.0
	var row := _row_for(player, item.id)
	var f := clampf(float(combine(row, item.id).get("reload", 1.0)), 0.25, RELOAD_MAX)
	var att := String(row.get("magazine", ""))
	var key := "anim"
	var flip := _flip_of(att)
	if flip > 0.0:
		var was: Dictionary = _jungle.get(String(item.id), {})
		var n := int(was.get("n", 0)) + 1 if String(was.get("att", "")) == att else 1
		_jungle[String(item.id)] = {"att": att, "n": n}
		if n % 2 == 0:
			f = maxf(0.05, f * flip)
			key = "flip_anim"
			_toast("+Flipped to the other magazine.")
	_held_reload(player, item.id, maxf(0.1, wait * f))
	_play_mag(player, item.id, key, maxf(0.1, wait * f))
	if bool(player.get(&"is_local")) and not is_equal_approx(f, 1.0):
		var secs := maxf(0.08, wait * f)
		_reload_anim = {"gun": item.id, "until": Time.get_ticks_msec() / 1000.0 + secs, "secs": secs, "view": null}
	else:
		_reload_anim = {}
	return f


## combat_ext.gd: another player reloads (seen on this machine).
func remote_reload(player: Node, item: ItemData) -> void:
	if player == null or item == null or not item.is_gun():
		return
	var kind := _kind_of(item, _profile_of(item.id))
	var f := clampf(float(_stats_for(player, item.id).get("reload", 1.0)), 0.25, RELOAD_MAX)
	_held_reload(player, item.id, 0.0, f)
	_play_mag(player, item.id, "anim", float(REMOTE_RELOAD.get(kind, 2.0)) * f)


# v0.29.0: the parts of the gun in this player's hands move with the reload (guns/held_parts.gd), a fitted magazine too.
# secs 0: the gun's own reload time x f. Marks the guns it moves, so the magazine's own animation leaves them alone.
const HELD_META := &"ga_held_moves"

func _held_reload(player: Node, gun: StringName, secs: float, f: float = 1.0) -> void:
	for host: Node3D in _mag_hosts(player, gun):
		if host.has_method(&"gun_skeleton"):
			continue                    # a first-person view
		host.set_meta(HELD_META, HeldParts.move(host, secs if secs > 0.0 else HeldParts.seconds(host) * f))


## combat_ext.gd: the local player's shot jammed. Returns the seconds the gun is stopped.
func on_jam(player: Node, item: ItemData) -> float:
	if item == null:
		return JAM_TIME
	_play_mag(player, item.id, "jam_anim", JAM_TIME)
	Sfx.play_ui(&"empty_click", -8.0)
	UIManager.toast("Jammed! Clearing it...", UIManager.ToastKind.WARN, JAM_TIME)
	return JAM_TIME


func _anim_name(att: String, kind: String, key: String) -> String:
	var v: Variant = (ATTACHMENTS.get(att, {}) as Dictionary).get(key, "")
	if v is Dictionary:
		return String((v as Dictionary).get(kind, ""))
	return String(v)


# The gun models of this player's gun that show a magazine: first person, in the hand.
func _mag_hosts(player: Node, gun: StringName) -> Array[Node3D]:
	var out: Array[Node3D] = []
	if player.has_meta(RangeHands.VIEW_META):
		var there: Variant = player.get_meta(RangeHands.VIEW_META)
		if is_instance_valid(there):
			out.append(there as Node3D)
		return out
	for view: Variant in _fp_views.get(player.get_instance_id(), []):
		if is_instance_valid(view) and StringName((view as Object).call(&"_weapon_id")) == gun:
			out.append(view as Node3D)
	var ch: Variant = player.get(&"character")
	if is_instance_valid(ch) and (ch as Object).has_method(&"held_visual"):
		var vis: Variant = (ch as Object).call(&"held_visual")
		if is_instance_valid(vis) and vis is Node3D:
			out.append(vis as Node3D)
	var hand: Variant = player.get(&"hand")
	if is_instance_valid(hand) and hand is Node and StringName((hand as Node).get(&"current_id")) == gun:
		var vis2: Variant = (hand as Node).get(&"_visual")
		if is_instance_valid(vis2) and vis2 is Node3D and not out.has(vis2):
			out.append(vis2 as Node3D)
	return out


func _play_mag(player: Node, gun: StringName, key: String, dur: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	var att := String(_row_for(player, gun).get("magazine", ""))
	if att == "":
		return
	var now := Time.get_ticks_msec() / 1000.0
	for host: Node3D in _mag_hosts(player, gun):
		var info: Dictionary = host.get_meta(MAG_META, {})
		if info.is_empty() or String(info.get("att", "")) != att or not is_instance_valid(info.get("model")):
			continue
		if key != "jam_anim" and String(info.get("kind", "")) != "shotgun" and bool(host.get_meta(HELD_META, false)):
			continue                    # it goes with the gun's other parts
		var name := _anim_name(att, String(info.kind), key)
		if name == "" or not _mag_anims.has(name):
			continue
		var model := info.model as Node3D
		var anim: Dictionary = _mag_anims[name]
		if key != "jam_anim" and String(info.get("kind", "")) == "shotgun":
			var marks: Array = OwnClips.shell_marks(host, att)      # v0.30.0: when this reload's hand takes them
			if not marks.is_empty():
				anim = anim.duplicate()
				anim["keys"] = []
				anim["shells"] = marks
		if key == "flip_anim":
			var pivots: Dictionary = (ATTACHMENTS[att] as Dictionary).get("flip_pivot", {})
			var own_pivot: Variant = pivots.get("@" + String(gun), pivots.get(String(info.kind)))
			if own_pivot is Vector3:
				anim = anim.duplicate()
				anim["pivot"] = own_pivot
		var shells: Array[Node3D] = []
		if not (anim["shells"] as Array).is_empty():
			for node: Node in model.find_children("shell_*", "Node3D", true, false):
				shells.append(node as Node3D)
		var entry := {"model": model, "base": info.base, "anim": anim, "start": now, "dur": maxf(0.05, dur), "shells": shells}
		if key != "jam_anim":
			entry["host"] = host
			if bool(host.get_meta(HELD_META, false)) and HeldParts.running(host) > 0.0:
				entry["dur"] = HeldParts.running(host)      # in time with the gun's other parts (the Sawn-Off's shells were late)
		if key != "jam_anim" and bool(player.get(&"is_local")):
			var fl := _follow_setup(host, info, gun, anim["pivot"] as Vector3 if key == "flip_anim" else Vector3.INF)   # first person: with the gun's magazine bone or the hand
			if not fl.is_empty():
				entry["follow"] = fl
				entry["shells"] = []
		_playing[model.get_instance_id()] = entry


# v0.30.2: the gun was put away in the middle of its reload (or is in the middle of something else already): what is
# fitted on it goes back at once, not when the reload would have been over. Not by "busy" alone: a slowed-down reload
# still moves the arms after the view says it is done.
func _put_away(a: Dictionary) -> bool:
	if not a.has("host"):
		return false
	if not is_instance_valid(a.host) or not (a.host as Node3D).is_inside_tree() or not (a.host as Node3D).is_visible_in_tree():
		return true
	var host := a.host as Node3D
	if not host.has_method(&"gun_skeleton"):
		return false                    # in a player's hands: seen or not is all there is to go by
	if host.has_method(&"is_equipped") and not bool(host.call(&"is_equipped")):
		return true
	var busy := bool(host.get(&"_busy"))
	if busy and StringName(host.get(&"_oneshot")) == &"reload":
		a["seen"] = true                # (a mod gun's view starts it a frame later)
		return false
	return busy and bool(a.get("seen", false))


func _tick_anims() -> void:
	if _playing.is_empty():
		return
	var now := Time.get_ticks_msec() / 1000.0
	for id: Variant in _playing.keys():
		var a: Dictionary = _playing[id]
		if not is_instance_valid(a.model):
			_playing.erase(id)
			continue
		var t := (now - float(a.start)) / float(a.dur)
		if t >= 1.0 or _put_away(a):
			var model := a.model as Node3D
			model.transform = a.base
			model.visible = true
			for shell: Variant in a.shells:
				if is_instance_valid(shell):
					(shell as Node3D).visible = true
			_playing.erase(id)
			continue
		if a.has("follow"):
			_follow_tick(a, t)
		else:
			_pose(a, t)


# The magazine at time t (0..1) of its animation: keys eased between, about the pivot.
func _pose(a: Dictionary, t: float) -> void:
	var anim: Dictionary = a.anim
	var keys: Array = anim["keys"]
	var model := a.model as Node3D
	if not keys.is_empty():
		var k0: Dictionary = keys[0]
		var k1: Dictionary = k0
		for i in keys.size():
			if float((keys[i] as Dictionary).t) <= t:
				k0 = keys[i]
				k1 = keys[mini(i + 1, keys.size() - 1)]
		var span := float(k1.t) - float(k0.t)
		var u := clampf((t - float(k0.t)) / span, 0.0, 1.0) if span > 0.0 else 0.0
		u = u * u * (3.0 - 2.0 * u)
		var pos: Vector3 = (k0.p as Vector3).lerp(k1.p as Vector3, u)
		var rot: Vector3 = (k0.r as Vector3).lerp(k1.r as Vector3, u) * (PI / 180.0)
		var piv: Vector3 = anim["pivot"]
		var off := Transform3D(Basis.from_euler(rot), pos + piv) * Transform3D(Basis.IDENTITY, -piv)
		model.transform = (a.base as Transform3D) * off
		model.visible = bool(k0.v)
	var shells: Array = a.shells
	var marks: Array = anim["shells"]
	if not shells.is_empty() and not marks.is_empty():
		var share := (marks[0] as Vector2).y
		for i in marks.size():
			var m0: Vector2 = marks[i]
			if m0.x <= t:
				share = m0.y
				if i + 1 < marks.size():
					var m1: Vector2 = marks[i + 1]
					share = lerpf(m0.y, m1.y, clampf((t - m0.x) / maxf(m1.x - m0.x, 0.0001), 0.0, 1.0))
		var count := 0                  # shells on the card (6; the Sawn-Off's card: 2)
		for node: Variant in shells:
			if is_instance_valid(node):
				var bits := String((node as Node).name).split("_")
				if bits.size() > 1 and bits[1].is_valid_int():
					count = maxi(count, int(bits[1]) + 1)
		var shown := roundi(share * count)
		for node: Variant in shells:
			if not is_instance_valid(node):
				continue
			var parts := String((node as Node).name).split("_")
			var idx := int(parts[1]) if parts.size() > 1 and parts[1].is_valid_int() else 0
			(node as Node3D).visible = idx < shown


# ---- MAGAZINE MODELS ON THE GUN ---------------------------------------------------------------

func _fit_mag(host: Node3D, fp: bool, gun: StringName, item: ItemData, att: String) -> bool:
	var profile := _profile_of(gun)
	var kind := _kind_of(item, profile)
	var scene: Variant = _mag_models.get("%s|@%s" % [att, String(gun)], _mag_models.get("%s|%s" % [att, kind]))
	if scene == null or not is_instance_valid(scene):
		return true                     # nothing to show for this kind of gun
	var def: Dictionary = ATTACHMENTS[att]
	var mount := String((def.get("mount", {}) as Dictionary).get(kind, "well"))
	_log_parts(host, fp, gun)
	var spot := _mag_spot(host, fp, gun, item, kind, mount)
	if spot.is_empty():
		_err("%s: no place for a magazine found on the %s" % [gun, "first-person view" if fp else "held gun"])
		return false
	var parent: Node3D = spot.parent
	if not parent.is_inside_tree():
		return false
	var holder := _holder(parent, spot.origin as Vector3, spot.forward as Vector3, spot.up as Vector3)
	holder.name = "GAMag"
	var model := (scene as Node3D).duplicate() as Node3D
	model.name = "Model"
	var k := float(spot.scale) * float(profile.get("size", 1.0)) * float(profile.get("mag_size", 1.0))
	# v0.37.0: "mag_slim": x its width, height and depth, for a gun with a slim magazine well
	model.transform = Transform3D(Basis().scaled((profile.get("mag_slim", Vector3.ONE) as Vector3) * k), Vector3.ZERO)
	holder.add_child(model)
	_style(model, GAME_LOOK and bool(profile.get("game_look", true)))
	parent.add_child(holder)
	_own(host, holder)
	var hidden: Array = host.get_meta(HIDDEN_META, [])
	if fp and kind == "shotgun" and mount == "well" and host.has_meta(OwnClips.BY_MAG_META) and host.get(&"_model") is Node3D:
		# v0.30.0: the reload moves the drum with the bone of the gun's loose shell: that one is inside the drum
		for node: Node in (host.get(&"_model") as Node3D).find_children("BuckShot*", "MeshInstance3D", true, false):
			(spot.get_or_add("hide", []) as Array).append(node)
	for node: Variant in spot.get("hide", []):
		if is_instance_valid(node) and (node as Node3D).visible:
			(node as Node3D).visible = false
			hidden.append(node)
	_set_hidden(host, hidden)
	var meshes: Array = host.get_meta(MESH_META, [])
	for cut: Variant in spot.get("cuts", []):
		var mi := cut[0] as MeshInstance3D
		meshes.append([mi, mi.mesh])
		mi.mesh = cut[1] as Mesh
	host.set_meta(MESH_META, meshes)
	if mount == "well" and kind != "shotgun":
		_mag_clear_gun(host, fp, gun, spot, holder, model)
	host.set_meta(MAG_META, {"model": model, "base": model.transform, "att": att, "kind": kind,
		"hide": spot.get("hide", [])})
	return true


# 0.17.3: a magazine bigger than the gun's own (a jungle mag, an extended one) can reach up past the
# mag well into the gun in front of or behind it (seen on Reshape Arms' AR-15 model, where the Jungle
# Mag's second magazine went up into the handguard). The parts of the model outside the well's
# length are checked against the underside of the gun above them, and the magazine is lowered
# along its own axis until they clear it (by at most a third of its height).
const MAG_CLEARANCE := 0.015             # gap kept under the gun, as a share of the magazine's height
const MAG_DROP_MAX := 0.34               # the most it is lowered, as a share of its height
const MAG_BINS := 32

func _mag_clear_gun(host: Node3D, fp: bool, gun: StringName, spot: Dictionary, holder: Node3D, model: Node3D) -> void:
	var space: Node3D = spot.parent
	if not holder.is_inside_tree() or not space.is_inside_tree():
		return
	var up := (spot.up as Vector3).normalized()
	var fw := (spot.forward as Vector3)
	fw = (fw - up * fw.dot(up)).normalized()
	var side := fw.cross(up).normalized()
	var o: Vector3 = holder.position
	# the well's length along the barrel: the gun's own magazine (hidden now)
	var w0 := INF
	var w1 := -INF
	for node: Variant in spot.get("hide", []):
		if not is_instance_valid(node):
			continue
		for p: Vector3 in _mesh_points(node as MeshInstance3D, host, fp, space):
			w0 = minf(w0, (p - o).dot(fw))
			w1 = maxf(w1, (p - o).dot(fw))
	if w0 == INF or w1 - w0 <= 0.0:
		return
	# the magazine model's points in the gun's space
	var to_space := space.global_transform.affine_inverse()
	var tris := PackedVector3Array()
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		var xf := to_space * mi.global_transform
		for p: Vector3 in mi.mesh.get_faces():
			tris.append(xf * p)
	if tris.is_empty():
		return
	var mpts := _tri_samples(tris, (w1 - w0) / 8.0, 20000)
	var t0 := INF
	var t1 := -INF
	var h0 := INF
	var h1 := -INF
	for p: Vector3 in mpts:
		var q := p - o
		t0 = minf(t0, q.dot(fw))
		t1 = maxf(t1, q.dot(fw))
		h0 = minf(h0, q.dot(up))
		h1 = maxf(h1, q.dot(up))
	var mag_h := h1 - h0
	var margin := (w1 - w0) * 0.06
	if mag_h <= 0.0 or (t0 >= w0 - margin and t1 <= w1 + margin):
		return                          # no wider than the well
	# the gun's underside over the magazine's length: per slice, its lowest point and its width
	var bin := (t1 - t0) / MAG_BINS
	if bin <= 0.0:
		return
	var low: Array[float] = []
	var s_lo: Array[float] = []
	var s_hi: Array[float] = []
	for i in MAG_BINS:
		low.append(INF)
		s_lo.append(INF)
		s_hi.append(-INF)
	for p: Vector3 in _tri_samples(_gun_points(host, fp, space, true), bin * 0.5, 60000):
		var q := p - o
		var i := int(floorf((q.dot(fw) - t0) / bin))
		if i < 0 or i >= MAG_BINS:
			continue
		low[i] = minf(low[i], q.dot(up))
		s_lo[i] = minf(s_lo[i], q.dot(side))
		s_hi[i] = maxf(s_hi[i], q.dot(side))
	var drop := 0.0
	for p: Vector3 in mpts:
		var q := p - o
		var t := q.dot(fw)
		if t >= w0 - margin and t <= w1 + margin:
			continue                    # inside the well: it belongs up there
		var i := clampi(int(floorf((t - t0) / bin)), 0, MAG_BINS - 1)
		var s := q.dot(side)
		if low[i] == INF or s < s_lo[i] or s > s_hi[i]:
			continue                    # nothing of the gun above this point
		drop = maxf(drop, q.dot(up) - low[i] + mag_h * MAG_CLEARANCE)
	if drop <= mag_h * 0.005:
		return
	drop = minf(drop, mag_h * MAG_DROP_MAX)
	holder.position = o - up * drop
	var key := "%s|%s|clear" % [gun, fp]
	if not _mag_spots.has(key):
		_mag_spots[key] = true
		_log("%s: magazine lowered %.0f%% of its height to clear the gun above it (%s)" % [gun, drop / mag_h * 100.0,
			"first person" if fp else "held"])


# Points over triangles (corners in threes), about `cell` apart, so a low-poly part's flat faces count
# between their corners. At most about `cap` points (large meshes get fewer per triangle).
func _tri_samples(tris: PackedVector3Array, cell: float, cap: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	var count := tris.size() / 3
	if count == 0 or cell <= 0.0:
		return out
	var per := maxi(1, cap / count)
	var most := clampi(int(floorf((sqrt(8.0 * per + 1.0) - 1.0) * 0.5)) - 1, 0, 24)   # n with (n+1)(n+2)/2 <= per
	for k in count:
		var a := tris[k * 3]
		var b := tris[k * 3 + 1]
		var c := tris[k * 3 + 2]
		var longest := maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a)))
		var n := clampi(ceili(longest / cell), 1, maxi(1, most))
		for i in n + 1:
			for j in n + 1 - i:
				out.append(a + (b - a) * (float(i) / n) + (c - a) * (float(j) / n))
	return out


# 0.17.3: the gun parts an attachment replaces stay hidden while it is on, even when another mod
# shows them again (Reshape Arms shows its AR-15 magazine every frame while one is loaded).
func _set_hidden(host: Node, hidden: Array) -> void:
	host.set_meta(HIDDEN_META, hidden)
	for n: Variant in hidden:
		if not is_instance_valid(n):
			continue
		var keep := Callable(self, &"_keep_hidden").bind(n, host)
		if not (n as Node3D).visibility_changed.is_connected(keep):
			(n as Node3D).visibility_changed.connect(keep)


func _keep_hidden(node: Node3D, host: Node) -> void:
	if is_instance_valid(node) and is_instance_valid(host) and node.visible \
			and (host.get_meta(HIDDEN_META, []) as Array).has(node):
		node.set_deferred(&"visible", false)


# Where a magazine goes: {parent, origin, forward, up, scale (model metres -> world), hide, cuts}.
func _mag_spot(host: Node3D, fp: bool, gun: StringName, item: ItemData, kind: String, mount: String) -> Dictionary:
	var fr := _mag_frame(host, fp, gun)
	if fr.is_empty():
		return {}
	var space: Node3D = fr.space
	var gs := space.global_transform.basis.get_scale()
	var sc := maxf((absf(gs.x) + absf(gs.y) + absf(gs.z)) / 3.0, 0.000001)
	if mount == "well" and kind != "shotgun":
		# the gun's own magazine: a part named "mag...", or (first person) the vertices of a "mag" bone
		var root: Node = host
		if fp and host.get(&"_model") is Node3D:
			root = host.get(&"_model") as Node3D
		var hide: Array[MeshInstance3D] = []
		var pts := PackedVector3Array()
		for mi: MeshInstance3D in _named_mags(root, host):
			var some := _mesh_points(mi, host, fp, space)
			var a0 := INF
			var a1 := -INF
			for p: Vector3 in some:
				a0 = minf(a0, p.dot(fr.f as Vector3))
				a1 = maxf(a1, p.dot(fr.f as Vector3))
			if some.is_empty() or a1 - a0 > float(fr.length) * 0.5:
				continue                # far too long for a magazine (a "Magnum", the whole gun)
			hide.append(mi)
			pts.append_array(some)
		var cuts: Array = []
		if pts.size() < 8 and fp:
			var bone := _bone_mag(host, root, space)
			if not bone.is_empty():
				pts = bone.pts
				cuts = bone.cuts
		if pts.size() >= 8:
			var spot := _spot_from_mag(pts, fr, kind, sc)
			if not spot.is_empty():
				spot["parent"] = space
				spot["hide"] = hide
				spot["cuts"] = cuts
				if not _mag_spots.has("%s|%s|logged" % [gun, fp]):
					_mag_spots["%s|%s|logged" % [gun, fp]] = true
					_log("%s: magazine fitted over the gun's own (%s, %s)" % [gun, "parts named mag" if cuts.is_empty() else "mag bone", "first person" if fp else "held"])
				return spot
	var key := "%s|%s|%s" % [gun, "fp" if fp else "held", mount]
	if not _mag_spots.has(key):
		_mag_spots[key] = _mag_guess(fr, kind, mount, 1.0)   # in the gun's own units: each copy sizes it
		if not (_mag_spots[key] as Dictionary).is_empty():
			_log("%s: magazine (%s) placed from the gun's shape (%s)" % [gun, mount, "first person" if fp else "held"])
	var found: Dictionary = (_mag_spots[key] as Dictionary).duplicate()
	if found.is_empty():
		return {}
	found["scale"] = float(found.scale) * sc     # this copy of the gun may be drawn bigger or smaller
	found["parent"] = space
	if found.has("cut"):
		found["cuts"] = _region_cuts(host, fp, space, found.cut as Dictionary)
	return found


# The gun's space and lines: {space, m (muzzle), f (barrel forward), down, length, pts}.
func _mag_frame(host: Node3D, fp: bool, gun: StringName) -> Dictionary:
	var g := _grip_mount(host, fp, gun, {})
	var key := "%s|%s" % [gun, "fp" if fp else "held"]
	if not g.is_empty() and _grip_spots.has(key):
		var spot: Dictionary = _grip_spots[key]
		if spot.has("pts"):
			return {"space": g.parent, "m": spot.m, "f": spot.forward, "down": spot.down, "length": spot.length, "pts": spot.pts}
	var profile := _profile_of(gun)
	if not profile.has("muzzle_point"):
		return {}
	var model_name := String(profile.get("fp_model" if fp else "held_model", ""))
	var model: Node3D = host.find_child(model_name, true, false) as Node3D if model_name != "" else null
	if model == null:
		return {}
	var f := (profile.get("muzzle_axis", Vector3.FORWARD) as Vector3).normalized()
	var up := profile.get("grip_up", Vector3.UP) as Vector3
	var down := -(up - f * up.dot(f)).normalized()
	var m := profile.muzzle_point as Vector3
	var pts := _gun_points(host, fp, model)
	var length := 0.0
	for p: Vector3 in pts:
		length = maxf(length, -(p - m).dot(f))
	if length <= 0.0:
		return {}
	return {"space": model, "m": m, "f": f, "down": down, "length": length, "pts": pts}


func _named_mags(root: Node, host: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		var n := String(mi.name).to_lower()
		if mi.mesh == null or not mi.visible or not n.contains("mag") or _is_ours(mi, host):
			continue
		var skip := false
		for word: String in MAG_SKIP:
			if n.contains(word):
				skip = true
		if not skip:
			out.append(mi)
	return out


# A mesh's points in `space` (rest pose of the gun bone for skinned first-person meshes).
func _mesh_points(mi: MeshInstance3D, host: Node3D, fp: bool, space: Node3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	var xf := space.global_transform.affine_inverse() * mi.global_transform
	if mi.skin != null:
		if not (fp and space is BoneAttachment3D):
			return out
		var bone_name := String((space as BoneAttachment3D).bone_name)
		var skel: Skeleton3D = host.call(&"gun_skeleton") as Skeleton3D if host.has_method(&"gun_skeleton") else null
		var bone := skel.find_bone(bone_name) if skel != null else -1
		var found := false
		for i in mi.skin.get_bind_count():
			if (bone >= 0 and mi.skin.get_bind_bone(i) == bone) or String(mi.skin.get_bind_name(i)) == bone_name:
				xf = mi.skin.get_bind_pose(i)
				found = true
				break
		if not found:
			return out
	var faces := mi.mesh.get_faces()
	var step := maxi(1, faces.size() / 6000)
	for i in range(0, faces.size(), step):
		out.append(xf * faces[i])
	return out


# First person: the vertices weighted to a "mag" bone of the gun's skeleton (and its children), in
# `space`, and copies of the meshes without them (to hide the game's magazine). {} if none.
func _bone_mag(host: Node3D, root: Node, space: Node3D) -> Dictionary:
	var skel: Skeleton3D = host.call(&"gun_skeleton") as Skeleton3D if host.has_method(&"gun_skeleton") else null
	if skel == null or not (space is BoneAttachment3D):
		return {}
	var mags := {}
	for b in skel.get_bone_count():
		var n := skel.get_bone_name(b).to_lower()
		if not n.contains("mag"):
			continue
		var skip := false
		for word: String in MAG_SKIP:
			if n.contains(word):
				skip = true
		if not skip:
			mags[b] = true
	if mags.is_empty():
		return {}
	var grew := true
	while grew:                         # the magazine bone's children (rounds, follower) too
		grew = false
		for b in skel.get_bone_count():
			if not mags.has(b) and mags.has(skel.get_bone_parent(b)):
				mags[b] = true
				grew = true
	var gun_bone := skel.find_bone(String((space as BoneAttachment3D).bone_name))
	if gun_bone < 0 or mags.has(gun_bone):
		return {}
	var pts := PackedVector3Array()
	var cuts: Array = []
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.skin == null or not (mi.mesh is ArrayMesh) or _is_ours(mi, host):
			continue
		var drop := {}
		var gun_bind := -1
		for i in mi.skin.get_bind_count():
			var b := mi.skin.get_bind_bone(i)
			if b < 0:
				b = skel.find_bone(String(mi.skin.get_bind_name(i)))
			if mags.has(b):
				drop[i] = true
			if b == gun_bone:
				gun_bind = i
		if drop.is_empty() or gun_bind < 0:
			continue
		var res := _cut_mesh(mi.mesh as ArrayMesh, drop)
		if res.is_empty():
			continue
		var xf := mi.skin.get_bind_pose(gun_bind)
		for v: Vector3 in (res.pts as PackedVector3Array):
			pts.append(xf * v)
		cuts.append([mi, res.mesh])
	if pts.size() < 8:
		return {}
	return {"pts": pts, "cuts": cuts}


# A copy of the mesh without the triangles on the `drop` binds: {mesh, pts (the dropped vertices)}.
func _cut_mesh(src: ArrayMesh, drop: Dictionary) -> Dictionary:
	if src.get_blend_shape_count() > 0:
		return {}
	var out := ArrayMesh.new()
	var pts := PackedVector3Array()
	for s in src.get_surface_count():
		if src.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			return {}
		var arr := src.surface_get_arrays(s)
		var fmt := src.surface_get_format(s)
		var verts := arr[Mesh.ARRAY_VERTEX] as PackedVector3Array
		var per := 8 if (fmt & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS) != 0 else 4
		var flag := PackedByteArray()
		flag.resize(verts.size())
		var bones: Variant = arr[Mesh.ARRAY_BONES]
		var weights: Variant = arr[Mesh.ARRAY_WEIGHTS]
		if bones is PackedInt32Array and weights is PackedFloat32Array:
			var bi := bones as PackedInt32Array
			var wi := weights as PackedFloat32Array
			if bi.size() >= verts.size() * per and wi.size() >= verts.size() * per:
				for v in verts.size():
					var best := -1
					var bw := -1.0
					for j in per:
						if wi[v * per + j] > bw:
							bw = wi[v * per + j]
							best = bi[v * per + j]
					if drop.has(best):
						flag[v] = 1
						pts.append(verts[v])
		var idx := PackedInt32Array()
		if arr[Mesh.ARRAY_INDEX] is PackedInt32Array and not (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
			idx = arr[Mesh.ARRAY_INDEX]
		else:
			idx.resize(verts.size())
			for i in verts.size():
				idx[i] = i
		var keep := PackedInt32Array()
		for t in range(0, idx.size() - 2, 3):
			if flag[idx[t]] == 1 or flag[idx[t + 1]] == 1 or flag[idx[t + 2]] == 1:
				continue
			keep.append(idx[t])
			keep.append(idx[t + 1])
			keep.append(idx[t + 2])
		if keep.is_empty():
			keep = PackedInt32Array([0, 0, 0])   # keeps the surface (and its material) in place
		arr[Mesh.ARRAY_INDEX] = keep
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		out.surface_set_material(s, src.surface_get_material(s))
		out.surface_set_name(s, src.surface_get_name(s))
	if pts.is_empty():
		return {}
	return {"mesh": out, "pts": pts}


# The gun's magazine points -> {origin (its top centre), forward, up, scale}.
func _spot_from_mag(pts: PackedVector3Array, fr: Dictionary, kind: String, sc: float) -> Dictionary:
	var f: Vector3 = fr.f
	var down: Vector3 = fr.down
	var up := -down
	var c := Vector3.ZERO
	for p: Vector3 in pts:
		c += p
	c /= float(pts.size())
	if kind == "pistol":
		up = _main_axis(pts, c, up)     # a pistol's magazine leans with its grip
	var side := f.cross(up).normalized()
	var fw := up.cross(side).normalized()
	var lo := INF
	var hi := -INF
	var a0 := INF
	var a1 := -INF
	var s0 := INF
	var s1 := -INF
	for p: Vector3 in pts:
		var q := p - c
		lo = minf(lo, q.dot(up))
		hi = maxf(hi, q.dot(up))
		a0 = minf(a0, q.dot(fw))
		a1 = maxf(a1, q.dot(fw))
		s0 = minf(s0, q.dot(side))
		s1 = maxf(s1, q.dot(side))
	var h := hi - lo
	if h <= float(fr.length) * 0.03:
		return {}
	var origin := c + up * hi + fw * ((a0 + a1) * 0.5) + side * ((s0 + s1) * 0.5)
	return {"origin": origin, "forward": fw, "up": up, "scale": h * sc / float(MAG_REF.get(kind, 0.174))}


# The direction the points spread out the most (power iteration), turned towards `near`.
func _main_axis(pts: PackedVector3Array, c: Vector3, near: Vector3) -> Vector3:
	var xx := 0.0
	var xy := 0.0
	var xz := 0.0
	var yy := 0.0
	var yz := 0.0
	var zz := 0.0
	for p: Vector3 in pts:
		var q := p - c
		xx += q.x * q.x
		xy += q.x * q.y
		xz += q.x * q.z
		yy += q.y * q.y
		yz += q.y * q.z
		zz += q.z * q.z
	var v := near.normalized()
	for i in 24:
		var w := Vector3(xx * v.x + xy * v.y + xz * v.z, xy * v.x + yy * v.y + yz * v.z, xz * v.x + yz * v.y + zz * v.z)
		if w.length() < 0.0000001:
			return near.normalized()
		v = w.normalized()
	if v.dot(near) < 0.0:
		v = -v
	if v.dot(near.normalized()) < 0.7:
		return near.normalized()        # not much like a magazine standing down: keep straight
	return v


# No magazine found on the gun: from the gun's shape. Its underside, from the muzzle back, hangs
# down at the magazine, the pistol grip and the stock. A rifle's magazine is the part in front of
# the pistol grip; a pistol's goes in its grip (the base plate at the grip's bottom); a shotgun's
# drum goes under the receiver in front of the grip, its tube extension at the front of the tube,
# its shell holder on the side of the receiver.
func _mag_guess(fr: Dictionary, kind: String, mount: String, sc: float) -> Dictionary:
	var pts: PackedVector3Array = fr.pts
	var m: Vector3 = fr.m
	var f: Vector3 = fr.f
	var down: Vector3 = fr.down
	var length := float(fr.length)
	var side := f.cross(down).normalized()
	const BINS := 48
	var bottom: Array[float] = []
	var top: Array[float] = []
	for i in BINS:
		bottom.append(-INF)
		top.append(INF)
	for p: Vector3 in pts:
		var q := p - m
		var i := clampi(int(-q.dot(f) / length * BINS), 0, BINS - 1)
		bottom[i] = maxf(bottom[i], q.dot(down))
		top[i] = minf(top[i], q.dot(down))
	for i in range(1, BINS):
		if bottom[i] == -INF:
			bottom[i] = bottom[i - 1]
			top[i] = top[i - 1]
	var first := int(BINS * 0.15)
	var rear: Array[float] = []
	for i in range(first, BINS):
		if bottom[i] != -INF:
			rear.append(bottom[i])
	if rear.size() < 4:
		return {}
	rear.sort()
	var base: float = rear[rear.size() / 4]
	var span := maxf(rear[rear.size() - 1] - base, 0.000001)
	var peaks: Array[int] = []
	for i in range(first, BINS):
		var left := bottom[i - 1] if i > first else -INF
		var right := bottom[i + 1] if i < BINS - 1 else -INF
		if bottom[i] > left and bottom[i] >= right and bottom[i] - base >= span * 0.25:
			peaks.append(i)
	var grip := -1
	for i: int in peaks:
		if kind == "pistol" or (i >= int(BINS * 0.35) and i <= int(BINS * 0.8)):
			grip = i                    # the rearmost one that isn't a stock: the pistol grip
	var bin_t := length / BINS
	var k := length * sc / float(MAG_GUN_REF.get(kind, 0.85))
	var u := k / sc                     # model metres -> this space
	match mount:
		"tube":
			# v0.34.0: under the barrel, out of the front of the fore-end (the first thing that hangs under the
			# barrel behind the muzzle). It was put round the end of the barrel.
			var barrel := bottom[0]
			var it := int(BINS * 0.1)
			for i in range(1, BINS / 2):
				if bottom[i] > barrel + 0.012 * u:
					it = i
					break
				barrel = maxf(barrel, bottom[i])
			var tt := (float(it) + 0.5) * bin_t + 0.012 * u
			return {"origin": m - f * tt + down * (barrel + 0.0135 * u), "forward": f, "up": -down, "scale": k}
		"side":
			var ts := (float(grip) - 0.13 * BINS) * bin_t if grip >= 0 else length * 0.55
			ts = clampf(ts, length * 0.25, length * 0.8)
			var reach := -INF
			var d0 := INF
			for p: Vector3 in pts:
				var q := p - m
				if absf(-q.dot(f) - ts) <= length * 0.05 and q.dot(down) <= base:
					reach = maxf(reach, q.dot(side))
					d0 = minf(d0, q.dot(down))
			if reach == -INF:
				return {}
			return {"origin": m - f * ts + side * reach + down * ((d0 + base) * 0.5), "forward": f, "up": -down, "scale": k}
	if kind == "pistol":
		if grip < 0:
			return {}
		# the grip's middle high up and low down (only the grip hangs that deep): the line the
		# magazine goes up; its base plate goes just under the grip's bottom
		var h := bottom[grip] - base
		var d_hi := base + h * 0.4
		var d_lo := base + h * 0.85
		var hi_c := Vector3.ZERO
		var lo_c := Vector3.ZERO
		var nh := 0
		var nl := 0
		for p: Vector3 in pts:
			var q := p - m
			var i := clampi(int(-q.dot(f) / length * BINS), 0, BINS - 1)
			if i < grip - 14 or i > grip + 6:
				continue
			var d := q.dot(down)
			if absf(d - d_hi) <= h * 0.06:
				hi_c += p
				nh += 1
			elif absf(d - d_lo) <= h * 0.06:
				lo_c += p
				nl += 1
		if nl < 3 or nh < 3:
			return {}
		hi_c /= float(nh)
		lo_c /= float(nl)
		var up := (hi_c - lo_c).normalized()
		if up.dot(-down) < 0.7:
			up = -down
		var fw := (f - up * f.dot(up)).normalized()
		var at := lo_c - up * ((bottom[grip] - d_lo) / maxf(up.dot(-down), 0.1))   # the grip's bottom
		return {"origin": at + up * (float(MAG_INSIDE.pistol) * u), "forward": fw, "up": up, "scale": k}
	# rifle (and a shotgun's drum): the part hanging down in front of the pistol grip
	var mag := -1
	for i: int in peaks:
		if i < grip and i >= first and (grip - i) <= int(BINS * 0.45) and (mag < 0 or bottom[i] > bottom[mag]):
			mag = i                     # the deepest: a magazine hangs lower than a trigger guard
	var t := 0.0
	var top_d := base
	var cut := {}
	if mag >= 0:
		var i0 := mag
		var i1 := mag
		var level := base + (bottom[mag] - base) * 0.35
		while i0 > first and bottom[i0 - 1] > level:
			i0 -= 1
		while i1 < grip - 1 and bottom[i1 + 1] > level:
			i1 += 1
		t = (float(i0 + i1) * 0.5 + 0.5) * bin_t
		var seen := bottom[mag] - base   # the magazine's height under the gun
		if kind != "shotgun" and seen > length * 0.05:
			k = seen * sc / (float(MAG_REF.rifle) - float(MAG_INSIDE.rifle))
			u = k / sc
			# where the gun's own magazine is, to cut out of its meshes: a part wholly inside these
			# lines that hangs well under the gun (not the receiver's underside above it)
			cut = {"m": m, "f": f, "down": down, "t0": (float(i0) - 0.5) * bin_t, "t1": (float(i1) + 1.5) * bin_t,
				"d0": base - seen * 0.15, "deep": base + seen * 0.2}
	else:
		t = (float(grip) - 0.16 * BINS) * bin_t if grip >= 0 else length * 0.5
		var ib := clampi(int(t / bin_t), 0, BINS - 1)
		top_d = minf(bottom[ib], base)
	var out := {"origin": m - f * t + down * (top_d - float(MAG_INSIDE.get(kind, 0.038)) * u), "forward": f, "up": -down, "scale": k}
	if not cut.is_empty():
		out["cut"] = cut
	return out


# The gun's own magazine cut out of this copy's meshes (found from the gun's shape): [[mesh instance,
# mesh without it], ...]. First person, only the parts that move with the gun bone (never the hands).
func _region_cuts(host: Node3D, fp: bool, space: Node3D, r: Dictionary) -> Array:
	var out: Array = []
	var root: Node = host
	if fp and host.get(&"_model") is Node3D:
		root = host.get(&"_model") as Node3D
	var skel: Skeleton3D = null
	var bone_name := ""
	if fp and host.has_method(&"gun_skeleton") and space is BoneAttachment3D:
		skel = host.call(&"gun_skeleton") as Skeleton3D
		bone_name = String((space as BoneAttachment3D).bone_name)
	var gun_bone := skel.find_bone(bone_name) if skel != null else -1
	var key_r := str(r)
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if not (mi.mesh is ArrayMesh) or not mi.visible or _is_ours(mi, host):
			continue
		var low := String(mi.name).to_lower()
		if low.contains("arm") or low.contains("hand"):
			continue
		var xf := space.global_transform.affine_inverse() * mi.global_transform
		var bind := -1
		if mi.skin != null:
			if gun_bone < 0:
				continue                # a skinned mesh in the hand: its pose is not known here
			for i in mi.skin.get_bind_count():
				if mi.skin.get_bind_bone(i) == gun_bone or String(mi.skin.get_bind_name(i)) == bone_name:
					bind = i
					break
			if bind < 0:
				continue
			xf = mi.skin.get_bind_pose(bind)
		var key := "%d|%s|%s|%d" % [mi.mesh.get_instance_id(), key_r, xf, bind]
		if not _cut_cache.has(key):
			_cut_cache[key] = _cut_region(mi.mesh as ArrayMesh, xf, r, bind)
		var cut_mesh: Variant = _cut_cache[key]
		if cut_mesh is ArrayMesh:
			out.append([mi, cut_mesh])
	return out


# A copy of the mesh without the triangles wholly in the region `r` (see _mag_guess), or null if
# none are. `bind` >= 0: only vertices that mostly follow that skin bind count as in it.
func _cut_region(src: ArrayMesh, xf: Transform3D, r: Dictionary, bind: int) -> Variant:
	if src.get_blend_shape_count() > 0:
		return null
	var m: Vector3 = r.m
	var f: Vector3 = r.f
	var down: Vector3 = r.down
	if String(r.get("kind", "mag")) == "slice":
		return _slice_mesh(src, xf, m, f, float(r.t0), bind, down, float(r.get("dlim", INF)), float(r.get("t1", INF)))
	var stock := String(r.get("kind", "mag")) == "stock"
	if String(r.get("kind", "mag")) == "top" and bool(r.get("any", false)):
		return _flatten_mesh(src, xf, r)
	var top := String(r.get("kind", "mag")) == "top"
	var t0 := float(r.t0)
	var t1 := float(r.get("t1", INF))
	var d0 := float(r.get("d0", -INF))
	var deep := float(r.get("deep", -INF))
	var dlim := float(r.get("dlim", INF))
	var t_far := float(r.get("t_far", INF))
	var out := ArrayMesh.new()
	var dropped := 0
	for s in src.get_surface_count():
		if src.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			return null
		var arr := src.surface_get_arrays(s)
		var fmt := src.surface_get_format(s)
		var verts := arr[Mesh.ARRAY_VERTEX] as PackedVector3Array
		var per := 8 if (fmt & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS) != 0 else 4
		var bi := PackedInt32Array()
		var wi := PackedFloat32Array()
		if bind >= 0:
			if not (arr[Mesh.ARRAY_BONES] is PackedInt32Array and arr[Mesh.ARRAY_WEIGHTS] is PackedFloat32Array):
				return null
			bi = arr[Mesh.ARRAY_BONES]
			wi = arr[Mesh.ARRAY_WEIGHTS]
			if bi.size() < verts.size() * per or wi.size() < verts.size() * per:
				return null
		var inside := PackedByteArray()
		inside.resize(verts.size())
		var depth := PackedFloat32Array()
		depth.resize(verts.size())
		for v in verts.size():
			var q := xf * verts[v] - m
			var t := -q.dot(f)
			var d := q.dot(down)
			depth[v] = d
			var ok := t >= t0 and t <= t1 and d >= d0
			if stock:                   # behind the receiver, but not the pistol grip hanging under it
				ok = t >= t0 and (d <= dlim or t >= t_far)
			elif top:                   # a sight standing up on the receiver
				ok = t >= t0 and t <= t1 and d <= dlim
			if ok and bind >= 0:
				var best := -1
				var bw := -1.0
				for j in per:
					if wi[v * per + j] > bw:
						bw = wi[v * per + j]
						best = bi[v * per + j]
				ok = best == bind
			inside[v] = 1 if ok else 0
		var idx := PackedInt32Array()
		if arr[Mesh.ARRAY_INDEX] is PackedInt32Array and not (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
			idx = arr[Mesh.ARRAY_INDEX]
		else:
			idx.resize(verts.size())
			for i in verts.size():
				idx[i] = i
		var keep := PackedInt32Array()
		for n in range(0, idx.size() - 2, 3):
			var a := idx[n]
			var b := idx[n + 1]
			var c := idx[n + 2]
			if inside[a] == 1 and inside[b] == 1 and inside[c] == 1 and maxf(depth[a], maxf(depth[b], depth[c])) >= deep:
				dropped += 1
				continue
			keep.append(a)
			keep.append(b)
			keep.append(c)
		if keep.is_empty():
			keep = PackedInt32Array([0, 0, 0])   # keeps the surface (and its material) in place
		arr[Mesh.ARRAY_INDEX] = keep
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		out.surface_set_material(s, src.surface_get_material(s))
		out.surface_set_name(s, src.surface_get_name(s))
	return out if dropped > 0 else null


# v0.33.0: a copy of the mesh sawn off square at `t0` behind the muzzle, its end closed, or null if it doesn't reach
# that far. The middle of the end is kept on it ("ga_end", in the gun's space).
# v0.34.0: a mod gun's own iron sight goes away by pressing what stands up there down to the gun's top. Taking its
# faces out (before) took the faces under it along: a piece of the LMG's barrel, the machine pistol's sides.
func _flatten_mesh(src: ArrayMesh, xf: Transform3D, r: Dictionary) -> Variant:
	var m: Vector3 = r.m
	var f: Vector3 = r.f
	var down: Vector3 = r.down
	var back := xf.affine_inverse()
	var out := ArrayMesh.new()
	var moved := 0
	for s in src.get_surface_count():
		if src.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			return null
		var arr := src.surface_get_arrays(s)
		var verts := arr[Mesh.ARRAY_VERTEX] as PackedVector3Array
		var mat := src.surface_get_material(s)
		var lit := mat != null and mat.resource_name.begins_with("lens")
		var gone := Vector3.INF
		for v in verts.size():
			var q := xf * verts[v]
			var t := -(q - m).dot(f)
			var low := float(r.dlim) - (q - m).dot(down)
			if low > 0.0 and t >= float(r.t0) and t <= float(r.t1):
				if lit:                      # v0.35.0: a sight's lit dot goes away with it
					if gone == Vector3.INF:
						gone = back * (q + down * (low + 0.002))
					verts[v] = gone
				else:
					verts[v] = back * (q + down * low)
				moved += 1
		arr[Mesh.ARRAY_VERTEX] = verts
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, src.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		out.surface_set_material(s, src.surface_get_material(s))
		out.surface_set_name(s, src.surface_get_name(s))
	return out if moved > 0 else null


func _slice_mesh(src: ArrayMesh, xf: Transform3D, m: Vector3, f: Vector3, t0: float, bind: int,
		down := Vector3.DOWN, dlim := INF, t1 := INF) -> Variant:
	var out := ArrayMesh.new()
	var out_n := (xf.basis.inverse() * -f).normalized()      # out of the sawn end, in the mesh's space
	var lo := Vector3.INF
	var hi := -Vector3.INF
	var side := f.cross(m if absf(f.dot(m.normalized())) < 0.9 else Vector3.UP).normalized()
	var up := f.cross(side).normalized()
	var any := false
	for s in src.get_surface_count():
		if src.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			return null
		var arr := src.surface_get_arrays(s)
		var fmt := src.surface_get_format(s)
		var verts := arr[Mesh.ARRAY_VERTEX] as PackedVector3Array
		var count := verts.size()
		var idx := PackedInt32Array()
		if arr[Mesh.ARRAY_INDEX] is PackedInt32Array and not (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
			idx = arr[Mesh.ARRAY_INDEX]
		else:
			for i in count:
				idx.append(i)
		var per := 8 if (fmt & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS) != 0 else 4
		var behind := PackedFloat32Array()
		behind.resize(count)
		for v in count:
			behind[v] = -(xf * verts[v] - m).dot(f) - t0
			if behind[v] < t1 - t0 and (xf * verts[v] - m).dot(down) > dlim:
				behind[v] = -1.0                 # hangs lower: the pistol grip
			if bind >= 0 and arr[Mesh.ARRAY_BONES] is PackedInt32Array and arr[Mesh.ARRAY_WEIGHTS] is PackedFloat32Array:
				var best := 0
				for j in per:
					if arr[Mesh.ARRAY_WEIGHTS][v * per + j] > arr[Mesh.ARRAY_WEIGHTS][v * per + best]:
						best = j
				if arr[Mesh.ARRAY_BONES][v * per + best] != bind:
					behind[v] = -1.0             # another part (the pump, a shell): never cut
		var keep := PackedInt32Array()
		var made := {}                             # edge -> the new corner on it
		var rim: Array = []                        # the sawn edge: [corner, corner]
		var add := func(a: int, b: int) -> int:
			var e := Vector2i(mini(a, b), maxi(a, b))
			if made.has(e):
				return made[e]
			var w := behind[e.x] / (behind[e.x] - behind[e.y])
			var at := (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			_copy_corner(arr, e.x, e.y, w, count)
			made[e] = at
			return at
		for n in range(0, idx.size() - 2, 3):
			var c := [idx[n], idx[n + 1], idx[n + 2]]
			var back := 0
			for v: int in c:
				back += 1 if behind[v] > 0.0 else 0
			if back == 0:
				keep.append_array(PackedInt32Array(c))
				continue
			any = true
			if back == 3:
				continue
			for k in 3:
				var a: int = c[k]
				var b: int = c[(k + 1) % 3]
				var d: int = c[(k + 2) % 3]
				if back == 2 and behind[a] <= 0.0:         # one corner stays
					var p: int = add.call(a, b)
					var q: int = add.call(a, d)
					keep.append_array(PackedInt32Array([a, p, q]))
					rim.append([p, q])
				elif back == 1 and behind[a] > 0.0:        # two stay
					var p: int = add.call(a, b)
					var q: int = add.call(a, d)
					keep.append_array(PackedInt32Array([p, b, d, p, d, q]))
					rim.append([p, q])
		if not rim.is_empty():
			var mid := Vector3.ZERO
			for e: Array in rim:
				for v: int in e:
					var pt := (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array)[v]
					mid += pt / (rim.size() * 2.0)
					var g := xf * pt
					lo = lo.min(Vector3(g.dot(side), g.dot(up), 0.0))
					hi = hi.max(Vector3(g.dot(side), g.dot(up), 0.0))
			var first: int = (rim[0] as Array)[0]
			var centre := _copy_corner(arr, first, first, 0.0, count)
			_put_corner(arr, centre, mid, out_n)
			for e: Array in rim:
				var ends: Array[int] = []
				for v: int in e:
					var at := _copy_corner(arr, v, v, 0.0, count)
					_put_corner(arr, at, (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array)[v], out_n)
					ends.append(at)
				var vs := arr[Mesh.ARRAY_VERTEX] as PackedVector3Array
				# faces are clockwise seen from outside
				if (vs[ends[1]] - mid).cross(vs[ends[0]] - mid).dot(out_n) > 0.0:
					keep.append_array(PackedInt32Array([centre, ends[0], ends[1]]))
				else:
					keep.append_array(PackedInt32Array([centre, ends[1], ends[0]]))
		if keep.is_empty():
			keep = PackedInt32Array([0, 0, 0])
		arr[Mesh.ARRAY_INDEX] = keep
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		out.surface_set_material(s, src.surface_get_material(s))
		out.surface_set_name(s, src.surface_get_name(s))
	if not any:
		return null
	if lo.x <= hi.x:
		out.set_meta(&"ga_end", side * (lo.x + hi.x) * 0.5 + up * (lo.y + hi.y) * 0.5 + f * (m.dot(f) - t0))
	return out


# A new corner w of the way from corner a to b of a surface's arrays (its bones: the nearer one's). Its number.
static func _copy_corner(arr: Array, a: int, b: int, w: float, count: int) -> int:
	var at := (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	for k in Mesh.ARRAY_MAX:
		if k == Mesh.ARRAY_INDEX or arr[k] == null or arr[k].size() < count or count == 0:
			continue
		var data: Variant = arr[k]
		var per: int = data.size() / at            # numbers per corner
		var whole: bool = k == Mesh.ARRAY_BONES or k == Mesh.ARRAY_WEIGHTS or data is PackedByteArray
		for j in per:
			if whole:
				data.append(data[(a if w < 0.5 else b) * per + j])
			elif k == Mesh.ARRAY_TANGENT and j == 3:
				data.append(data[a * per + j])
			else:
				data.append(lerp(data[a * per + j], data[b * per + j], w))
		arr[k] = data
	return at


static func _put_corner(arr: Array, at: int, pos: Vector3, normal: Vector3) -> void:
	var v := arr[Mesh.ARRAY_VERTEX] as PackedVector3Array
	v[at] = pos
	arr[Mesh.ARRAY_VERTEX] = v
	if arr[Mesh.ARRAY_NORMAL] is PackedVector3Array:
		var n := arr[Mesh.ARRAY_NORMAL] as PackedVector3Array
		n[at] = normal
		arr[Mesh.ARRAY_NORMAL] = n


# Once per gun and view: the names of its parts (and first person, its bones) in the log, so a gun
# whose magazine is not found can be looked at.
func _log_parts(host: Node3D, fp: bool, gun: StringName) -> void:
	var key := "%s|%s" % [gun, "fp" if fp else "held"]
	if _parts_logged.has(key):
		return
	_parts_logged[key] = true
	var names: Array[String] = []
	var root: Node = host.get(&"_model") as Node if fp and host.get(&"_model") is Node else host
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		if not _is_ours(node, host) and names.size() < 40:
			names.append(String(node.name))
	_log("%s (%s) parts: %s" % [gun, "first person" if fp else "held", ", ".join(names)])
	if fp and host.has_method(&"gun_skeleton"):
		var skel := host.call(&"gun_skeleton") as Skeleton3D
		if skel != null:
			var bones: Array[String] = []
			for b in mini(skel.get_bone_count(), 60):
				bones.append(skel.get_bone_name(b))
			_log("%s (first person) bones: %s" % [gun, ", ".join(bones)])


# ---- LASERS -----------------------------------------------------------------------------------------
# A laser's bonus counts only while it is on (LASER_KEY; the home-made one also drops out now and then).
# Each player's machine tells the host whether its laser is on and whether the player is aiming
# (right mouse), since the host fires the real rounds (shot_item). The host sends everyone whose
# laser is on, and the colours, with the fittings (_tick_table). Beams and dots are drawn on every
# machine: from the laser's lens to where the player aims (the first thing on the line from their
# eyes, like the game's own shots). IR lasers ("beam": "self") are drawn only for their owner.

const LASER_COLORS := {
	"red": Color(1.0, 0.1, 0.06), "green": Color(0.2, 1.0, 0.25), "blue": Color(0.25, 0.5, 1.0),
	"purple": Color(0.78, 0.3, 1.0), "yellow": Color(1.0, 0.88, 0.15), "white": Color(1.0, 1.0, 1.0),
}
const IR_COLOR := Color(0.85, 0.7, 0.95)   # what you see of your own IR laser
const LASER_REACH := 70.0               # metres the beam and dot reach
const LASER_META := &"ga_laser"         # {model, att, tint} of the laser fitted on a gun model
const LaserLook := preload("res://mods/gun_attachments/guns/laser_look.gd")   # v0.36.0: beams, dots, lens glow
const LampLook := preload("res://mods/gun_attachments/guns/lamp_look.gd")   # v0.37.0: flashlights
const NOTICE_RADIUS := 45.0             # police and gang members this close to a "noticed" laser


## The colours a laser comes in, in the gunsmith's order.
func laser_colors() -> Array[String]:
	var out: Array[String] = []
	for c: Variant in LASER_COLORS:
		out.append(String(c))
	return out


## The colour as a Color (for the gunsmith's buttons).
func laser_color_value(color_name: String) -> Color:
	return LASER_COLORS.get(color_name, Color.WHITE)


## The laser's colour can be changed (everyone sees its beam).
func laser_has_color(att: String) -> bool:
	return String((ATTACHMENTS.get(att, {}) as Dictionary).get("beam", "")) == "seen"


## The colour of the laser on this player's gun (its own colour if none was picked).
func laser_color_of(player: Node, gun: StringName) -> String:
	var att := String(_row_for(player, gun).get("laser", "")) if player != null else ""
	var def: Dictionary = ATTACHMENTS.get(att, {})
	var fallback := String(def.get("color", "red"))
	if player == null or not is_instance_valid(player):
		return fallback
	var table: Dictionary = {}
	if _is_host():
		table = _colors.get(_account_of(player), {})
	else:
		table = _colors_seen.get(int(player.get(&"peer_id")), {})
	var c := String(table.get(String(gun), fallback))
	return c if LASER_COLORS.has(c) else fallback


## Asks the host to change the colour of the laser on the local player's gun.
func request_color(gun: StringName, color: String) -> void:
	var p := _local_player()
	if p == null:
		return
	if _is_host():
		_tell(p, _server_color(p, gun, color))
	else:
		_rpc_color.rpc_id(NetUtil.SERVER_ID, String(gun), color)


func _server_color(player: Node, gun: StringName, color: String) -> String:
	if player == null or not is_instance_valid(player) or not LASER_COLORS.has(color):
		return ""
	var att := String(_row_for(player, gun).get("laser", ""))
	if att == "" or not laser_has_color(att):
		return "-That laser only comes in one colour."
	var account := _account_of(player)
	var mine: Dictionary = _colors.get(account, {})
	if String(mine.get(String(gun), "")) == color:
		return ""
	mine[String(gun)] = color
	_colors[account] = mine
	_table_sent = ""
	return "+Laser colour: %s." % color


@rpc("any_peer", "call_remote", "reliable")
func _rpc_color(gun: String, color: String) -> void:
	if not _is_host():
		return
	var player := _player_of_peer(multiplayer.get_remote_sender_id())
	if player != null:
		_tell(player, _server_color(player, StringName(gun), color))


# A player's laser switch and aim: {"on", "aim"}. The local player's from this machine; others' from
# what their machine told the host (host) or what the host sent (clients: only "on").
func _live_of(player: Node) -> Dictionary:
	if player == null or not is_instance_valid(player):
		return {"on": true, "aim": false}
	if bool(player.get(&"is_local")):
		return _my_live
	var peer := int(player.get(&"peer_id"))
	if _is_host():
		return _live.get(peer, {"on": true, "aim": false})
	return {"on": bool(_laser_seen.get(peer, true)), "aim": false}


@rpc("any_peer", "call_remote", "reliable")
func _rpc_live(on: bool, aim: bool, optic: bool = false) -> void:
	if not _is_host():
		return
	var peer := multiplayer.get_remote_sender_id()
	var was: Dictionary = _live.get(peer, {"on": true, "aim": false})
	_live[peer] = {"on": on, "aim": aim, "optic": optic}
	if bool(was.get("on", true)) != on:
		_table_sent = ""                # everyone else's beam for this player
	_shot_cache.clear()


# The local player's switch (LASER_KEY): only with a laser on the gun in hand.
func _toggle_laser() -> bool:
	var me := _local_player()
	var gun := _drawn_gun(me)
	if gun == null or not UIManager.gameplay_has_focus():
		return false
	var att := String(_row_for(me, gun.id).get("laser", ""))
	if att == "":
		return false
	_laser_on = not _laser_on
	_toast("+%s %s" % [String(ATTACHMENTS[att].name), "on" if _laser_on else "off"])
	return true


# v0.17: an optic with "zooms" (the ACOG): ZOOM_KEY picks the next one, for the gun in hand.
func _toggle_optic_zoom() -> bool:
	var me := _local_player()
	var gun := _drawn_gun(me)
	if gun == null or not UIManager.gameplay_has_focus():
		return false
	var att := String(_row_for(me, gun.id).get("optic", ""))
	var zooms: Array = (ATTACHMENTS.get(att, {}) as Dictionary).get("zooms", [])
	if zooms.size() < 2:
		return false
	_zoom_pick[att] = (int(_zoom_pick.get(att, 0)) + 1) % zooms.size()
	_toast("+%s: %sx" % [String(ATTACHMENTS[att].name), _num(_optic_zoom(att))])
	return true


# The magnification of an optic now: the "zooms" entry picked, otherwise its "zoom" (0: the game's).
func _optic_zoom(att: String) -> float:
	var def: Dictionary = ATTACHMENTS.get(att, {})
	var zooms: Array = def.get("zooms", [])
	if zooms.is_empty():
		return float(def.get("zoom", 0.0))
	return float(zooms[clampi(int(_zoom_pick.get(att, 0)), 0, zooms.size() - 1)])


# v0.17: which optic is fitted on this gun for this player ("" none). The bundled AR-15 asks, so its
# own EOTech, magnifier, zoom and hint stand down while an optic is on it.
func optic_fitted(player: Node, gun: StringName) -> String:
	if player == null or not is_instance_valid(player):
		return ""
	return String(_row_for(player, gun).get("optic", ""))


# v0.17: the key hints for the gun in hand, the way the AR-15 shows its zoom: the laser's switch and
# an optic's zoom switch, each only when that is fitted.
func _tick_hints() -> void:
	if _key_hints == null or not is_instance_valid(_key_hints):
		return
	var rows: Array = []
	var me := _local_player()
	var gun := _drawn_gun(me)
	if gun != null:
		if has_gunsmith(gun.id):
			rows.append({"key": MENU_KEY, "text": "Attachments"})   # v0.23 (jo)
		if inspect != null and inspect.get(&"key") != KEY_NONE and bool(inspect.call(&"has", gun.id)):
			rows.append({"key": inspect.get(&"key"), "text": "Inspect"})      # v0.38.0: every gun that has one, not only those parts fit on
		var row := _row_for(me, gun.id)
		if String(row.get("laser", "")) != "":
			var thing := "Light" if String((ATTACHMENTS.get(String(row.laser), {}) as Dictionary).get("beam", "")) == "light" else "Laser"
			rows.append({"key": LASER_KEY, "text": thing + (" off" if _laser_on else " on")})
		var optic := String(row.get("optic", ""))
		var zooms: Array = (ATTACHMENTS.get(optic, {}) as Dictionary).get("zooms", [])
		if zooms.size() > 1:
			var i := clampi(int(_zoom_pick.get(optic, 0)), 0, zooms.size() - 1)
			var next := float(zooms[(i + 1) % zooms.size()])
			rows.append({"key": ZOOM_KEY, "text": "Zoom in" if next > float(zooms[i]) else "Zoom out"})
	_key_hints.call(&"set_rows", rows)


# Every frame: the local player's switch, aim and the home-made laser's drop-outs (sent to the
# host when they change), the host's "noticed sooner", and every player's beam and dot.
func _tick_lasers(delta: float) -> void:
	if not is_inside_tree():
		return
	var now := Time.get_ticks_msec() / 1000.0
	var me := _local_player()
	if me != null:
		var gun := _drawn_gun(me)
		var att := String(_row_for(me, gun.id).get("laser", "")) if gun != null else ""
		if att != "" and bool((ATTACHMENTS[att] as Dictionary).get("flicker", false)):
			if _drop_next <= 0.0:
				_drop_next = now + randf_range(6.0, 14.0)
			elif now >= _drop_next:
				_drop_until = now + 1.0             # out for a second
				_drop_next = now + 1.0 + randf_range(6.0, 14.0)
		else:
			_drop_until = 0.0                   # v0.36.0: another laser doesn't cut out because that one did
		_tick_handling(me, delta)
		var hand_now: Variant = me.get(&"hand")
		_recoil.tick(me, delta, is_instance_valid(hand_now) and bool((hand_now as Object).get(&"_aiming")))
		_tick_optic(me, delta)
		var hand: Variant = me.get(&"hand")
		# aiming counts once the gun is up (the hand's aim-in done: a slower stock delays it)
		var aim := is_instance_valid(hand) and bool((hand as Object).get(&"_aiming")) \
				and float((hand as Object).get(&"_aim_t")) >= 0.95
		var on := _laser_on and now >= _drop_until
		var optic := gun != null and has_optic_local(me, gun.id)     # v0.21: aimed with an optic = tighter
		if on != bool(_my_live.get("on", true)) or aim != bool(_my_live.get("aim", false)) \
				or optic != bool(_my_live.get("optic", false)):
			if on != bool(_my_live.get("on", true)):
				_table_sent = ""
			var live := {"on": on, "aim": aim, "optic": optic}
			_my_live = live
			_shot_cache.clear()
			if not _is_host() and _online():
				_rpc_live.rpc_id(NetUtil.SERVER_ID, on, aim, optic)
	if _is_host():
		_tick_noticed(delta)
	# v0.36.0: after the gun views have moved this frame, so the light stays on the gun
	if _laser_late == null:
		_laser_late = LateTick.new()
		_laser_late.name = "LaserLate"
		_laser_late.process_priority = SightLine.LATE + 1
		add_child(_laser_late)
	_laser_late.what = func(_d: float) -> void: _draw_beams(Time.get_ticks_msec() / 1000.0)
	for node: Node in get_tree().get_nodes_in_group(&"player"):      # v0.37.0: a bipod's legs swing down when its owner crouches and stays still
		var gun := _drawn_gun(node) if is_instance_valid(node) else null
		if gun == null or _braced_by(_row_for(node, gun.id)).is_empty():
			continue
		var down := "net_state" in node and int(node.get(&"net_state")) == STILL_CROUCH
		for host: Node3D in _mag_hosts(node, gun.id):
			var pod: Variant = (host.get_meta(BIPOD_META) if host.has_meta(BIPOD_META) else null)
			if pod is Bipod:
				(pod as Bipod).swing(down, delta)


func _draw_beams(now: float) -> void:
	var seen := {}
	for node: Node in get_tree().get_nodes_in_group(&"player"):
		if not is_instance_valid(node) or not (node is Node3D):
			continue
		var id := node.get_instance_id()
		var shot := _beam_of(node, now)
		if shot.is_empty():
			continue
		seen[id] = true
		_show_beam(id, shot)
	for id: Variant in _beams.keys():
		if not seen.has(id):
			var b: Dictionary = _beams[id]
			if is_instance_valid(b.root):
				(b.root as Node3D).visible = false


# Where this player's laser shines now: {from, to, hit, color, alpha, readout, dist}; {} if no beam.
func _beam_of(player: Node, now: float) -> Dictionary:
	var gun := _drawn_gun(player)
	if gun == null:
		return {}
	var att := String(_row_for(player, gun.id).get("laser", ""))
	if att == "":
		return {}
	var def: Dictionary = ATTACHMENTS[att]
	var local := bool(player.get(&"is_local"))
	var own_only := String(def.get("beam", "seen")) == "self"
	if own_only and not local:
		return {}                       # infrared: only its owner sees it
	var on := bool(_live_of(player).get("on", true))
	var id := player.get_instance_id()
	if not on:
		_lit_since.erase(id)
	elif not _lit_since.has(id):
		_lit_since[id] = now
	var on_for := now - float(_lit_since.get(id, now))
	var power := clampf(on_for / 0.09, 0.15, 1.0) if on else 0.0        # v0.36.0: comes up, not just appears
	if on and bool(def.get("flicker", false)):
		power = LaserLook.sputter(now, float(int(player.get(&"peer_id"))), on_for)
	var color_name := laser_color_of(player, gun.id)
	var model: Node3D = null
	var scoped := false
	for host: Node3D in _mag_hosts(player, gun.id):
		var info: Dictionary = host.get_meta(LASER_META, {})
		if info.is_empty() or not is_instance_valid(info.get("model")):
			continue
		var m := info.model as Node3D
		if not m.is_visible_in_tree():
			# v0.36.0: a scope's picture hides the gun, but its dot is still out there
			if not (local and host.is_visible_in_tree() and _is_fp_view(player, host)):
				continue
			scoped = true
		_tint_laser(host, color_name, power > 0.2)
		model = m
		break
	if not on:
		_beam_note(player, "%s: laser off" % gun.id)
		return {}
	if model == null or not player.has_method(&"aim_origin"):
		_beam_note(player, "%s: no beam - the laser model isn't showing on the gun (%d gun models looked at)" % [gun.id, _mag_hosts(player, gun.id).size()])
		return {}
	var from := model.global_transform * (def.get("emit", Vector3.ZERO) as Vector3)
	var eye: Vector3 = player.call(&"aim_origin")
	var aim_dir: Vector3 = player.call(&"aim_direction")
	var dir := aim_dir.normalized()
	if not scoped:                      # through a scope the sight and the laser move as one: it stays in the middle
		dir = _laser_dir(player, gun.id, att, model, dir, local, now)
	var to := eye + dir * LASER_REACH
	var hit := false
	var normal := Vector3.ZERO
	var world := (player as Node3D).get_world_3d()
	if world != null:
		var q := PhysicsRayQueryParameters3D.create(eye, to)
		q.collision_mask = Projectile.HIT_MASK
		if player is CollisionObject3D:
			q.exclude = [(player as CollisionObject3D).get_rid()]
		var res := world.direct_space_state.intersect_ray(q)
		if not res.is_empty():
			to = res.position
			normal = res.normal
			hit = true
	_beam_note(player, "%s: beam on (%s, from %s, %s)" % [gun.id, att, String(model.get_parent().get_parent().name) if model.get_parent() != null and model.get_parent().get_parent() != null else "?",
		"dot at %.0f m" % eye.distance_to(to) if hit else "nothing hit within %d m" % int(LASER_REACH)])
	var dist := eye.distance_to(to)
	var readout := local and bool(def.get("readout", false))
	var text := ("%d m" % roundi(dist)) if hit else "-- m"
	if readout:
		_laser_screen(model, text.replace(" ", "\n"))
	var lamp := {}
	if def.has("lamp"):                 # v0.37.0: a flashlight, or a laser with one
		lamp = {"from": from if scoped else model.global_transform * (def.lamp as Vector3), "dir": dir, "reach": dist if hit else 999.0, "power": power, "own": local, "scoped": scoped}
	if String(def.get("beam", "")) == "light":
		return {"lamp": lamp, "only_lamp": true}
	return {"lamp": lamp, "from": from, "to": to, "normal": normal, "hit": hit, "dist": dist, "power": power, "scoped": scoped,
		"color": IR_COLOR if own_only else (LASER_COLORS.get(color_name, Color.RED) as Color),
		"kind": LaserLook.IR if own_only else (LaserLook.HOME if bool(def.get("flicker", false)) else LaserLook.PLAIN),
		"readout": readout, "text": text, "bright": float(def.get("bright", 1.0))}


# v0.36.0: where the laser points. Held still it is on what you aim at; then it goes wherever the gun goes: the kick of a
# shot, a reload, drawing it, running, swaying. (Shots still go where you aim, as in the game.)
func _laser_dir(player: Node, gun: StringName, att: String, model: Node3D, aim: Vector3, local: bool, now: float) -> Vector3:
	var id := player.get_instance_id()
	var key := "%s|%s|%d" % [gun, att, model.get_instance_id()]
	var state: Dictionary = _laser_pose.get(id, {})
	if String(state.get("key", "")) != key:
		state = {"key": key}
		_laser_pose[id] = state
	var t := 0.0
	var calm := not (player.has_method(&"is_reloading") and bool(player.call(&"is_reloading")))
	if local:
		var hand: Variant = player.get(&"hand")
		if is_instance_valid(hand) and hand is Object:
			t = clampf(float((hand as Object).get(&"_aim_t")), 0.0, 1.0)
		for view: Variant in _fp_views.get(id, []):
			if is_instance_valid(view) and (view as Node).is_ancestor_of(model):
				if (view as Object).has_method(&"ads_weight") and float((view as Object).call(&"ads_weight")) >= 0.0:
					t = clampf(float((view as Object).call(&"ads_weight")), 0.0, 1.0)
				if (view as Object).has_method(&"is_busy") and bool((view as Object).call(&"is_busy")):
					calm = false
	return LaserLook.follow(state, model.global_transform.basis, aim, t, calm, local, now)


func _is_fp_view(player: Node, host: Node3D) -> bool:
	for view: Variant in _fp_views.get(player.get_instance_id(), []):
		if is_instance_valid(view) and view == host:
			return true
	return false


# v0.36.0: the rangefinder's little screen shows the distance too.
func _laser_screen(model: Node3D, text: String) -> void:
	var label := model.get_node_or_null(^"GAScreen") as Label3D
	if label == null:
		label = Label3D.new()
		label.name = "GAScreen"
		label.position = Vector3(0.0, -0.0223, -0.0538)      # models/laser/rangefinder.glb: in front of its screen
		label.basis = Basis(Vector3.UP, PI) * Basis(Vector3.BACK, PI * 0.5)     # it hangs on the gun's left side: turned upright
		label.pixel_size = 0.00030
		label.font_size = 34
		label.line_spacing = -10.0
		label.outline_size = 0
		label.modulate = Color(0.02, 0.10, 0.04)
		label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
		model.add_child(label)
	if label.text != text:
		label.text = text


# The local player's beam: a log line when what it does changes (to find why one doesn't show).
func _beam_note(player: Node, text: String) -> void:
	if not bool(player.get(&"is_local")):
		return
	var cut := text.split(", dot at")[0].split(", nothing hit")[0]
	if cut == _beam_said:
		return
	_beam_said = cut
	_log("laser: " + text)


func _show_beam(id: int, shot: Dictionary) -> void:
	var b: Dictionary = _beams.get(id, {})
	if b.is_empty() or not is_instance_valid(b.get("root")):
		b = LaserLook.make(_beam_root())
		_beams[id] = b
	var cam := (b.root as Node3D).get_viewport().get_camera_3d()
	if bool(shot.get("only_lamp", false)):
		LaserLook.dark(b)
	else:
		LaserLook.show(b, shot, cam)
	if (shot.get("lamp", {}) as Dictionary).is_empty():
		LampLook.off(b)
	else:
		LampLook.show(b, shot.lamp, cam, get_process_delta_time())


# Beams and dots live in the game's own 3D world (next to the player, inside the game's viewport):
# under this mod's node they were in the window's world, which the game never shows (v0.9.1).
func _beam_root() -> Node:
	var me := _local_player()
	var world: Node = me.get_parent() if me != null and is_instance_valid(me) else null
	if world == null:
		world = self
	var r := world.get_node_or_null(^"GALasers")
	if r == null:
		r = Node3D.new()
		r.name = "GALasers"
		world.add_child(r)
		_log("laser: beams drawn in %s" % String(world.get_path()))
	return r


const BIPOD_META := &"ga_bipod"

# v0.37.0: the two folding legs of a bipod (models/grip/bipod.glb): from along the barrel to standing on the ground.
class Bipod extends RefCounted:
	const HINGE := Vector3(0.0, -0.0175, 0.004)
	var _legs: Array = []               # [node, its place in the file, 1 left / -1 right]
	var _t := 0.0

	func _init(model: Node3D) -> void:
		for n: Node in model.find_children("leg_*", "Node3D", true, false):
			_legs.append([n, (n as Node3D).transform, 1.0 if String(n.name).begins_with("leg_L") else -1.0])

	func swing(down: bool, delta: float) -> void:
		var to := move_toward(_t, 1.0 if down else 0.0, delta / (0.28 if down else 0.2))
		if to == _t:
			return
		_t = to
		var s := _t * _t * (3.0 - 2.0 * _t)
		for leg: Array in _legs:
			if is_instance_valid(leg[0]):
				var b := Basis(Vector3.BACK, float(leg[2]) * deg_to_rad(17.0) * s) * Basis(Vector3.RIGHT, deg_to_rad(78.0) * s)
				(leg[0] as Node3D).transform = Transform3D(b, HINGE - b * HINGE) * (leg[1] as Transform3D)


# The laser's lens in its colour (glowing), on one gun model.
func _tint_laser(host: Node, color_name: String, lit := true) -> void:
	var info: Dictionary = host.get_meta(LASER_META, {})
	if info.is_empty() or String(info.get("tint", "")) == color_name + ("" if lit else "|off") or not is_instance_valid(info.get("model")):
		return
	info["tint"] = color_name + ("" if lit else "|off")
	host.set_meta(LASER_META, info)
	if not laser_has_color(String(info.get("att", ""))):
		return
	var key := "lens|" + color_name + ("" if lit else "|off")      # v0.36.0: dark while it's off or cuts out
	if not _retro_cache.has(key):
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var tint: Color = LASER_COLORS.get(color_name, Color.RED)
		mat.albedo_color = tint.lightened(0.25) if lit else tint.darkened(0.82)
		_retro_cache[key] = mat
	for node: Node in (info.model as Node).find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			if src != null and src.resource_name.to_lower() == "lens":
				mi.set_surface_override_material(i, _retro_cache[key])


# Host: police and gang members near a player whose laser makes them "noticed" sooner see further
# and take less time to notice (x the factor), put back when no such laser is near.
func _tick_noticed(delta: float) -> void:
	_notice_t -= delta
	if _notice_t > 0.0:
		return
	_notice_t = 0.25
	var spots: Array = []
	for node: Node in get_tree().get_nodes_in_group(&"player"):
		var gun := _drawn_gun(node)
		if gun == null or not (node is Node3D):
			continue
		var st := _stats_for(node, gun.id)
		var f := float(st.get("noticed", 1.0))
		if bool(_live_of(node).get("aim", false)):
			f *= float(st.get("aim_noticed", 1.0))     # a scope's glint while aiming
		if f > 1.0001:
			spots.append([(node as Node3D).global_position, f])
	var want := {}
	if not spots.is_empty():
		for n: Node in get_tree().get_nodes_in_group(Npc.GROUP):
			if not (n is PoliceNpc or n is GangNpc) or not (n is Node3D):
				continue
			var pos := (n as Node3D).global_position
			var best := 1.0
			for s: Array in spots:
				if pos.distance_to(s[0] as Vector3) <= NOTICE_RADIUS:
					best = maxf(best, float(s[1]))
			if best > 1.0:
				want[n.get_instance_id()] = [n, best]
	for id: Variant in _noticed.keys():
		if not want.has(id):
			_unnotice(id)
	for id: Variant in want:
		var n: Node = want[id][0]
		var f := float(want[id][1])
		var was: Dictionary = _noticed.get(id, {})
		if was.is_empty():
			was = {"npc": n, "range": float(n.get(&"sight_range")), "secs": float(n.get(&"notice_seconds")), "f": 1.0}
		if is_equal_approx(float(was.f), f):
			continue
		was["f"] = f
		_noticed[id] = was
		n.set(&"sight_range", float(was.range) * f)
		n.set(&"notice_seconds", float(was.secs) / f)


func _unnotice(id: Variant) -> void:
	var was: Dictionary = _noticed.get(id, {})
	_noticed.erase(id)
	if was.is_empty() or not is_instance_valid(was.get("npc")):
		return
	var n := was.npc as Node
	n.set(&"sight_range", float(was.range))
	n.set(&"notice_seconds", float(was.secs))


# A laser on a gun model: on the left of a long gun's handguard (at its bore line), under a pistol's
# barrel, a little way back from the muzzle.
func _fit_laser(host: Node3D, fp: bool, gun: StringName, item: ItemData, att: String) -> bool:
	var m: Dictionary = _models.get(att, {})
	if m.is_empty():
		return true
	var profile := _profile_of(gun)
	var kind := _kind_of(item, profile)
	var fr := _mag_frame(host, fp, gun)
	if fr.is_empty():
		_err("%s: no place for a laser found on the %s" % [gun, "first-person view" if fp else "held gun"])
		return false
	var key := "%s|%s|laser" % [gun, "fp" if fp else "held"]
	if not _mag_spots.has(key):
		_mag_spots[key] = _laser_guess(fr, kind) if not profile.has("laser_spot") else {"forward": fr.f, "up": -(fr.down as Vector3),
			"origin": (fr.m as Vector3) + ((fr.down as Vector3) * float(profile.laser_spot[0]) - (fr.f as Vector3) * float(profile.laser_spot[1])) * float(fr.length)}      # v0.38.0: [under the bore line, behind the muzzle], shares of the length
	var spot: Dictionary = _mag_spots[key]
	if spot.is_empty():
		_err("%s: no place for a laser found on the %s" % [gun, "first-person view" if fp else "held gun"])
		return false
	var parent: Node3D = fr.space
	if not parent.is_inside_tree():
		return false
	var holder := _holder(parent, spot.origin as Vector3, spot.forward as Vector3, spot.up as Vector3)
	holder.name = "GALaser"
	var model := (m.scene as Node3D).duplicate() as Node3D
	model.name = "Model"
	var k := _length_of(att, item, profile) / maxf(float(m.length), 0.000001)
	model.transform = Transform3D(Basis().scaled(Vector3.ONE * k), Vector3.ZERO)
	holder.add_child(model)
	_style(model, GAME_LOOK and bool(profile.get("game_look", true)))
	parent.add_child(holder)
	_own(host, holder)
	var key2 := key + "|" + att
	if not _mag_spots.has(key2):
		_mag_spots[key2] = {"off": _laser_gap(host, fp, fr, holder, model)}
	holder.position += holder.basis.y.normalized() * float((_mag_spots[key2] as Dictionary).off)
	host.set_meta(LASER_META, {"model": model, "att": att, "tint": ""})
	return true


# v0.34.0: how far a laser has to go towards the gun (in the gun's units; less than 0: away from it) for its foot to sit
# on the gun's real surface, a little way in. Placed by the gun's corners alone it was up to 4 mm off, or 12 mm inside.
func _laser_gap(host: Node3D, fp: bool, fr: Dictionary, holder: Node3D, model: Node3D) -> float:
	var space := fr.space as Node3D
	var up := holder.basis.y.normalized()        # into the gun
	var f := (fr.f as Vector3).normalized()
	var side := f.cross(up).normalized()
	var o := holder.position
	var gs := space.global_transform.basis.get_scale()
	var mm := 0.001 / maxf((absf(gs.x) + absf(gs.y) + absf(gs.z)) / 3.0, 0.000001)
	var pts := PackedVector3Array()
	var top := -INF
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		var xf := space.global_transform.affine_inverse() * mi.global_transform
		for p: Vector3 in mi.mesh.get_faces():
			var q := xf * p - o
			pts.append(Vector3(q.dot(f), q.dot(up), q.dot(side)))
			top = maxf(top, q.dot(up))
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for q: Vector3 in pts:
		if q.y >= top - 3.0 * mm:
			lo = lo.min(q)
			hi = hi.max(q)
	if lo.x >= hi.x or lo.z >= hi.z:
		return 0.0
	var mid := (lo + hi) * 0.5
	var at := -INF
	for v: float in _underside_cuts(_gun_points(host, fp, space, true), o + f * mid.x + side * mid.z, f, -up,
			(hi.z - lo.z) * 0.5, 0.0, (hi.x - lo.x) * 0.5)[1]:
		at = maxf(at, v)
	if at == -INF:
		return 0.0
	var gap := -top - at                          # the foot is this far off the surface
	if gap > -0.5 * mm:
		return minf(gap + 1.0 * mm, 15.0 * mm)
	return gap + 4.0 * mm if gap < -6.0 * mm else 0.0


func _laser_guess(fr: Dictionary, kind: String) -> Dictionary:
	var pts: PackedVector3Array = fr.pts
	var m: Vector3 = fr.m
	var f: Vector3 = fr.f
	var down: Vector3 = fr.down
	var length := float(fr.length)
	var side := f.cross(down).normalized()      # the gun's left (the side a first-person view shows)
	var t := length * (0.2 if kind == "pistol" else 0.34)
	var win := length * 0.04
	while win < length * 0.2 and not Array(pts).any(func(p: Vector3) -> bool: return absf(-(p - m).dot(f) - t) <= win):
		win += length * 0.02                    # v0.37.0: a long flat frame has no corners right there (Duty Pistol)
	var d_top := INF
	var d_bot := -INF
	var reach_all := -INF
	var at_bore: Array[float] = []
	for p: Vector3 in pts:
		var q := p - m
		if absf(-q.dot(f) - t) > win:
			continue
		var d := q.dot(down)
		d_top = minf(d_top, d)
		d_bot = maxf(d_bot, d)
		reach_all = maxf(reach_all, q.dot(side))
		if absf(d) <= length * 0.035:
			at_bore.append(q.dot(side))     # at the bore line (not a sight or a magazine flare)
	if d_bot == -INF:
		return {}
	if kind == "pistol":
		return {"origin": m - f * t + down * d_bot, "forward": f, "up": -down}
	var reach := reach_all
	if at_bore.size() >= 8:
		at_bore.sort()
		reach = at_bore[int(at_bore.size() * 0.92)]   # the side of the handguard, past a stray bit
	var depth := clampf(0.0, d_top, d_bot)
	return {"origin": m - f * t + down * depth + side * reach, "forward": f, "up": -side}


# ---- STOCKS -----------------------------------------------------------------------------------------
# A long gun's stock is everything behind its receiver, a little way behind the pistol grip (found
# from the gun's shape, like the magazine): cut out of the gun's model and the new stock put in its
# place at the same length, on the bore line. A pistol's goes on the back of its frame, as long as
# the pistol. The recoil pad goes on the back of the gun's own stock, sized to the butt's height.

func _fit_stock(host: Node3D, fp: bool, gun: StringName, item: ItemData, att: String) -> bool:
	var m: Dictionary = _models.get(att, {})
	if m.is_empty():
		return true
	var profile := _profile_of(gun)
	var kind := _kind_of(item, profile)
	var def: Dictionary = ATTACHMENTS[att]
	var mount := "butt" if String(def.get("mount", "")) == "butt" else ("rear" if kind == "pistol" else "replace")
	var fr := _mag_frame(host, fp, gun)
	if fr.is_empty():
		_err("%s: no place for a stock found on the %s" % [gun, "first-person view" if fp else "held gun"])
		return false
	if mount == "replace" and profile.has("stock_point"):
		return _fit_own_stock(host, fp, profile, m, att, fr.space as Node3D)
	var key := "%s|%s|stock|%s" % [gun, "fp" if fp else "held", mount]
	if not _mag_spots.has(key):
		_mag_spots[key] = _stock_guess(fr, kind, mount, float(STOCK_SLICE.get(gun, 0.0)), float(STOCK_SLICE_ABOVE.get(gun, INF)))
		if not (_mag_spots[key] as Dictionary).is_empty():
			_log("%s: stock (%s) placed from the gun's shape (%s)" % [gun, mount, "first person" if fp else "held"])
	var spot: Dictionary = _mag_spots[key]
	if spot.is_empty():
		_err("%s: no place for a stock found on the %s" % [gun, "first-person view" if fp else "held gun"])
		return false
	var parent: Node3D = fr.space
	if not parent.is_inside_tree():
		return false
	var gs := parent.global_transform.basis.get_scale()
	var sc := maxf((absf(gs.x) + absf(gs.y) + absf(gs.z)) / 3.0, 0.000001)
	var size_m := float(def.get("butt_height", 0.0)) if mount == "butt" else float(m.length)
	var k := float(spot.span) * sc / maxf(size_m, 0.000001) * float(profile.get("size", 1.0))
	var origin := spot.origin as Vector3
	var cuts: Array = _region_cuts(host, fp, parent, spot.cut as Dictionary) if mount == "replace" and spot.has("cut") else []
	if mount == "replace" and spot.has("cut") and String((spot.cut as Dictionary).kind) == "slice":
		for cut: Variant in cuts:
			if (cut[1] as Mesh).has_meta(&"ga_end"):          # the middle of the sawn end, a little way in
				origin = (cut[1] as Mesh).get_meta(&"ga_end") as Vector3 + ((spot.forward as Vector3) + (spot.up as Vector3)) * float(spot.span) * 0.05
	var holder := _holder(parent, origin, spot.forward as Vector3, spot.up as Vector3)
	holder.name = "GAStock"
	if (profile.get("builtin_shown", []) as Array).has("stock"):
		holder.set_meta(&"ga_paint", true)       # v0.38.0: part of the gun, so skins go on it (skins.gd)
	var model := (m.scene as Node3D).duplicate() as Node3D
	model.name = "Model"
	model.transform = Transform3D(Basis().scaled(Vector3.ONE * k), Vector3.ZERO)
	holder.add_child(model)
	_style(model, GAME_LOOK and bool(profile.get("game_look", true)))
	parent.add_child(holder)
	_own(host, holder)
	if mount == "replace" and spot.has("cut"):
		var meshes: Array = host.get_meta(MESH_META, [])
		for cut: Variant in cuts:
			var mi := cut[0] as MeshInstance3D
			meshes.append([mi, mi.mesh])
			mi.mesh = cut[1] as Mesh
		host.set_meta(MESH_META, meshes)
	return true


# v0.17 (SMG): a gun that says where its own stock is ("stock_point": the front of the stock's top line,
# "stock_span": its length, in the fp_model / held_model's units; "stock_hide": its stock's mesh names).
# A fitted stock takes that one's place: same place, same line, same length, and the gun's own is hidden.
func _fit_own_stock(host: Node3D, fp: bool, profile: Dictionary, m: Dictionary, att: String, space: Node3D) -> bool:
	var model_name := String(profile.get("fp_model" if fp else "held_model", ""))
	var gun_model: Node3D = host.find_child(model_name, true, false) as Node3D if model_name != "" else null
	if gun_model == null or space == null or not space.is_inside_tree() or not gun_model.is_inside_tree():
		_err("%s: its own stock's place not found (%s)" % [att, "first person" if fp else "held"])
		return false
	var spot := _optic_point(host, fp, {"fp_model": profile.get("fp_model", ""), "held_model": profile.get("held_model", ""),
		"optic_point": profile.stock_point, "muzzle_axis": profile.get("muzzle_axis", Vector3.FORWARD),
		"grip_up": profile.get("grip_up", Vector3.UP)}, space)
	if spot.is_empty():
		return false
	var gs := gun_model.global_transform.basis.get_scale()
	var world := float(profile.get("stock_span", 0.25)) * (absf(gs.x) + absf(gs.y) + absf(gs.z)) / 3.0
	var k := world / maxf(float(m.length), 0.000001)
	var holder := _holder(space, spot.origin as Vector3, spot.forward as Vector3, spot.up as Vector3)
	holder.name = "GAStock"
	var model := (m.scene as Node3D).duplicate() as Node3D
	model.name = "Model"
	# the stock model's top line (its highest point) on the gun's stock's top line
	model.transform = Transform3D(Basis().scaled(Vector3.ONE * k), Vector3(0.0, -_top_of(m.scene as Node3D) * k, 0.0))
	holder.add_child(model)
	_style(model, GAME_LOOK and bool(profile.get("game_look", true)))
	space.add_child(holder)
	_own(host, holder)
	_hide_named(host, gun_model, profile.get("stock_hide", []))
	return true


# Hides the gun's own parts with these names ("*" at the end: any name that starts so), until _clear().
func _hide_named(host: Node3D, gun_model: Node3D, words: Array) -> void:
	var hidden: Array = host.get_meta(HIDDEN_META, [])
	for node: Node in gun_model.find_children("*", "MeshInstance3D", true, false):
		var low := String(node.name).to_lower().replace(".", "_")
		for word: Variant in words:
			if (low == String(word) or (String(word).ends_with("*") and low.begins_with(String(word).trim_suffix("*")))) and (node as Node3D).visible and not _is_ours(node, host):
				(node as Node3D).visible = false
				hidden.append(node)
	_set_hidden(host, hidden)


# The highest point (y) of a model's meshes, in the model's own space.
func _top_of(scene: Node3D) -> float:
	var top := -INF
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		var xf := Transform3D.IDENTITY
		var at: Node = mi
		while at != null and at != scene:
			if at is Node3D:
				xf = (at as Node3D).transform * xf
			at = at.get_parent()
		var box := xf * mi.mesh.get_aabb()
		top = maxf(top, box.end.y)
	return top if top > -INF else 0.0


# v0.33.0: the game's Shotgun is one mesh whose wooden stock has corners only at its ends, so taking out whole
# triangles left it all on. It is sawn through behind the hand instead, this share of the way from the muzzle to
# the butt, and the new stock goes on the end.
const STOCK_SLICE := {&"shotgun": 0.785, &"rifle": 0.729}
const STOCK_SLICE_ABOVE := {&"rifle": 0.09}     # v0.34.0: only what is no lower than this under the bore (not its pistol grip)

# Where a stock goes: {origin, forward, up, span (gun units: its length, or the butt's height), cut}.
func _stock_guess(fr: Dictionary, kind: String, mount: String, slice := 0.0, above := INF) -> Dictionary:
	var pts: PackedVector3Array = fr.pts
	var m: Vector3 = fr.m
	var f: Vector3 = fr.f
	var down: Vector3 = fr.down
	var length := float(fr.length)
	if mount == "replace" and slice > 0.0:
		var a0 := INF
		var a1 := -INF
		for p: Vector3 in pts:
			a0 = minf(a0, -(p - m).dot(f))
			a1 = maxf(a1, -(p - m).dot(f))
		var at := lerpf(a0, a1, slice)
		return {"origin": m - f * at, "forward": f, "up": -down, "span": a1 - at,
			"cut": {"kind": "slice", "m": m, "f": f, "down": down, "t0": at, "dlim": above * length, "t1": (slice + 0.05) * length}}
	if mount == "rear":
		# v0.33.0: a pistol's goes on the rearmost part of its frame, a little way into it. Before, it was put on
		# the bore line as far back as the hammer or the frame's tang reaches: behind the slide, in the air.
		const ROWS := 12
		var back: Array[float] = []
		for i in ROWS:
			back.append(-INF)
		var lo := length * 0.03
		var hi := length * 0.22
		for p: Vector3 in pts:
			var q := p - m
			var i := int(floorf((q.dot(down) - lo) / (hi - lo) * ROWS))
			if i >= 0 and i < ROWS:
				back[i] = maxf(back[i], -q.dot(f))
		var far := -INF
		for v: float in back:
			far = maxf(far, v)
		if far > length * 0.5:
			for i in ROWS:
				if back[i] >= far - length * 0.012:       # the highest part of it that reaches that far
					var d := lo + (float(i) + 0.5) * (hi - lo) / ROWS
					return {"origin": m - f * (far - length * 0.03) + down * d, "forward": f, "up": -down, "span": length * 0.9}
	const BINS := 48
	var bottom: Array[float] = []
	for i in BINS:
		bottom.append(-INF)
	for p: Vector3 in pts:
		var q := p - m
		var i := clampi(int(-q.dot(f) / length * BINS), 0, BINS - 1)
		bottom[i] = maxf(bottom[i], q.dot(down))
	for i in range(1, BINS):
		if bottom[i] == -INF:
			bottom[i] = bottom[i - 1]
	var first := int(BINS * 0.15)
	var rear: Array[float] = []
	for i in range(first, BINS):
		if bottom[i] != -INF:
			rear.append(bottom[i])
	if rear.size() < 4:
		return {}
	rear.sort()
	var base: float = rear[rear.size() / 4]
	var span := maxf(rear[rear.size() - 1] - base, 0.000001)
	var grip := -1
	for i in range(first, BINS):
		var left := bottom[i - 1] if i > first else -INF
		var right := bottom[i + 1] if i < BINS - 1 else -INF
		if bottom[i] > left and bottom[i] >= right and bottom[i] - base >= span * 0.25:
			if kind == "pistol" or (i >= int(BINS * 0.35) and i <= int(BINS * 0.8)):
				grip = i                # the rearmost one that isn't the stock: the pistol grip
	var bin_t := length / BINS
	var t_s := length - length * 0.04   # (butt / pistol: the back end)
	if mount == "replace":
		t_s = (float(grip) + 0.5) * bin_t + length * 0.08 if grip >= 0 else length * 0.7
		t_s = clampf(t_s, length * 0.55, length * 0.85)
	# the receiver's (or butt's) height just in front of t_s, above the grip
	var win0 := t_s - length * (0.04 if mount != "butt" else 0.0)
	var win1 := t_s if mount != "butt" else length
	var d_top := INF
	var d_bot := -INF
	for p: Vector3 in pts:
		var q := p - m
		var t := -q.dot(f)
		if t < win0 or t > win1:
			continue
		var d := q.dot(down)
		d_top = minf(d_top, d)
		if mount == "butt" or d <= base:
			d_bot = maxf(d_bot, d)
	if d_top == INF:
		return {}
	if d_bot == -INF:
		d_bot = base
	match mount:
		"butt":
			return {"origin": m - f * length + down * ((d_top + d_bot) * 0.5), "forward": f, "up": -down,
				"span": maxf(d_bot - d_top, length * 0.05)}
		"rear":
			var depth := clampf(0.0, d_top, d_bot)
			return {"origin": m - f * length + down * depth, "forward": f, "up": -down, "span": length * 0.9}
	var grip_deep := bottom[grip] - base if grip >= 0 else span
	# where the pistol grip ends: the first dip behind its deepest point (whatever hangs lower
	# behind that is the old stock and goes too)
	var t_far := t_s
	if grip >= 0:
		t_far = (float(grip) + 0.5) * bin_t + length * 0.2
		for j in range(grip + 1, BINS):
			if bottom[j] < base + grip_deep * 0.5:
				t_far = minf(t_far, float(j) * bin_t)
				break
	return {"origin": m - f * t_s + down * clampf(0.0, d_top, d_bot), "forward": f, "up": -down, "span": length - t_s,
		"cut": {"kind": "stock", "m": m, "f": f, "down": down, "t0": t_s, "dlim": base + grip_deep * 0.25,
			"t_far": t_far}}


# The local player: aiming in and out (the hand's zoom) and walking speed follow the stock on the gun
# in hand (aim_speed, move_speed). The game's own values are kept to put back.
func _tick_handling(me: Node, delta: float) -> void:
	var gun := _drawn_gun(me)
	var st := _stats_for(me, gun.id) if gun != null else {}
	var aim_f := clampf(float(st.get("aim_speed", 1.0)), 0.3, 3.0)
	var move_f := clampf(float(st.get("move_speed", 1.0)), 0.5, 1.5)
	var hand: Variant = me.get(&"hand")
	if is_instance_valid(hand) and hand is Object and "aim_in_speed" in (hand as Object):
		var h := hand as Object
		if not (h as Node).has_meta(AIM_BASE_META):
			(h as Node).set_meta(AIM_BASE_META, [float(h.get(&"aim_in_speed")), float(h.get(&"aim_out_speed"))])
		var b: Array = (h as Node).get_meta(AIM_BASE_META)
		if not is_equal_approx(float(h.get(&"aim_in_speed")), float(b[0]) * aim_f):
			h.set(&"aim_in_speed", float(b[0]) * aim_f)
			h.set(&"aim_out_speed", float(b[1]) * aim_f)
		# first person: the gun view's aim-in / aim-out animation that much faster too. 0.17.3: this
		# mod's own views aim with a spring (guns/ads_smooth.gd) that takes the speed, faster or
		# slower; other views (the game's animation can't be held back) only get faster
		var aiming := bool(h.get(&"_aiming"))
		if aiming != _was_aiming:
			_was_aiming = aiming
			_aim_boost_left = 0.35
		if gun != null:
			_aim_boost_left -= delta
			for view: Variant in _fp_views.get(me.get_instance_id(), []):
				if not is_instance_valid(view) or StringName((view as Object).call(&"_weapon_id")) != gun.id:
					continue
				var smooth: Variant = (view as Object).get(&"ads")
				if smooth is RefCounted and "aim_speed" in (smooth as Object):
					(smooth as Object).set(&"aim_speed", aim_f)
				elif _aim_boost_left > 0.0 and aim_f > 1.001 and (view as Node3D).is_visible_in_tree():
					var tree := (view as Object).get(&"_tree") as AnimationTree
					if tree != null and tree.active:
						tree.advance(delta * (aim_f - 1.0))
	if "walk_speed" in me:
		if not me.has_meta(MOVE_BASE_META):
			me.set_meta(MOVE_BASE_META, [float(me.get(&"walk_speed")), float(me.get(&"sprint_speed")), float(me.get(&"crouch_speed"))])
		var mb: Array = me.get_meta(MOVE_BASE_META)
		if not is_equal_approx(float(me.get(&"walk_speed")), float(mb[0]) * move_f):
			me.set(&"walk_speed", float(mb[0]) * move_f)
			me.set(&"sprint_speed", float(mb[1]) * move_f)
			me.set(&"crouch_speed", float(mb[2]) * move_f)


# Puts the game's own aim and walking speeds back (when the mod is removed).
func _restore_handling() -> void:
	var me := _local_player()
	if me == null:
		return
	if me.has_meta(MOVE_BASE_META):
		var mb: Array = me.get_meta(MOVE_BASE_META)
		me.set(&"walk_speed", float(mb[0]))
		me.set(&"sprint_speed", float(mb[1]))
		me.set(&"crouch_speed", float(mb[2]))
		me.remove_meta(MOVE_BASE_META)
	var hand: Variant = me.get(&"hand")
	if is_instance_valid(hand) and (hand as Node).has_meta(AIM_BASE_META):
		var b: Array = (hand as Node).get_meta(AIM_BASE_META)
		(hand as Node).set(&"aim_in_speed", float(b[0]))
		(hand as Node).set(&"aim_out_speed", float(b[1]))
		(hand as Node).remove_meta(AIM_BASE_META)


# ---- OPTICS -----------------------------------------------------------------------------------------
# On the gun: on top, over the middle of a rifle's raised sight (cut out of the gun's model) or a
# little behind the middle of a gun with none; on a pistol's slide; on a shotgun's receiver.
# The local player aiming with one: first person, the view is moved (like the ar15 mod's EOTech) so
# the line through the optic is the camera's; its reticle is drawn in the middle of the screen; the
# camera zooms ("zoom"), and turning is slowed by as much; a scope's picture fills the screen.

const OPTIC_META := &"ga_optic"          # host -> {"model", "att"}
const REST_META := &"ga_rest"            # first-person view -> [its own _rest_position, _rest_rotation]
const SCOPE_FROM := 0.9                  # a scope's picture shows from this much aimed in
const OVERLAY_DIST := 0.12               # metres in front of the camera (well past its near plane: at it, it flickered)
const MAX_LINEUP_DEG := 20.0             # bigger corrections are refused (logged): the game's aim pose stays
const MAX_LINEUP_M := 0.3
const OPTIC_MOUNT_HALF := 0.014          # v0.17: metres each side of the middle that an optic's mount stands on

const SightLine := preload("res://mods/gun_attachments/guns/sight_line.gd")
const RangeHands := preload("res://mods/gun_attachments/range_hands.gd")      # v0.37.0: you, on the gun range
const ScopeLook := preload("res://mods/gun_attachments/guns/scope_look.gd")   # v0.35.0: glass, reticles, scope pictures
const LateTick := preload("res://mods/gun_attachments/guns/late_tick.gd")
var _late: LateTick = null
var _optic_lines := {}                   # "gun|optic" -> SightLine (v0.33.0)
var _optic_view: Node3D = null           # the view moved for its optic
var _optic_hidden: Node3D = null         # the view model hidden behind a scope's picture
var _optic_hidden_part: Node3D = null    # and the optic model itself (v0.14.1)
var _overlay: MeshInstance3D = null
var _overlay_mat: ShaderMaterial = null
var _fov_cam: Camera3D = null
var _fov_target := 0.0                   # the camera's fov when it's drawn (0: the game's own)
var _look_last := Vector2.INF            # the player's turn and pitch last frame
var _pre_draw_on := false
var _optic_said := {}


func _fit_optic(host: Node3D, fp: bool, gun: StringName, item: ItemData, att: String) -> bool:
	var m: Dictionary = _models.get(att, {})
	if m.is_empty():
		return true
	var profile := _profile_of(gun)
	var kind := _kind_of(item, profile)
	var fr := _mag_frame(host, fp, gun)
	if fr.is_empty():
		_err("%s: no place for an optic found on the %s" % [gun, "first-person view" if fp else "held gun"])
		return false
	var parent: Node3D = fr.space
	if not parent.is_inside_tree():
		return false
	var gs := parent.global_transform.basis.get_scale()
	var sc := maxf((absf(gs.x) + absf(gs.y) + absf(gs.z)) / 3.0, 0.000001)
	var len_m := _length_of(att, item, profile)
	var key := "%s|%s|optic|%s" % [gun, "fp" if fp else "held", att]
	if not _mag_spots.has(key) and not profile.has("optic_point"):
		_mag_spots[key] = _optic_guess(fr, kind, len_m * 0.5 / sc, profile, _gun_points(host, fp, parent, true), OPTIC_MOUNT_HALF / sc)
		var found: Dictionary = _mag_spots[key]
		if not found.is_empty():
			_log("%s: optic placed on top (%s%s)" % [gun, "first person" if fp else "held",
				", its own sight cut out" if found.has("cut") else ""])
	var spot: Dictionary = _mag_spots.get(key, {})
	if profile.has("optic_point"):
		spot = _optic_point(host, fp, profile, parent)  # v0.17: the gun says where (the AR-15's rail)
	if spot.is_empty():
		_err("%s: no place for an optic found on the %s" % [gun, "first-person view" if fp else "held gun"])
		return false
	var holder := _holder(parent, spot.origin as Vector3, spot.forward as Vector3, spot.up as Vector3)
	holder.name = "GAOptic"
	var model := (m.scene as Node3D).duplicate() as Node3D
	model.name = "Model"
	var k := len_m / maxf(float(m.length), 0.000001)
	model.transform = Transform3D(Basis().scaled(Vector3.ONE * k), Vector3.ZERO)
	holder.add_child(model)
	var raise := float((profile.get("optic_raise", {}) as Dictionary).get(att, 0.0))
	if raise > 0.0:
		_raise_optic(holder, model, raise, k)
	_style(holder, GAME_LOOK and bool(profile.get("game_look", true)))
	parent.add_child(holder)
	_own(host, holder)
	var regions: Array = spot.get("cuts", [])
	if spot.has("cut"):
		regions = [spot.cut]
	if not regions.is_empty():
		var meshes: Array = host.get_meta(MESH_META, [])
		for region: Variant in regions:
			for cut: Variant in _region_cuts(host, fp, parent, region as Dictionary):
				var mi := cut[0] as MeshInstance3D
				var had := false        # a mesh cut twice: keep its own mesh to put back, cut the cut one again
				for pair: Variant in meshes:
					if (pair as Array)[0] == mi:
						had = true
				if not had:
					meshes.append([mi, mi.mesh])
				mi.mesh = cut[1] as Mesh
		host.set_meta(MESH_META, meshes)
	# the gun's own iron sights, where they are parts of their own (the game's first-person rifle:
	# Sights_Mesh, on the FrontSight / RearSight bones the cut above doesn't touch)
	var root: Node = host.get(&"_model") as Node if fp and host.get(&"_model") is Node else host
	var hidden: Array = host.get_meta(HIDDEN_META, [])
	var gone := 0
	var hide_words: Array = profile.get("optic_hide", [])
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var low := String(node.name).to_lower().replace(".", "_")
		var named := low.contains("sight") and not low.contains("scope")
		for word: Variant in hide_words:
			named = named or low.contains(String(word))
		if named and not _is_ours(node, host) and (node as Node3D).visible:
			(node as Node3D).visible = false
			hidden.append(node)
			gone += 1
	_set_hidden(host, hidden)
	if gone > 0 and not _optic_said.has("%s|%s" % [gun, fp]):
		_optic_said["%s|%s" % [gun, fp]] = true
		_log("%s: optic: the gun's own sight hidden (%d part%s, %s)" % [gun, gone, "" if gone == 1 else "s", "first person" if fp else "held"])
	var def: Dictionary = ATTACHMENTS.get(att, {})
	if def.has("glass_z"):
		var lit: MeshInstance3D = ScopeLook.reticle(String(def.get("reticle", "dot")), 1.0, def.get("tint", ScopeLook.RED))
		lit.name = "GAReticleGlass"
		lit.position = Vector3(0.0, float(def.get("eye", 0.03)), float(def.glass_z))
		model.add_child(lit)
	_style_glass(model, "clear" if def.has("glass_z") else "dirty" if String(def.get("reticle", "")) == "wire" else "lens")
	host.set_meta(OPTIC_META, {"model": model, "att": att})
	return true


# v0.35.0: the sight's glass gets a coat instead of a flat milky pane (guns/scope_look.gd).
func _style_glass(model: Node, kind: String) -> void:
	if not _glass_mats.has(kind):
		_glass_mats[kind] = ScopeLook.glass(kind)
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(i)
			if mat != null and mat.resource_name == "sightglass":
				mi.set_surface_override_material(i, _glass_mats[kind])

var _glass_mats := {}


# v0.35.0: a gun whose own top stands higher behind the sight than under it ("optic_raise" in its profile: metres, by
# optic): the sight goes up on a riser, so you see through all of its window.
func _raise_optic(holder: Node3D, model: Node3D, up: float, k: float) -> void:
	if _riser == null:
		_riser = _load_glb("models/optic/riser.glb")
	model.position.y += up
	if _riser == null:
		return
	var block := _riser.duplicate() as Node3D
	block.name = "Riser"
	block.scale = Vector3(k, up / 0.012, k)         # riser.glb is 12 mm high
	holder.add_child(block)

var _riser: Node3D = null


# v0.17: a gun that says where its optic goes ("optic_point", in its fp_model / held_model's units,
# forward "muzzle_axis", up "grip_up"): that spot in `space` (the frame the optic is put in).
func _optic_point(host: Node3D, fp: bool, profile: Dictionary, space: Node3D) -> Dictionary:
	var model_name := String(profile.get("fp_model" if fp else "held_model", ""))
	var model: Node3D = host.find_child(model_name, true, false) as Node3D if model_name != "" else null
	if model == null or not model.is_inside_tree() or not space.is_inside_tree():
		return {}
	var to_space := space.global_transform.affine_inverse() * model.global_transform
	var f := (profile.get("muzzle_axis", Vector3.FORWARD) as Vector3).normalized()
	var up := profile.get("grip_up", Vector3.UP) as Vector3
	return {"origin": to_space * (profile.optic_point as Vector3),
		"forward": (to_space.basis * f).normalized(), "up": (to_space.basis * up).normalized()}


# Where an optic goes: {origin, forward, up, cut}. `half`: half the optic's length, in the frame's units.
# v0.17: a profile can say where instead ("optic_rear": the optic's back end, as a share of the gun's
# length behind the muzzle) and which iron sights are cut off ("optic_cuts": [t0, t1, h] shares of the
# length: whatever stands more than h above the rail between t0 and t1).
# `tris`: the gun's triangles (corners in threes) in the frame's space, for the top's real surface.
func _optic_guess(fr: Dictionary, kind: String, half: float, profile: Dictionary = {},
		tris: PackedVector3Array = PackedVector3Array(), mount_half := INF) -> Dictionary:
	var pts: PackedVector3Array = fr.pts
	var m: Vector3 = fr.m
	var f: Vector3 = fr.f
	var down: Vector3 = fr.down
	var length := float(fr.length)
	const BINS := 48
	var top: Array[float] = []
	for i in BINS:
		top.append(INF)
	for p: Vector3 in pts:
		var q := p - m
		var i := clampi(int(-q.dot(f) / length * BINS), 0, BINS - 1)
		top[i] = minf(top[i], q.dot(down))
	for i in range(1, BINS):
		if top[i] == INF:
			top[i] = top[i - 1]
	var bin_t := length / BINS
	var t_c := length * 0.62             # pistol: the back of the slide; shotgun: the receiver
	var cut := {}
	if profile.has("optic_rear"):
		var band: Array[float] = []      # the rail's height: the top along 25-50% of the length
		for i in range(int(BINS * 0.25), int(BINS * 0.5)):
			if top[i] != INF:
				band.append(top[i])
		if band.size() < 3:
			return {}
		band.sort()
		# v0.38.0: "optic_top": the foot is this far over the bore line, and the cuts are measured from there too (shares of the length)
		var rail: float = 0.0 if profile.has("optic_top") else band[band.size() / 2]
		var regions: Array = []
		for c: Variant in profile.get("optic_cuts", []):
			var a := c as Array
			regions.append({"kind": "top", "any": true, "m": m, "f": f, "down": down,
				"t0": float(a[0]) * length, "t1": float(a[1]) * length, "dlim": rail - float(a[2]) * length})
		t_c = float(profile.optic_rear) * length - half
		if profile.has("optic_top"):
			return {"origin": m - f * t_c - down * float(profile.optic_top) * length, "forward": f, "up": -down, "cuts": regions}
		var d_rail := INF
		var side := f.cross(down).normalized()
		for p: Vector3 in pts:
			var q := p - m
			var t := -q.dot(f)
			if absf(t - t_c) > half or absf(q.dot(side)) > mount_half:
				continue                # (the optics' bodies stand well clear of low bits off to the side)
			var d := q.dot(down)
			var gone := false
			for r: Dictionary in regions:
				if t >= float(r.t0) and t <= float(r.t1) and d <= float(r.dlim):
					gone = true
			if not gone:
				d_rail = minf(d_rail, d)
		if d_rail == INF:
			return {}
		return {"origin": m - f * t_c + down * d_rail, "forward": f, "up": -down, "cuts": regions}
	if kind == "rifle":
		t_c = length * 0.55
		var band: Array[float] = []      # the handguard's top: the rail's height
		for i in range(int(BINS * 0.25), int(BINS * 0.5)):
			if top[i] != INF:
				band.append(top[i])
		if band.size() >= 3:
			band.sort()
			var rail: float = band[band.size() / 2]
			var raised := rail - length * 0.015
			var best_a := -1
			var best_b := -1
			var i := int(BINS * 0.3)
			var stop := int(BINS * 0.85)
			while i < stop:
				if top[i] >= raised:
					i += 1
					continue
				var j := i
				var low := top[i]
				while j + 1 < stop and top[j + 1] < raised:
					j += 1
					low = minf(low, top[j])
				if low < rail - length * 0.03 and (best_a < 0 or j - i > best_b - best_a):
					best_a = i                  # the longest part standing well up: the gun's sight
					best_b = j
				i = j + 1
			if best_a >= 0:
				var t0 := best_a * bin_t - length * 0.01
				var t1 := (best_b + 1) * bin_t + length * 0.01
				t_c = (t0 + t1) * 0.5
				cut = {"kind": "top", "m": m, "f": f, "down": down, "t0": t0, "t1": t1, "dlim": rail - length * 0.012}
	var d_top := INF
	for p: Vector3 in pts:
		var q := p - m
		if absf(-q.dot(f) - t_c) > half:
			continue
		var d := q.dot(down)
		if not cut.is_empty() and d <= float(cut.dlim):
			continue                    # (the sight that is cut out)
		d_top = minf(d_top, d)
	if cut.is_empty() and not tris.is_empty():
		# v0.17: the top's real surface under the optic, not only its corners: a long receiver has corners
		# only at its ends, and the home-made pistol's reflex sat 13 mm down inside it (so, lined up with
		# your eye, the pistol sat too high on the screen)
		var surf := _underside_cuts(tris, m, f, -down, half * 0.35, t_c, half)
		for v: float in surf[1]:
			if v > -INF:
				d_top = minf(d_top, -v)
	elif not cut.is_empty() and not tris.is_empty():
		# v0.33.0: the game's Rifle: on the rail's own top. Corners out to the sides and what is left of the sight
		# stand higher than the rail, and an optic put on those floated over it.
		var left := PackedVector3Array()
		for i in range(0, tris.size() - 2, 3):
			var gone := 0
			for k in 3:
				var q := tris[i + k] - m
				var t := -q.dot(f)
				if t >= float(cut.t0) and t <= float(cut.t1) and q.dot(down) <= float(cut.dlim):
					gone += 1
			if gone < 3:
				left.append_array(tris.slice(i, i + 3))
		var highs: Array[float] = []
		for v: float in _underside_cuts(left, m, f, -down, minf(mount_half, half) * 0.5, t_c, half)[1]:
			if v > -INF and -v > float(cut.dlim):
				highs.append(-v)
		if highs.size() >= 4:
			highs.sort()
			d_top = highs[highs.size() / 4]
	if d_top == INF:
		return {}
	var out := {"origin": m - f * t_c + down * d_top, "forward": f, "up": -down}
	if not cut.is_empty():
		out["cut"] = cut
	return out


func _tick_optic(me: Node, delta: float) -> void:
	var gun := _drawn_gun(me)
	var att := String(_row_for(me, gun.id).get("optic", "")) if gun != null else ""
	var def: Dictionary = ATTACHMENTS.get(att, {}) if att != "" else {}
	var hand: Variant = me.get(&"hand")
	var have_hand := is_instance_valid(hand) and hand is Object
	var aim_t := float((hand as Object).get(&"_aim_t")) if have_hand else 0.0
	var aiming := have_hand and bool((hand as Object).get(&"_aiming"))
	var view: Node3D = null
	if gun != null and not def.is_empty():
		for v: Variant in _fp_views.get(me.get_instance_id(), []):
			if is_instance_valid(v) and (v as Node3D).is_visible_in_tree() \
					and StringName((v as Object).call(&"_weapon_id")) == gun.id:
				view = v as Node3D
				break
	if _optic_view != null and (not is_instance_valid(_optic_view) or _optic_view != view):
		_unalign(_optic_view)
		_optic_view = null
	# 0.17.3: this mod's own views report the weight their arms are posed at (guns/ads_smooth.gd):
	# the sight lines up and the zoom follows that, not the hand's straight-line value
	if view != null and view.has_method(&"ads_weight"):
		var w := float(view.call(&"ads_weight"))
		if w >= 0.0:
			aim_t = w
	if view != null:
		if _late == null:
			_late = LateTick.new()
			_late.process_priority = SightLine.LATE
			add_child(_late)
		var arms := view
		var gun_id := gun.id
		_late.what = func(d: float) -> void:
			if is_instance_valid(arms) and is_instance_valid(hand):
				_line_up(arms, gun_id, att, def, SightLine.weight(arms, float((hand as Object).get(&"_aim_t"))), d)
	# zoom: the camera's fov when it is drawn (the game sets its own every frame before that)
	var zoom := _optic_zoom(att) if att != "" else 0.0
	var cam := me.get(&"camera") as Camera3D
	_fov_cam = cam
	_fov_target = 0.0
	if zoom > 0.0 and aim_t > 0.0 and cam != null:
		var hip := GameConfig.field_of_view * ViewFocus.fov_scale
		var aimed := rad_to_deg(2.0 * atan(tan(deg_to_rad(hip) * 0.5) / zoom))
		_fov_target = lerpf(hip, aimed, aim_t * aim_t * (3.0 - 2.0 * aim_t))   # eased in and out (0.17.3)
	# turning slowed as much as the view is zoomed (only on foot, aimed in)
	var slow := 1.0
	if zoom > 1.25 and aiming and aim_t >= 0.5 and UIManager.gameplay_has_focus() \
			and not bool(me.call(&"is_in_vehicle")) and not bool(me.call(&"is_sitting")):
		slow = clampf(1.0 / zoom, 0.1, 1.0)
	_slow_look(me as Node3D, slow)
	var scope := float(def.get("scope", 0.0))
	var scoped := scope > 0.0 and aim_t >= SCOPE_FROM and view != null
	_hide_view(view if scoped else null)
	var show := scoped and cam != null            # the others draw theirs on the glass
	_show_overlay(cam if show else null, def, scope, clampf((aim_t - SCOPE_FROM) / maxf(1.0 - SCOPE_FROM, 0.001), 0.0, 1.0))
	if not _pre_draw_on:
		RenderingServer.frame_pre_draw.connect(_late_fov)
		_pre_draw_on = true


# Just before the frame is drawn: the zoom, and the reticle's size to fill the screen.
func _late_fov() -> void:
	if _fov_cam == null or not is_instance_valid(_fov_cam):
		return
	if _fov_target > 1.0:
		_fov_cam.fov = _fov_target
	if _overlay != null and is_instance_valid(_overlay) and _overlay.visible:
		var size := _fov_cam.get_viewport().get_visible_rect().size
		var aspect := size.x / maxf(size.y, 1.0)
		var dist := clampf(maxf(OVERLAY_DIST, _fov_cam.near * 4.0), 0.05, _fov_cam.far * 0.5)
		_overlay.position = Vector3(0.0, 0.0, -dist)
		var h := 2.0 * dist * tan(deg_to_rad(_fov_cam.fov) * 0.5)
		(_overlay.mesh as QuadMesh).size = Vector2(h * aspect * 1.02, h * 1.02)
		_overlay_mat.set_shader_parameter(&"aspect", aspect)


# Turning while zoomed in: what the mouse (or pad) turned since last frame, x slow.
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


# First person: the view's rest pose moved so the optic is on the camera's line, more as you aim in.
func _line_up(view: Node3D, gun: StringName, att: String, def: Dictionary, aim_t: float, delta: float) -> void:
	var info: Dictionary = view.get_meta(OPTIC_META, {})
	if info.is_empty() or not is_instance_valid(info.get("model")) or not ("_rest_position" in view):
		return
	if not view.has_meta(REST_META):
		view.set_meta(REST_META, [view.get(&"_rest_position"), view.get(&"_rest_rotation")])
	_optic_view = view
	var base: Array = view.get_meta(REST_META)
	var key := "%s|%s" % [gun, att]
	if not _optic_lines.has(key):
		_optic_lines[key] = SightLine.new()
	var line: SightLine = _optic_lines[key]
	var known: bool = line.fix != null
	var eye := float(def.get("eye", 0.03))
	var xf := line.pose(view, info.model as Node3D, Vector3(0.0, eye, -0.03), Vector3(0.0, eye, 0.03),
		base[0], base[1], aim_t, delta, {"max_deg": MAX_LINEUP_DEG, "max_m": MAX_LINEUP_M})
	if not known and line.fix != null:
		if not line.fix:
			_err("%s: optic: %s - keeping the game's aim pose" % [gun, line.error])
		else:
			_log("%s: optic lined up with your eye (turned %.2f deg, moved %.3f m)" % [gun, line.turn_deg, line.moved])
	SightLine.put(view, xf)


func _unalign(view: Node3D) -> void:
	if view == null or not is_instance_valid(view):
		return
	if view.has_meta(REST_META):
		var base: Array = view.get_meta(REST_META)
		view.set(&"_rest_position", base[0])
		view.set(&"_rest_rotation", base[1])
		view.remove_meta(REST_META)


# A scope's picture covers the screen: the gun and arms are hidden behind it.
func _hide_view(view: Node3D) -> void:
	var model: Node3D = null
	var optic: Node3D = null
	if view != null:
		var v: Variant = view.get(&"_model")
		if is_instance_valid(v) and v is Node3D:
			model = v as Node3D
		# the optic itself too: it may sit outside the view's model (on a bone of its own), and then
		# its body would be drawn in the middle of the scope's picture
		var info: Variant = view.get_meta(OPTIC_META) if view.has_meta(OPTIC_META) else null
		if info is Dictionary and is_instance_valid((info as Dictionary).get("model")) and (info as Dictionary).get("model") is Node3D:
			optic = (info as Dictionary).get("model") as Node3D
	if _optic_hidden != null and _optic_hidden != model:
		if is_instance_valid(_optic_hidden):
			_optic_hidden.visible = true
		_optic_hidden = null
	if _optic_hidden_part != null and _optic_hidden_part != optic:
		if is_instance_valid(_optic_hidden_part):
			_optic_hidden_part.visible = true
		_optic_hidden_part = null
	if model != null:
		model.visible = false
		_optic_hidden = model
	if optic != null:
		optic.visible = false
		_optic_hidden_part = optic


func _show_overlay(cam: Camera3D, def: Dictionary, scope: float, settle: float) -> void:
	if cam == null:
		if _overlay != null and is_instance_valid(_overlay):
			_overlay.visible = false
		return
	if _overlay == null or not is_instance_valid(_overlay) or _overlay.get_parent() != cam:
		if _overlay != null and is_instance_valid(_overlay):
			_overlay.queue_free()
		_overlay = MeshInstance3D.new()
		_overlay.name = "GAReticle"
		var quad := QuadMesh.new()
		_overlay.mesh = quad
		_overlay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_overlay.extra_cull_margin = 16.0
		if _overlay_mat == null:
			_overlay_mat = ScopeLook.scope()
		_overlay.material_override = _overlay_mat
		_overlay.position = Vector3(0.0, 0.0, -OVERLAY_DIST)
		cam.add_child(_overlay)
	_overlay.visible = true
	var reticle := String(def.get("reticle", "dot"))
	_overlay_mat.set_shader_parameter(&"style", int(ScopeLook.STYLES.get(reticle, 0)))
	_overlay_mat.set_shader_parameter(&"radius", scope)
	_overlay_mat.set_shader_parameter(&"lit_color", def.get("tint", ScopeLook.RED))
	_overlay_mat.set_shader_parameter(&"settle", settle)


# Everything back as the game had it (the mod is switched off).
func _optic_off() -> void:
	if _pre_draw_on:
		if RenderingServer.frame_pre_draw.is_connected(_late_fov):
			RenderingServer.frame_pre_draw.disconnect(_late_fov)
		_pre_draw_on = false
	_unalign(_optic_view)
	_optic_view = null
	_hide_view(null)
	if _key_hints != null and is_instance_valid(_key_hints):
		_key_hints.call(&"set_rows", [])
	if _overlay != null and is_instance_valid(_overlay):
		_overlay.queue_free()
	_overlay = null
	_fov_target = 0.0


# ---- QUICKER RELOADS: THE ARMS' ANIMATION ----------------------------------------------------
# The local player's reload takes a different time (fast mag, jungle mag flip, ...): the first
# person reload animation of that gun's view is played that much faster so it ends with the reload,
# and if it is still playing when the reload is done it is faded out. The view is found the way the
# magazine finds it (by the view's own gun id), so mod guns' views (AR-15, M4) are included: the
# game's combat code does not know those views.

func _tick_reload_anim(delta: float) -> void:
	if _reload_anim.is_empty():
		return
	var me := _local_player()
	var gun := StringName(_reload_anim.get("gun", &""))
	var now := Time.get_ticks_msec() / 1000.0
	if me == null or not is_instance_valid(me):
		_reload_anim = {}
		return
	var stored: Variant = _reload_anim.get("view")
	var view: Object = stored as Object if is_instance_valid(stored) else null
	if view == null:
		for v: Variant in _fp_views.get(me.get_instance_id(), []):
			if is_instance_valid(v) and (v as Node3D).is_visible_in_tree() \
					and StringName((v as Object).call(&"_weapon_id")) == gun:
				view = v as Object
				break
		if view == null:
			if now >= float(_reload_anim.get("until", 0.0)) + 0.5:
				_reload_note(gun, "no first-person view found for it")
				_reload_anim = {}
			return
	var tree := view.get(&"_tree") as AnimationTree
	if tree == null or not tree.active:
		_reload_note(gun, "its view has no running animation tree")
		_reload_anim = {}
		return
	var playing := bool(view.get(&"_busy")) and StringName(view.get(&"_oneshot")) == &"reload"
	if not playing:
		# the view starts its reload animation itself a frame later (mod guns): wait a little for it
		if bool(_reload_anim.get("seen", false)) or now >= float(_reload_anim.get("until", 0.0)) + 0.5:
			_reload_anim = {}
		return
	if not bool(_reload_anim.get("seen", false)):
		_reload_anim["seen"] = true
		_reload_anim["view"] = view
		var clip := float(view.call(&"clip_length", &"reload"))
		var secs := float(_reload_anim.get("secs", clip))
		_reload_anim["boost"] = clampf(clip / maxf(0.08, secs) - 1.0, -0.6, 12.0)
		_reload_note(gun, "first-person reload animation x%.2f (%.2fs clip in %.2fs)" % [1.0 + float(_reload_anim["boost"]), clip, secs])
	if now >= float(_reload_anim.get("until", 0.0)) or not bool(me.call(&"is_reloading")):
		if float(_reload_anim.get("boost", 0.0)) > 0.0:
			tree.set("parameters/shot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
		_reload_anim = {}
		return
	var boost := float(_reload_anim.get("boost", 0.0))
	if not is_zero_approx(boost):
		tree.advance(delta * boost)


func _reload_note(gun: StringName, text: String) -> void:
	if String(_reload_said.get(String(gun), "")) == text:
		return
	_reload_said[String(gun)] = text
	print("[gun_attachments] reload: %s: %s" % [gun, text])


# ---- RELOADS THAT FOLLOW THE HAND (first person) -----------------------------------------------------
# v0.24 (jo): with a left-hand bone, the magazine is in the left hand for the whole reload ("hand_all"):
# it leaves the gun as the reload starts, moves and turns with the hand, and is back on the gun when the
# reload ends; the gun's own magazine parts stay hidden meanwhile. The two older ways (below) are used
# only when the arms have no left-hand bone.
# The game's first-person reload moves its own magazine on a "mag" bone of the gun's skeleton, if it
# has one: then the new magazine moves with that bone exactly. Otherwise it follows the left hand
# (the one that changes magazines): from the moment the hand reaches it (the hand comes closest and
# starts to move off) until the hand brings it back to the gun, where it eases into its place.
# If neither is found the magazine's own animation (mag_anims.json) plays as before.

const OWN_MAG_META := &"ga_own_mag_clip"   # own_clips.gd: the view's own reload clip moves the magazine bone with the hand
const HAND_SKIP := ["finger", "thumb", "index", "middle", "ring", "pinky", "ik", "pole", "target", "twist"]


## flip: a taped-together magazine is turned over on the way, about this point of its model (INF: it isn't).
func _follow_setup(host: Node3D, info: Dictionary, gun: StringName, flip: Vector3 = Vector3.INF) -> Dictionary:
	var pumped := String(info.get("kind", "")) == "shotgun"
	if not host.has_method(&"gun_skeleton") or (pumped and (String(info.get("att", "")) != "drum_mag" or not host.has_meta(OwnClips.BY_MAG_META) or _clip_away(host, OwnClips.SHELL_BONE).is_empty())):
		return {}
	var model := info.model as Node3D
	var holder := model.get_parent() as Node3D
	if holder == null or not (holder.get_parent() is BoneAttachment3D):
		return {}
	var space := holder.get_parent() as BoneAttachment3D
	var gskel := host.call(&"gun_skeleton") as Skeleton3D
	if gskel == null:
		return {}
	var gbone := gskel.find_bone(String(space.bone_name))
	if gbone < 0:
		return {}
	var out := {"gskel": gskel, "gbone": gbone, "hx": holder.transform, "state": 0}
	var mb := -1
	for b in gskel.get_bone_count():
		var n := gskel.get_bone_name(b).to_lower()
		if pumped:                      # v0.30.0: a drum goes with the hand
			if n != OwnClips.SHELL_BONE.to_lower():
				continue
			mb = b
			break
		if b == gbone or not n.contains("mag"):
			continue
		var skip := false
		for word: String in MAG_SKIP:
			if n.contains(word):
				skip = true
		if not skip:
			mb = b
			break
	var key := "%s|follow" % gun
	# v0.25 (v0.26: all guns with their own reload): the reload has the hand and the magazine bone move together, and the hand leaves the
	# magazine to work the bolt: there the bone is followed, not the hand
	# v0.29.0: and so does the game's own Pistol, whose reload moves the bone with the hand (its fitted magazine was
	# held up over the slide all through the reload)
	var own_clip := mb >= 0 and (host.has_meta(OWN_MAG_META) or not _clip_away(host, gskel.get_bone_name(mb)).is_empty())
	if flip != Vector3.INF and not own_clip:
		return {}                       # its own flip animation
	var by_hand := {} if own_clip else _hand_setup(host, info, gun, out, holder)
	if not by_hand.is_empty():
		return by_hand
	if mb >= 0:
		out["mode"] = "bone"
		out["skel"] = gskel
		out["bone"] = mb
		out["rest"] = _bone_in_gun(out, gskel, mb)
		if flip != Vector3.INF and _clip_away(host, "DustCover").is_empty():    # (that one brings a second magazine: no flip)
			out["flip"] = flip
			out["away"] = _clip_away(host, gskel.get_bone_name(mb))
		if not _parts_logged.has(key):
			_parts_logged[key] = true
			_log("%s: reload magazine follows the gun's magazine bone (%s)" % [gun, gskel.get_bone_name(mb)])
		return out
	var model_root: Node = host.get(&"_model") as Node if host.get(&"_model") is Node else host
	for node: Node in model_root.find_children("*", "Skeleton3D", true, false):
		var skel := node as Skeleton3D
		for b in skel.get_bone_count():
			var n := skel.get_bone_name(b).to_lower()
			if not n.contains("hand") or not _is_left(n):
				continue
			var skip := false
			for word: String in HAND_SKIP:
				if n.contains(word):
					skip = true
			if skip:
				continue
			var kind := String(info.kind)
			var ref := float(MAG_REF.get(kind, 0.174))
			var base := info.base as Transform3D
			var hx := holder.transform
			var top := hx * base * Vector3.ZERO
			out["mode"] = "hand"
			out["skel"] = skel
			out["bone"] = b
			out["grab"] = hx * base * Vector3(0.0, -ref * (0.85 if kind == "pistol" else 0.55), 0.0)
			out["h"] = maxf((hx * base * Vector3(0.0, -ref, 0.0)).distance_to(top), 0.0001)
			out["prev_d"] = INF
			if not _parts_logged.has(key):
				_parts_logged[key] = true
				_log("%s: reload magazine follows the left hand (%s)" % [gun, skel.get_bone_name(b)])
			return out
	if not _parts_logged.has(key):
		_parts_logged[key] = true
		_log("%s: no magazine bone or left hand bone found: the magazine plays its own reload animation" % gun)
	return {}


## v0.24: the magazine in the left hand for the whole reload, when the arms have a left-hand bone.
func _hand_setup(host: Node3D, info: Dictionary, gun: StringName, out: Dictionary, holder: Node3D) -> Dictionary:
	var model_root: Node = host.get(&"_model") as Node if host.get(&"_model") is Node else host
	for node: Node in model_root.find_children("*", "Skeleton3D", true, false):
		var skel := node as Skeleton3D
		for b in skel.get_bone_count():
			var n := skel.get_bone_name(b).to_lower()
			if not n.contains("hand") or not _is_left(n):
				continue
			var skip := false
			for word: String in HAND_SKIP:
				if n.contains(word):
					skip = true
			if skip:
				continue
			var kind := String(info.kind)
			var ref := float(MAG_REF.get(kind, 0.174))
			var base := info.base as Transform3D
			var hx := holder.transform
			out["mode"] = "hand_all"
			out["skel"] = skel
			out["bone"] = b
			out["grab"] = hx * base * Vector3(0.0, -ref * (0.85 if kind == "pistol" else 0.55), 0.0)
			out["hide"] = info.get("hide", [])
			var key := "%s|follow_all" % gun
			if not _parts_logged.has(key):
				_parts_logged[key] = true
				_log("%s: reload magazine held in the left hand the whole reload (%s)" % [gun, skel.get_bone_name(b)])
			return out
	return {}


# v0.29.0: from when to when (0..1) this view's reload has a gun bone well away from its place, or [] if it stays there.
func _clip_away(host: Node3D, bone: String) -> Array:
	var player := host.get(&"_anim") as AnimationPlayer
	var names: Variant = host.get(&"_clips")
	var clip := String((names as Dictionary).get(&"reload", "")) if names is Dictionary else ""
	if player == null or clip == "" or not player.has_animation(clip):
		return []
	var an := player.get_animation(clip)
	for i in an.get_track_count():
		if an.track_get_type(i) != Animation.TYPE_POSITION_3D or not String(an.track_get_path(i)).ends_with(":" + bone):
			continue
		var home := an.position_track_interpolate(i, 0.0)
		var top := 0.0
		for k in 61:
			top = maxf(top, an.position_track_interpolate(i, an.length * k / 60.0).distance_to(home))
		if top < 0.05:
			return []
		var from := 1.0
		var to := 0.0
		for k in 61:
			if an.position_track_interpolate(i, an.length * k / 60.0).distance_to(home) > top * 0.5:
				from = minf(from, k / 60.0)
				to = maxf(to, k / 60.0)
		return [from, to]
	return []


func _is_left(n: String) -> bool:
	if n.contains("left"):
		return true
	var parts := n.replace(".", "_").replace("-", "_").replace(" ", "_").replace(":", "_").split("_", false)
	return parts.has("l") or n.ends_with("handl") or n.begins_with("lhand")


# A bone's pose in the gun bone's space (where the magazine's holder is), now.
func _bone_in_gun(fl: Dictionary, skel: Skeleton3D, bone: int) -> Transform3D:
	var gskel := fl.gskel as Skeleton3D
	var g := gskel.global_transform * gskel.get_bone_global_pose(int(fl.gbone))
	return g.affine_inverse() * (skel.global_transform * skel.get_bone_global_pose(bone))


# One frame of a following reload (t: 0..1 of the reload).
func _follow_tick(a: Dictionary, t: float) -> void:
	var fl: Dictionary = a.follow
	var model := a.model as Node3D
	if not is_instance_valid(fl.get("skel")) or not is_instance_valid(fl.get("gskel")):
		model.transform = a.base
		return
	var move := Transform3D.IDENTITY
	var now := _bone_in_gun(fl, fl.skel as Skeleton3D, int(fl.bone))
	if String(fl.mode) == "hand_all":
		# v0.24: in the hand from the start: its grip point on the hand, then turning with the hand
		if not fl.has("hand0"):
			fl["hand0"] = now
			fl["move0"] = Transform3D(Basis.IDENTITY, now.origin - (fl.grab as Vector3))
		move = now * (fl.hand0 as Transform3D).affine_inverse() * (fl.move0 as Transform3D)
		for mi: Variant in fl.get("hide", []):
			if is_instance_valid(mi):
				(mi as Node3D).visible = false   # the gun's own magazine stays out of sight
	elif String(fl.mode) == "bone":
		move = now * (fl.rest as Transform3D).affine_inverse()
	else:
		var h := float(fl.h)
		var state := int(fl.state)
		if state == 0:
			# waiting for the hand: it comes closest to the magazine, then starts to move off with it
			var d := now.origin.distance_to(fl.grab as Vector3)
			if t >= 0.02 and t < 0.75 and d <= h * 1.1 and d > float(fl.prev_d) + h * 0.002 and fl.has("prev"):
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
				# coming back: eases into the gun as it gets close
				var w := clampf(1.0 - (away - h * 0.05) / (h * 0.7), 0.0, 1.0)
				w = w * w * (3.0 - 2.0 * w)
				move = move.interpolate_with(Transform3D.IDENTITY, w)
				if away <= h * 0.06:
					fl["state"] = 2
					move = Transform3D.IDENTITY
	var hx := fl.hx as Transform3D
	model.transform = hx.affine_inverse() * move * hx * (a.base as Transform3D)
	if fl.has("flip"):
		var away: Array = fl.away
		var u := smoothstep(float(away[0]), maxf(float(away[1]), float(away[0]) + 0.05), t) if away.size() == 2 else 0.0
		var piv := fl.flip as Vector3
		model.transform *= Transform3D(Basis(Vector3.BACK, PI * u), piv) * Transform3D(Basis.IDENTITY, -piv)
	model.visible = true


# ---- HELPERS ---------------------------------------------------------------------------------------

func _local_player() -> Node:
	if not is_inside_tree():
		return null
	for p: Node in get_tree().get_nodes_in_group(&"player"):
		if is_instance_valid(p) and bool(p.get(&"is_local")):
			return p
	return null


func _start_bundled_guns() -> void:
	_register_gun_paths()
	var said: Array[String] = []
	for g: Dictionary in BUNDLED_GUNS + BUNDLED_EXTRAS:
		var id := String(g.id)
		if _gun_nodes.has(id) and is_instance_valid(_gun_nodes[id]):
			continue
		if bool(g.get("standalone", true)) and _standalone_on(id, g.get("meta", &"")):
			_err("the old stand-alone %s mod is still installed, so its copy is used: delete the HOOD\\mods\\%s folder (it is part of Gun Attachments now)" % [String(g.name), id])
			continue
		var script: Script = null
		var dir := ""
		for base: String in _mod_dirs():
			var path := base.path_join(String(g.dir)).path_join("main.gd")
			if FileAccess.file_exists(path) or ResourceLoader.exists(path):
				script = load(path) as Script
				dir = base.path_join(String(g.dir))
				break
		if script == null or not script.can_instantiate():
			_err("%s: %s/main.gd did not load" % [String(g.name), String(g.dir)])
			continue
		var node := script.new() as Node
		if node == null:
			continue
		node.name = "Gun_" + id
		add_child(node)
		_gun_nodes[id] = node
		var info := _mod.duplicate()
		info["id"] = id
		info["name"] = String(g.name)
		info["version"] = String(g.version)
		info["entry"] = "main.gd"
		for key: String in ["folder", "dir", "path", "source_path"]:
			info[key] = dir
		if node.has_method(&"_mod_init"):
			node.call(&"_mod_init", hood, info)
		said.append("%s %s" % [String(g.name), String(g.version)])
	if not said.is_empty():
		_log("started: " + ", ".join(said))


## True if the old stand-alone copy of a bundled gun is installed and switched on. Checked three ways,
## since the mod loader's lists differ between game versions: the stand-alone mod already running
## (its Engine meta, set by a node that isn't ours), the loader's row for that id, and its mod list.
func _standalone_on(id: String, meta: Variant = &"") -> bool:
	var key := StringName(meta) if meta != null else &""
	if key != &"" and Engine.has_meta(key):
		var other: Variant = Engine.get_meta(key)
		if is_instance_valid(other) and other is Node and not is_ancestor_of(other as Node):
			return true
	if hood == null:
		return false
	var rows: Array = []
	if hood.has_method(&"mod"):
		var row: Variant = hood.call(&"mod", id)
		if row is Dictionary and not (row as Dictionary).is_empty():
			rows.append(row)
	if hood.has_method(&"list"):
		var all: Variant = hood.call(&"list")
		if all is Array:
			for r: Variant in all:
				if r is Dictionary and String((r as Dictionary).get("id", "")) == id:
					rows.append(r)
	for r: Variant in rows:
		var d := r as Dictionary
		if bool(d.get("duplicate", false)):
			continue
		if bool(d.get("enabled", false)) or bool(d.get("loaded", false)) or bool(d.get("mounted", false)):
			return true
	return false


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
	print("[gun_attachments] ", msg)


func _err(msg: String) -> void:
	if hood != null and hood.has_method(&"log_error"):
		hood.log_error(msg, _mod_id)
	else:
		push_warning("[gun_attachments] " + msg)
