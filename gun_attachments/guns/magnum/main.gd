extends "res://mods/gun_attachments/guns/mod_gun.gd"   # Gun Attachments is mounted at res://mods/gun_attachments/
## Magnum (v1.0, Gun Attachments 0.39.0): a big revolver. One shot drops a cop, then a long wait and a hard kick. To reload,
## the cylinder swings out, the empties drop and six new rounds go in at once. Built on the game's pistol. Uses pistol rounds.
## Unlock: MILITARY gun path, after the Shotgun ($12,500).
## Model: "Revolver" by BasicModel (CC-BY-4.0), painted in the game's style.


func _config() -> Dictionary:
	return {
		"id": "magnum",
		"base": "pistol",
		"display_name": "Magnum",
		"description": "Six-shot revolver. One shot drops a cop, but it is slow and kicks hard. Uses pistol rounds.",
		"model": {                         # magnum.glb: metres, barrel -Z, muzzle centre at the origin
			"glb": "magnum.glb",
			"hand": Vector3(0.0, -0.0400, 0.2360),
			"min": Vector3(-0.0254, -0.1255, 0.0),
			"max": Vector3(0.0254, 0.0219, 0.3000),
			"sight": {"rear": Vector3(0.0, 0.0212, 0.1860), "front": Vector3(0.0, 0.0212, 0.0060)},   # in the notch / the top of the blade
			"credit": "Revolver by BasicModel, CC-BY-4.0",
		},
		"clips": "magnum_clips.json",
		"spin": {"part": "Cylinder", "with": ["Magazine_rounds"], "steps": 6, "secs": 0.18},
		"ammo": "pistol_ammo",
		"damage": 92.0,                     # 1 hit on a cop (90 health), 2 on SWAT (180), 1 to SWAT's head (x2)
		"cooldown": 0.62,
		"automatic": false,
		"magazine": 6,
		"range": 60.0,
		"spread": 1.0,
		"knockback": 7.0,
		"buy_price": 875,                   # 7% of the unlock price
		"sell_value": 310,
		"dealer_after": "pistol_ammo",
		"perk": {
			"id": "weapon_magnum",
			"name": "Magnum",
			"price": 12500,
			"blurb": "The Magnum revolver at the black market.",
			"after": "weapon_shotgun",
			"column": "military",
		},
	}
