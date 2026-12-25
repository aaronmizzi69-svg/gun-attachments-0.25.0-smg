extends "res://mods/gun_attachments/guns/mod_gun.gd"   # Gun Attachments is mounted at res://mods/gun_attachments/
## Pump Shotgun (v1.0, Gun Attachments 0.37.0): a long wooden pump shotgun. Tighter and further than the
## game's, with 7 shells, but slower between shots. Built on the game's shotgun. Uses shotgun shells.
## Unlock: HOOD gun path, after the Machine Pistol ($14,000).
## Model: "FPS Arms remington (shotgun)" by Cransh (CC-BY-4.0), painted in the game's style.
## Its reload is the game's own, shell by shell, with its own pump under the hand; keep_base: the game's loose shell.


func _config() -> Dictionary:
	return {
		"id": "pump_shotgun",
		"base": "shotgun",                  # shotgun: 25 x7 pellets, 0.95 s, 6 shells, 35 m, 1.06 deg
		"display_name": "Pump Shotgun",
		"description": "Long wooden pump shotgun. Tight spread and real reach, 7 shells, slow to pump. Uses shells.",
		"model": {                         # pump_shotgun.glb: metres, barrel -Z, muzzle centre at the origin
			"glb": "pump_shotgun.glb",
			"hand": Vector3(0.0, -0.0220, 0.7800),
			"sit": Vector3(0.003, 0.012, 0.008),       # closer to the shooting hand
			"min": Vector3(-0.0221, -0.1762, 0.0),
			"max": Vector3(0.0221, 0.0177, 1.1000),
			"sight": {"rear": Vector3(0.0, 0.0225, 0.5500), "front": Vector3(0.0, 0.0177, 0.0165)},   # just over the receiver / the bead
			"credit": "FPS Arms remington (shotgun) by Cransh, CC-BY-4.0",
		},
		"clips": "pump_shotgun_clips.json",
		"keep_base": ["buckshot"],
		"ammo": "shotgun_shell",
		"damage": 21.0,                     # per pellet
		"pellets": 9,                       # 189 if every pellet hits
		"cooldown": 1.05,
		"magazine": 7,
		"range": 42.0,
		"spread": 0.85,
		"knockback": 8.0,
		"dismember": 1.0,
		"dismember_range": 5.0,
		"buy_price": 980,                   # 7% of the unlock price
		"sell_value": 340,
		"dealer_after": "shotgun_shell",
		"perk": {
			"id": "weapon_pump_shotgun",
			"name": "Pump Shotgun",
			"price": 14000,
			"blurb": "The wooden Pump Shotgun at the black market.",
			"after": "weapon_crossbow",
			"column": "hood",
		},
	}
