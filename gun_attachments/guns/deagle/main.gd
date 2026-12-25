extends "res://mods/gun_attachments/guns/mod_gun.gd"   # Gun Attachments is mounted at res://mods/gun_attachments/
## Desert Eagle (v1.0, Gun Attachments 0.21): a big-bore semi-auto pistol. Two body hits drop a cop,
## but it kicks hard (guns/recoil.gd GUN_KICK), fires slowly and holds 7 rounds. Built on the game's
## pistol. Uses pistol rounds.
## Unlock: MILITARY gun path, first ($4,000), once the Home-made Kit is crafted.
## Model: "Desert Eagle Gun" by attix84work (CC-BY-4.0), simplified from 460,000 to about 17,000 triangles
## with its own textures (made again in Gun Attachments 0.31.0), turned to the barrel along -Z, real size (273 mm); its
## magazine's base plate is the "Magazine" part.
## v1.1 (Gun Attachments 0.28.0): its own first-person reloads, two to pick from (deagle_clips.json, own_clips.gd);
## its moving parts are their own meshes in the .glb.


func _config() -> Dictionary:
	return {
		"id": "deagle",
		"base": "pistol",                   # pistol: 42 damage, 0.15 s, 12 rounds, 42 m, 1.6 deg
		"display_name": "Desert Eagle",
		"description": "Big-bore semi-auto pistol. Hits like a rifle, kicks like a mule, 7 rounds. Uses pistol rounds.",
		"model": {                         # deagle.glb: metres, barrel -Z, muzzle centre at the origin
			"glb": "deagle.glb",
			"hand": Vector3(0.0000, -0.0415, 0.2361),     # the top of the grip, where the shooting hand's web sits
			"min": Vector3(-0.0230, -0.1355, -0.0017),
			"max": Vector3(0.0227, 0.0211, 0.2712),
			"sight": {"rear": Vector3(0.0, 0.0211, 0.2210), "front": Vector3(0.0, 0.0198, 0.0082)},   # rear sight ear tops / front blade tip
			"credit": "Desert Eagle Gun by attix84work, CC-BY-4.0",
		},
		"clips": "deagle_clips.json",   # v0.28.0: its own reloads (own_clips.gd)
		"ammo": "pistol_ammo",
		"damage": 70.0,                     # 2 hits on a cop (90 health); a head shot (x1.5) drops one
		"cooldown": 0.42,
		"magazine": 7,
		"range": 55.0,
		"spread": 1.4,
		"speed": 62.0,
		"knockback": 5.0,
		"buy_price": 280,                   # 7% of the unlock price
		"sell_value": 140,
		"dealer_after": "pistol_ammo",
		"perk": {
			"id": "weapon_deagle",
			"name": "Desert Eagle",
			"price": 4000,                  # MILITARY path, 1st (Gun Attachments' GUN_PATHS sets the order)
			"blurb": "The Desert Eagle at the black market.",
			"after": "",
			"column": "military",
		},
	}
