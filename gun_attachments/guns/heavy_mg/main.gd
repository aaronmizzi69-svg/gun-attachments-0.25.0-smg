extends "res://mods/gun_attachments/guns/mod_gun.gd"   # Gun Attachments is mounted at res://mods/gun_attachments/
## Heavy MG (v1.0, Gun Attachments 0.38.0): the MILITARY path's answer to the LMG: slower, fewer rounds, but two hits drop
## a cop. Its feed cover opens in the reload. Built on the game's rifle. Fires its own belted rounds, sold next to it.
## Unlock: MILITARY gun path, last, after the DKS-501 ($70,000).
## Model and clips: "LMG animated" by DJMaesen (CC-BY-4.0), painted in the game's style. Rounds: ammo_box_m60.glb, the
## ammo box of "low-poly M60 Machine Gun" by D_U (CC-BY-4.0), as for the LMG.


func _config() -> Dictionary:
	return {
		"id": "heavy_mg",
		"base": "rifle",
		"display_name": "Heavy MG",
		"description": "Belt-fed heavy machine gun. 75 rounds, two hits drop a cop. Very heavy to aim and carry. Uses heavy belted rounds.",
		"model": {                         # heavy_mg.glb: metres, barrel -Z, muzzle centre at the origin
			"glb": "heavy_mg.glb",
			"hand": Vector3(0.0, -0.0950, 0.8000),
			"min": Vector3(-0.0808, -0.1818, 0.0),
			"max": Vector3(0.0618, 0.0628, 1.1300),
			"sight": {"rear": Vector3(0.0, 0.0524, 0.7100), "front": Vector3(0.0, 0.0532, 0.1570)},   # middle of the peep / the post in its ring
			"credit": "LMG animated by DJMaesen, CC-BY-4.0",
		},
		"clips": "heavy_mg_clips.json",
		"ammo": "rifle_ammo",                 # only if its own rounds can't be made
		"own_ammo": {
			"id": "ammo_heavy_belt",
			"name": "Heavy Belted Rounds",
			"description": "Belted rounds for the Heavy MG, in 75-round boxes.",
			"base": "rifle_ammo",
			"glb": "ammo_box_m60.glb",      # metres, base at y 0, centred
			"min": Vector3(-0.0652, 0.0, -0.0417),
			"max": Vector3(0.0652, 0.1707, 0.0417),
			"world_scale": 1.0,
			"price_mult": 1.9,
			"sell_mult": 1.9,
			"stack": 150,
		},
		"damage": 47.0,                     # 2 hits on a cop (90 health)
		"cooldown": 0.13,                   # 7.7 shots/s
		"automatic": true,
		"magazine": 75,
		"range": 80.0,
		"spread": 2.6,
		"speed": 80.0,
		"knockback": 4.5,
		"dismember": 0.45,
		"buy_price": 4900,                  # 7% of the unlock price
		"sell_value": 1650,
		"dealer_after": "rifle_ammo",
		"perk": {
			"id": "weapon_heavy_mg",
			"name": "Heavy MG",
			"price": 70000,
			"blurb": "The belt-fed Heavy MG at the black market. Very heavy to aim and carry.",
			"after": "weapon_dks501",
			"column": "military",
		},
	}
