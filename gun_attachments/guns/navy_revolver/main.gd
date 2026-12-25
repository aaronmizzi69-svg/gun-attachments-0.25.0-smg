extends "res://mods/gun_attachments/guns/mod_gun.gd"   # Gun Attachments is mounted at res://mods/gun_attachments/
## Navy Revolver (v1.0, Gun Attachments 0.38.0): six heavy, accurate shots. The cylinder turns with each one; to reload,
## the hand swaps the whole cylinder and pulls the hammer back. Built on the game's pistol. Uses pistol rounds.
## Unlock: HOOD gun path, after the Pistol ($6,500).
## Model: "1851 Colt Navy Revolver" by Steven Jurriaans (CC-BY-4.0), made smaller and painted in the game's style.


func _config() -> Dictionary:
	return {
		"id": "navy_revolver",
		"base": "pistol",
		"display_name": "Navy Revolver",
		"description": "Six-shot 1851 cap-and-ball revolver. Heavy, accurate, slow to fire. Uses pistol rounds.",
		"model": {                         # navy_revolver.glb: metres, barrel -Z, muzzle centre at the origin
			"glb": "navy_revolver.glb",
			"hand": Vector3(0.0, -0.0360, 0.2560),
			"min": Vector3(-0.0185, -0.1073, 0.0),
			"max": Vector3(0.0175, 0.0140, 0.3100),
			"sight": {"rear": Vector3(0.0, 0.0152, 0.2410), "front": Vector3(0.0, 0.0116, 0.0060)},   # just over the hammer / the brass bead
			"credit": "1851 Colt Navy Revolver by Steven Jurriaans, CC-BY-4.0",
		},
		"clips": "navy_revolver_clips.json",
		"spin": {"part": "Magazine_cylinder", "steps": 6, "secs": 0.16},
		"ammo": "pistol_ammo",
		"damage": 48.0,                     # 2 hits on a cop (90 health); a head shot (x1.9) drops one
		"cooldown": 0.36,
		"automatic": false,
		"magazine": 6,
		"range": 52.0,
		"spread": 0.9,
		"knockback": 4.5,
		"buy_price": 455,                   # 7% of the unlock price
		"sell_value": 170,
		"dealer_after": "pistol_ammo",
		"perk": {
			"id": "weapon_navy_revolver",
			"name": "Navy Revolver",
			"price": 6500,
			"blurb": "The six-shot Navy Revolver at the black market.",
			"after": "weapon_pistol",
			"column": "hood",
		},
	}
