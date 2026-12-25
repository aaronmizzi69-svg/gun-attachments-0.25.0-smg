extends "res://mods/gun_attachments/guns/mod_gun.gd"   # Gun Attachments is mounted at res://mods/gun_attachments/
## Duty Pistol (v1.0, Gun Attachments 0.37.0): the police sidearm. Fast, accurate and easy to hold, 15
## rounds, but no heavy hitter. Built on the game's pistol. Uses pistol rounds.
## Unlock: MILITARY gun path, after the Desert Eagle ($7,000).
## Model: "animated pistol" by DJMaesen (CC-BY-4.0), painted in the game's style.


func _config() -> Dictionary:
	return {
		"id": "duty_pistol",
		"base": "pistol",                   # pistol: 42 damage, 0.15 s, 12 rounds, 42 m, 1.6 deg
		"display_name": "Duty Pistol",
		"description": "The cops' own 9mm. Quick, accurate and easy to control, 15 rounds. Uses pistol rounds.",
		"model": {                         # duty_pistol.glb: metres, barrel -Z, muzzle centre at the origin
			"glb": "duty_pistol.glb",
			"hand": Vector3(0.0055, -0.0290, 0.1960),  # a little to the right, so the fingertips stay outside the grip
			"min": Vector3(-0.0148, -0.1282, 0.0),
			"max": Vector3(0.0133, 0.0131, 0.2170),
			"sight": {"rear": Vector3(0.0, 0.0131, 0.1775), "front": Vector3(0.0, 0.0131, 0.0109)},
			"credit": "animated pistol by DJMaesen, CC-BY-4.0",
		},
		"clips": "duty_pistol_clips.json",
		"ammo": "pistol_ammo",
		"damage": 36.0,                     # 3 hits on a cop (90 health), 2 to the head
		"cooldown": 0.12,
		"magazine": 15,
		"range": 50.0,
		"spread": 1.0,
		"knockback": 2.5,
		"buy_price": 490,                   # 7% of the unlock price
		"sell_value": 170,
		"dealer_after": "pistol_ammo",
		"perk": {
			"id": "weapon_duty_pistol",
			"name": "Duty Pistol",
			"price": 7000,
			"blurb": "The Duty Pistol at the black market.",
			"after": "weapon_deagle",
			"column": "military",
		},
	}
