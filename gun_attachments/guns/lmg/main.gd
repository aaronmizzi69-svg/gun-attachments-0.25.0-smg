extends "res://mods/gun_attachments/guns/mod_gun.gd"   # Gun Attachments is mounted at res://mods/gun_attachments/
## LMG (v1.5): a light machine gun with a 100-round box. Hits hard and keeps firing, but it is heavy:
## slow to aim and slower to walk with, and it kicks. Built on the game's rifle. v0.17: fires its own
## 7.62 belted rounds (sold next to it, unlocked with it); on the ground they are the 100-round box.
## v1.4 (Gun Attachments 0.26.0): its own first-person reload and draw (lmg_clips.json, see own_clips.gd).
## v1.6 (0.27.2): reloads in 5.25 seconds, and so does its clip.
## v1.5 (0.26.1): its feed cover opens in the reload. lmg.glb has it as its own part, "Cover" (cut out of
## "Body" by the workspace's tools/split_lmg_cover.py; same triangles, unused points dropped).
## Unlock: HOOD gun path, last, after the AR-15 ($60,000).
## Model: the LMG by DJMaesen (CC-BY-4.0). Rounds: ammo_box_m60.glb, ONLY the ammo box (box, rounds,
##   links) of "low-poly M60 Machine Gun" by D_U (CC-BY-4.0), with new textures (tools/build_m60_box.py).


func _config() -> Dictionary:
	return {
		"id": "lmg",
		"clips": "lmg_clips.json",          # v1.4: its own reload and draw
		"base": "rifle",                    # rifle: 24 damage, 0.09 s, 30 rounds, 60 m, 2.2 deg
		"display_name": "LMG",
		"description": "Light machine gun. 100-round box, hits hard, heavy to aim and carry. Uses 7.62 belted rounds.",
		"model": {                         # lmg.glb: metres, barrel -Z, muzzle centre at the origin
			"glb": "lmg.glb",
			"hand": Vector3(0.0, -0.1141, 0.6732),     # the top of the grip, where the shooting hand's web sits
			"min": Vector3(-0.0666, -0.1699, 0.0),
			"max": Vector3(0.0637, 0.0639, 1.0149),
			"sight": {"rear": Vector3(0.0, 0.0558, 0.6910), "front": Vector3(0.0, 0.0601, 0.2120)},   # middle of the rear peep / front post tip in its hood
			"credit": "LMG by DJMaesen, CC-BY-4.0",
		},
		"ammo": "rifle_ammo",                 # only if its own rounds can't be made
		"own_ammo": {                       # v0.17
			"id": "ammo_762_belt",
			"name": "7.62 Belted Rounds",
			"description": "Belted 7.62 mm rounds for the LMG, in 100-round boxes.",
			"base": "rifle_ammo",
			"glb": "ammo_box_m60.glb",      # metres, base at y 0, centred
			"min": Vector3(-0.0652, 0.0, -0.0417),
			"max": Vector3(0.0652, 0.1707, 0.0417),
			"world_scale": 1.0,
			"price_mult": 1.5,              # rifle rounds $2.60 at the dealer -> $4 a round
			"sell_mult": 1.5,
			"stack": 200,
		},
		"damage": 36.0,                     # 3 hits on a cop (90 health)
		"cooldown": 0.1,                    # 10 shots/s
		"magazine": 100,
		"range": 70.0,
		"spread": 2.8,
		"speed": 75.0,
		"knockback": 3.5,
		"dismember": 0.45,
		"automatic": true,
		"buy_price": 4200,                  # v0.17: 7% of the unlock price
		"sell_value": 1400,
		"dealer_after": "rifle_ammo",
		"perk": {
			"id": "weapon_lmg",
			"name": "LMG",
			"price": 60000,                 # v0.17: HOOD path, last
			"blurb": "100-round light machine gun at the black market. Heavy to aim and carry.",
			"after": "weapon_ar15",
			"column": "hood",
		},
	}
