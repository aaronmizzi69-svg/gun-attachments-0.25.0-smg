extends "res://mods/gun_attachments/guns/mod_gun.gd"   # Gun Attachments is mounted at res://mods/gun_attachments/
## Typewriter (v1.0, Gun Attachments 0.38.0): a wooden-handled gangster submachine gun. Next to the SMG it fires slower, hits
## harder and holds more. Built on the game's rifle. Uses pistol rounds.
## Unlock: MILITARY gun path, after the Shotgun ($15,000).
## Model and clips: "smg animated" by DJMaesen (CC-BY-4.0), painted in the game's style.


func _config() -> Dictionary:
	return {
		"id": "typewriter",
		"base": "rifle",
		"display_name": "Typewriter",
		"description": "Old gangster submachine gun, 40 rounds. Slower and heavier than the SMG, hits harder. Uses pistol rounds.",
		"model": {                         # typewriter.glb: metres, barrel -Z, muzzle centre at the origin
			"glb": "typewriter.glb",
			"hand": Vector3(0.0, -0.0900, 0.6260),
			"min": Vector3(-0.0395, -0.2957, 0.0),
			"max": Vector3(0.0252, 0.0563, 0.7800),
			"sight": {"rear": Vector3(0.0, 0.0462, 0.7440), "front": Vector3(0.0, 0.0462, 0.1180)},   # middle of the peep / the post in its ring
			"credit": "smg animated by DJMaesen, CC-BY-4.0",
		},
		"clips": "typewriter_clips.json",
		"ammo": "pistol_ammo",
		"damage": 23.0,                     # 4 hits on a cop (90 health)
		"cooldown": 0.095,                  # 10.5 shots/s
		"automatic": true,
		"magazine": 40,
		"range": 40.0,
		"spread": 2.4,
		"speed": 60.0,
		"knockback": 2.5,
		"buy_price": 1050,                  # 7% of the unlock price
		"sell_value": 370,
		"dealer_after": "pistol_ammo",
		"perk": {
			"id": "weapon_typewriter",
			"name": "Typewriter",
			"price": 15000,
			"blurb": "The Typewriter submachine gun at the black market.",
			"after": "weapon_magnum",
			"column": "military",
		},
	}
