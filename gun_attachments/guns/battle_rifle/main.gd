extends "res://mods/gun_attachments/guns/mod_gun.gd"   # Gun Attachments is mounted at res://mods/gun_attachments/
## Battle Rifle (v1.0, Gun Attachments 0.37.0): a wooden semi-automatic rifle. One heavy, accurate shot per
## pull; between the Rifle and the DKS-501. Built on the game's rifle. Uses rifle rounds.
## Unlock: MILITARY gun path, after the SMG ($28,000).
## Model and reloads: "rifle animated" by DJMaesen (CC-BY-4.0), painted in the game's style.


func _config() -> Dictionary:
	return {
		"id": "battle_rifle",
		"base": "rifle",
		"display_name": "Battle Rifle",
		"description": "Wooden semi-auto rifle. Heavy, accurate shots, 20 rounds. Two to the body, one to the head. Uses rifle rounds.",
		"model": {                         # battle_rifle.glb: metres, barrel -Z, muzzle centre at the origin
			"glb": "battle_rifle.glb",
			"hand": Vector3(0.0, -0.0360, 0.8300),     # behind the trigger guard, where the stock is thinnest
			"min": Vector3(-0.0273, -0.1665, 0.0),
			"max": Vector3(0.0193, 0.0369, 1.1180),
			"sight": {"rear": Vector3(0.0, 0.0272, 0.8030), "front": Vector3(0.0, 0.0273, 0.1208)},   # the peep's middle / the post in its hood
			"credit": "rifle animated by DJMaesen, CC-BY-4.0",
		},
		"clips": "battle_rifle_clips.json",
		"ammo": "rifle_ammo",
		"damage": 56.0,                     # 2 hits on a cop (90 health); a head shot (x1.65) drops one
		"cooldown": 0.26,
		"automatic": false,
		"magazine": 20,
		"range": 95.0,
		"spread": 0.8,
		"knockback": 4.5,
		"buy_price": 1960,                  # 7% of the unlock price
		"sell_value": 700,
		"dealer_after": "rifle_ammo",
		"perk": {
			"id": "weapon_battle_rifle",
			"name": "Battle Rifle",
			"price": 28000,
			"blurb": "The wooden Battle Rifle at the black market.",
			"after": "weapon_ga_smg",
			"column": "military",
		},
	}
