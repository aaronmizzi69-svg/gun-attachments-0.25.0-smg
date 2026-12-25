extends "res://mods/gun_attachments/guns/mod_gun.gd"   # Gun Attachments is mounted at res://mods/gun_attachments/
## Hunting Rifle (v1.0, Gun Attachments 0.38.0): bolt action, five rounds, and it takes optics (the DKS-501 only has its own).
## The hand works the bolt after each shot (works.gd). Built on the game's rifle. Uses rifle rounds.
## Unlock: HOOD gun path, after the Sawn-Off ($27,000).
## Model, reload and bolt: "sniper animated" by DJMaesen (CC-BY-4.0) without its scope, painted in the game's style.


func _config() -> Dictionary:
	return {
		"id": "hunting_rifle",
		"base": "rifle",
		"display_name": "Hunting Rifle",
		"description": "Bolt-action hunting rifle, 5 rounds. One hit drops most people. Iron sights, or fit an optic. Uses rifle rounds.",
		"model": {                         # hunting_rifle.glb: metres, barrel -Z, muzzle centre at the origin
			"glb": "hunting_rifle.glb",
			"hand": Vector3(0.0, -0.0680, 0.8760),
			"min": Vector3(-0.0199, -0.1640, 0.0),
			"max": Vector3(0.0439, 0.0304, 1.1400),
			"sight": {"rear": Vector3(0.0, 0.0236, 0.7900), "front": Vector3(0.0, 0.0238, 0.1120)},   # middle of the peep / the post between its ears
			"credit": "sniper animated by DJMaesen, CC-BY-4.0",
		},
		"clips": "hunting_rifle_clips.json",
		"ammo": "rifle_ammo",
		"damage": 95.0,                     # 1 hit on a cop (90 health), 2 on SWAT (180), or 1 to the head (x1.9)
		"cooldown": 1.3,                    # the bolt is worked in it
		"automatic": false,
		"magazine": 5,
		"range": 110.0,
		"spread": 0.45,
		"speed": 95.0,
		"knockback": 6.0,
		"buy_price": 1890,                  # 7% of the unlock price
		"sell_value": 670,
		"dealer_after": "rifle_ammo",
		"perk": {
			"id": "weapon_hunting_rifle",
			"name": "Hunting Rifle",
			"price": 27000,
			"blurb": "The bolt-action Hunting Rifle at the black market.",
			"after": "weapon_sawn_off",
			"column": "hood",
		},
	}
