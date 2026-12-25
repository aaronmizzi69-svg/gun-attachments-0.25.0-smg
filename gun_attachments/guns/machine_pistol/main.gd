extends "res://mods/gun_attachments/guns/mod_gun.gd"   # Gun Attachments is mounted at res://mods/gun_attachments/
## Machine Pistol (v1.3): a full-auto pistol. Sprays fast and kicks hard; grip tape and the pistol
## brace tame it. Built on the game's pistol. Uses pistol rounds.
## Unlock: HOOD gun path, after the Home-made Pistol ($9,000). All numbers below; see mod_gun.gd for the keys.
## Model: the CZ Sa. 361 Skorpion by Tuuttipingu (CC-BY-4.0), its wire stock left off (held one-handed;
## the pistol brace is its stock).
## v1.4 (Gun Attachments 0.28.0): its own first-person reloads, two to pick from (machine_pistol_clips.json, own_clips.gd);
## its moving parts are their own meshes in the .glb.


func _config() -> Dictionary:
	return {
		"id": "machine_pistol",
		"base": "pistol",                   # pistol: 42 damage, 0.15 s, 12 rounds, 42 m, 1.6 deg
		"display_name": "Machine Pistol",
		"description": "Full-auto machine pistol. Very fast fire with heavy kick. Uses pistol rounds.",
		"model": {                         # machine_pistol.glb: metres, barrel -Z, muzzle centre at the origin
			"glb": "machine_pistol.glb",
			"hand": Vector3(0.0000, -0.0416, 0.2280),     # the top of the grip, where the shooting hand's web sits
			"min": Vector3(-0.0193, -0.1630, 0.0),
			"max": Vector3(0.0193, 0.0341, 0.2700),
			"sight": {"rear": Vector3(0.0, 0.0310, 0.2190), "front": Vector3(0.0, 0.0255, 0.0710)},   # rear notch ear tops / front post tip
			"credit": "CZ Sa. 361 Skorpion by Tuuttipingu, CC-BY-4.0",
		},
		"clips": "machine_pistol_clips.json",   # v0.28.0: its own reloads (own_clips.gd)
		"ammo": "pistol_ammo",
		"damage": 20.0,                     # 5 hits on a cop (90 health)
		"cooldown": 0.06,                   # 16.7 shots/s
		"magazine": 20,
		"range": 30.0,
		"spread": 3.4,
		"speed": 50.0,
		"knockback": 2.0,
		"automatic": true,
		"buy_price": 630,                   # v0.17: 7% of the unlock price
		"sell_value": 330,
		"dealer_after": "pistol_ammo",
		"perk": {
			"id": "weapon_machine_pistol",
			"name": "Machine Pistol",
			"price": 9000,                  # v0.17: HOOD path, 2nd
			"blurb": "Full-auto machine pistol at the black market.",
			"after": "weapon_navy_revolver",
			"column": "hood",
		},
	}
