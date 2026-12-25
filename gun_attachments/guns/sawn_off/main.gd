extends "res://mods/gun_attachments/guns/mod_gun.gd"   # Gun Attachments is mounted at res://mods/gun_attachments/
## Sawn-Off (v1.3): a sawn-off double-barrel shotgun. Both barrels go off back to back, then it
## needs reloading; brutal up close, useless past a few metres. Built on the game's shotgun. Uses shotgun shells.
## Unlock: HOOD gun path, after the Machine Pistol ($20,000).
## Model: the Old Sawed-Off Double Barrel Shotgun by Evan Petrov (CC-BY-4.0).
## v1.4 (Gun Attachments 0.28.0): its own first-person reloads, two to pick from (sawn_off_clips.json, own_clips.gd);
## its moving parts are their own meshes in the .glb.


func _config() -> Dictionary:
	return {
		"id": "sawn_off",
		"base": "shotgun",                  # shotgun: 25 x7 pellets, 0.95 s, 6 shells, 35 m, 1.06 deg
		"display_name": "Sawn-Off",
		"description": "Sawn-off double-barrel shotgun. Two quick blasts, then reload. Devastating up close, no reach. Uses shells.",
		"model": {                         # sawn_off.glb: metres, barrel -Z, muzzle centre at the origin
			"glb": "sawn_off.glb",
			"hand": Vector3(0.0, -0.0502, 0.4239),     # the top of the grip, where the shooting hand's web sits
			"min": Vector3(-0.0374, -0.1412, 0.0000),
			"max": Vector3(0.0374, 0.0296, 0.5574),
			"sight": {"rear": Vector3(0.0, 0.0280, 0.3300), "front": Vector3(0.0, 0.0158, 0.0062)},   # rear notch on the top lever / the bead at the muzzle (0.35.0)
			"credit": "Old Sawed-Off Double Barrel Shotgun by Evan Petrov, CC-BY-4.0",
		},
		"clips": "sawn_off_clips.json",   # v0.28.0: its own reloads (own_clips.gd)
		"ammo": "shotgun_shell",
		"damage": 24.0,                     # per pellet
		"pellets": 9,                       # 216 if every pellet hits
		"cooldown": 0.22,                   # the second barrel right after the first
		"magazine": 2,                      # two barrels
		"range": 16.0,
		"spread": 2.6,                      # a wide cone
		"knockback": 9.5,
		"dismember": 1.0,
		"dismember_range": 6.0,
		"buy_price": 1400,                  # v0.17: 7% of the unlock price
		"sell_value": 250,
		"dealer_after": "shotgun_shell",
		"perk": {
			"id": "weapon_sawn_off",
			"name": "Sawn-Off",
			"price": 20000,                 # v0.17: HOOD path, 3rd
			"blurb": "Sawn-off double-barrel shotgun at the black market.",
			"after": "weapon_machine_pistol",
			"column": "hood",
		},
	}
