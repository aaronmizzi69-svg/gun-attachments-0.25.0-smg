extends "res://mods/gun_attachments/guns/mod_gun.gd"   # Gun Attachments is mounted at res://mods/gun_attachments/
## Home-made Pistol (v1.4): a crude single-action pistol knocked together from scrap, crafted in the inventory's
## Crafting tab. v1.4 (Gun Attachments 0.21): unlocked from the start; crafting it (and every home-made part)
## completes the Home-made Kit, which opens the HOOD and MILITARY gun paths.
## Cheap and always there, but slow to fire, short-ranged, inaccurate, and it jams (Gun Attachments
## applies the jams from its profile, like the home-made magazine). Built on the game's pistol. Uses pistol rounds. Not unlocked or sold: crafted.
## Model: made for this mod (welded scrap receiver, pipe barrel, taped wooden grip, tin magazine).
## v1.5 (Gun Attachments 0.28.0): its own first-person reloads, two to pick from (homemade_pistol_clips.json, own_clips.gd);
## its moving parts are their own meshes in the .glb.


func _config() -> Dictionary:
	return {
		"id": "homemade_pistol",
		"base": "pistol",                   # pistol: 42 damage, 0.15 s, 12 rounds, 42 m, 1.6 deg
		"display_name": "Home-made Pistol",
		"description": "Crude home-made pistol. Slow, short-ranged and it jams, but anyone can make one. Uses pistol rounds.",
		"model": {                         # homemade_pistol.glb: metres, barrel -Z, muzzle centre at the origin
			"glb": "homemade_pistol.glb",
			"hand": Vector3(0.0000, -0.0240, 0.1820),     # the top of the grip, where the shooting hand's web sits
			"min": Vector3(-0.0170, -0.1410, 0.0000),
			"max": Vector3(0.0310, 0.0325, 0.2165),
			"sight": {"rear": Vector3(0.0, 0.0325, 0.1880), "front": Vector3(0.0, 0.0315, 0.0235),   # rear notch ear tops / front blade tip
				"ads_push": 0.07, "ads_drop": 0.004},   # v0.20.0 (jo): aimed, its chunky rear block filled the view
			"credit": "made for this mod",
		},
		"clips": "homemade_pistol_clips.json",   # v0.28.0: its own reloads (own_clips.gd)
		"ammo": "pistol_ammo",
		"damage": 30.0,                     # 3 hits on a cop (90 health), like the pistol
		"cooldown": 0.32,
		"magazine": 6,
		"range": 26.0,
		"spread": 3.2,
		"speed": 44.0,
		"knockback": 2.5,
		"buy_price": 0,                     # not sold
		"sell_value": 40,                   # pistol 120
		"recipe": {"inputs": {"metal_scrap": 4, "screw_bag": 2, "gear": 1}, "time": 4.0},
		"perk": {                           # v1.4: unlocked from the start (Gun Attachments' GUN_PATHS), then crafted
			"id": "weapon_homemade_pistol",
			"name": "Home-made Pistol",
			"price": 0,
			"blurb": "Craft the Home-made Pistol in your inventory (Crafting tab). Part of the Home-made Kit.",
			"after": "",
			"column": "hood",
		},
	}
