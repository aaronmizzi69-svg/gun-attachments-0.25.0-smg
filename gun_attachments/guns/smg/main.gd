extends "res://mods/gun_attachments/guns/mod_gun.gd"   # Gun Attachments is mounted at res://mods/gun_attachments/
## SMG (v1.4): a submachine gun, between the pistol and the rifle: very fast fire, light hits, short
## reach, little kick. Built on the game's rifle. Uses pistol
## rounds. Item id "ga_smg" and perk "weapon_ga_smg", because the game keeps "weapon_smg" for its own
## SMG (UPGRADES, coming soon).
## Unlock: MILITARY gun path, after the Shotgun ($20,000).
## v1.4 (0.27.0): its bolt and pull handle move when the hand works them. ga_smg.glb has them as a part
## of their own, "Bolt" (tools/split_part.py in the workspace); no triangle changed.
## Model: the TPM SMG by TORI106 (CC-BY-4.0).


func _config() -> Dictionary:
	return {
		"id": "ga_smg",
		"base": "rifle",                    # rifle: 24 damage, 0.09 s, 30 rounds, 60 m, 2.2 deg
		"display_name": "SMG",
		"description": "Submachine gun. Full-auto, very fast fire, light hits, short range. Uses pistol rounds.",
		"model": {                         # ga_smg.glb: metres, barrel -Z, muzzle centre at the origin
			"glb": "ga_smg.glb",
			"hand": Vector3(0.0, -0.0489, 0.1886),     # the top of the grip, where the shooting hand's web sits
			"min": Vector3(-0.0209, -0.2008, 0.0),
			"max": Vector3(0.0207, 0.0427, 0.5257),
			"sight": {"rear": Vector3(0.0, 0.0392, 0.2460), "front": Vector3(0.0, 0.0380, 0.0510)},   # middle of the rear peep / front post tip
			"credit": "TPM SMG by TORI106, CC-BY-4.0",
		},
		"clips": "smg_clips.json",          # v0.25: its own reload and draw ("smg animated" by DJMaesen, CC-BY-4.0)
		"ammo": "pistol_ammo",
		"damage": 19.0,                     # 5 hits on a cop (90 health)
		"cooldown": 0.065,                  # 15.4 shots/s
		"magazine": 32,
		"range": 38.0,
		"spread": 2.6,
		"speed": 55.0,
		"knockback": 2.0,
		"dismember": 0.2,
		"automatic": true,
		"buy_price": 1400,                  # v0.17: 7% of the unlock price
		"sell_value": 560,
		"dealer_after": "pistol_ammo",
		"perk": {
			"id": "weapon_ga_smg",
			"name": "SMG",
			"price": 20000,                 # v0.17: MILITARY path, 3rd
			"blurb": "Full-auto SMG at the black market. Uses pistol rounds.",
			"after": "weapon_typewriter",
			"column": "military",
		},
	}
