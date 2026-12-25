extends "res://mods/gun_attachments/guns/mod_gun.gd"   # Gun Attachments is mounted at res://mods/gun_attachments/
## Crossbow (v1.0, Gun Attachments 0.38.0): nobody hears it, one bolt drops a cop, and then it has to be drawn again.
## The string goes home when it is let go, the brass lever draws it, the hand lays in the next bolt (works.gd). Built on
## the game's rifle. Fires its own bolts, sold next to it. Counts as silenced (main.gd's profile, "builtin").
## Unlock: HOOD gun path, after the Machine Pistol ($12,000).
## Model, bolts and reload: "crossbow animated" by DJMaesen (CC-BY-4.0), painted in the game's style.


func _config() -> Dictionary:
	return {
		"id": "crossbow",
		"base": "rifle",
		"display_name": "Crossbow",
		"description": "Silent. One bolt at a time: drops most people, then you have to reload. Uses crossbow bolts.",
		"model": {                         # crossbow.glb: metres, barrel -Z, muzzle centre at the origin
			"glb": "crossbow.glb",
			"hand": Vector3(0.0, -0.1000, 0.5520),
			"min": Vector3(-0.3316, -0.1804, 0.0),
			"max": Vector3(0.3315, 0.0807, 0.8000),
			"sight": {"rear": Vector3(0.0, 0.0463, 0.4750), "front": Vector3(0.0, 0.0464, 0.0160)},   # middle of the peep / the post in its ring
			"credit": "crossbow animated by DJMaesen, CC-BY-4.0",
		},
		"clips": "crossbow_clips.json",
		"string": {"steps": ["Bow_0", "Bow_1", "Bow_2", "Bow_3", "Bow_4"], "bolt": "Magazine_bolt", "lever": "Lever"},
		"ammo": "rifle_ammo",                 # only if its own bolts can't be made
		"own_ammo": {
			"id": "ammo_crossbow_bolt",
			"name": "Crossbow Bolts",
			"description": "Wooden bolts for the Crossbow. One each time.",
			"base": "rifle_ammo",
			"glb": "ammo_bolts.glb",        # metres, base at y 0, centred
			"min": Vector3(-0.0418, 0.0, -0.1768),
			"max": Vector3(0.0418, 0.0390, 0.1768),
			"world_scale": 1.0,
			"price_mult": 4.0,
			"sell_mult": 3.0,
			"stack": 30,
		},
		"damage": 120.0,                    # 1 hit on a cop (90 health), 2 on SWAT (180), or 1 to the head (x1.5)
		"cooldown": 0.6,
		"automatic": false,
		"magazine": 1,
		"range": 60.0,
		"spread": 0.5,
		"speed": 48.0,                      # you see the bolt go
		"knockback": 5.0,
		"buy_price": 840,                   # 7% of the unlock price
		"sell_value": 300,
		"dealer_after": "rifle_ammo",
		"perk": {
			"id": "weapon_crossbow",
			"name": "Crossbow",
			"price": 12000,
			"blurb": "The silent Crossbow and its bolts at the black market.",
			"after": "weapon_machine_pistol",
			"column": "hood",
		},
	}
