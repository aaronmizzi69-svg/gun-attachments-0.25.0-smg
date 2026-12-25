extends "res://mods/gun_attachments/guns/mod_gun.gd"   # Gun Attachments is mounted at res://mods/gun_attachments/
## AK-47 (v1.0, Gun Attachments 0.39.0): full auto, harder hits than the AR-15 and a harder kick, fewer shots a second.
## Built on the game's rifle. Uses rifle rounds. Unlock: HOOD gun path, after the Hunting Rifle ($31,000).
## Model: "AK-47 Kalashnikov" by Jeyhun1985 (CC-BY-4.0), made smaller and painted in the game's style.


func _config() -> Dictionary:
	return {
		"id": "ak47",
		"base": "rifle",
		"display_name": "AK-47",
		"description": "Full-auto rifle, 30 rounds. Hits harder than the AR-15, kicks harder too. Uses rifle rounds.",
		"model": {                         # ak47.glb: metres, barrel -Z, muzzle centre at the origin
			"glb": "ak47.glb",
			"hand": Vector3(0.0, -0.0420, 0.6250),     # the top of the pistol grip
			"min": Vector3(-0.0225, -0.2084, 0.0),
			"max": Vector3(0.0481, 0.0519, 0.8800),
			"sight": {"rear": Vector3(0.0, 0.0495, 0.4060), "front": Vector3(0.0, 0.0495, 0.0160)},   # in the notch / the post between its ears
			"credit": "AK-47 Kalashnikov by Jeyhun1985, CC-BY-4.0",
		},
		"clips": "ak47_clips.json",
		"ammo": "rifle_ammo",
		"damage": 38.0,                     # 3 hits on a cop (90 health), 5 on SWAT (180); the AR-15: 3 and 6
		"cooldown": 0.105,                  # 9.5 shots/s; the AR-15: 12.2
		"automatic": true,
		"magazine": 30,
		"range": 65.0,
		"spread": 2.7,
		"knockback": 3.5,
		"buy_price": 2170,                  # 7% of the unlock price
		"sell_value": 770,
		"dealer_after": "rifle_ammo",
		"perk": {
			"id": "weapon_ak47",
			"name": "AK-47",
			"price": 31000,
			"blurb": "The AK-47 at the black market.",
			"after": "weapon_hunting_rifle",
			"column": "hood",
		},
	}
