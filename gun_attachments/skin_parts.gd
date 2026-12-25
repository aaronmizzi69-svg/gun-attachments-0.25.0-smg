extends RefCounted
## Gun Attachments 0.40.0: which parts of a gun are its own attachments (its magazine, grips, stock, sights and muzzle), so a skin for
## attachments goes on them too (skins.gd). Most have a mesh of their own and are known by its name. The rest are melted into the
## gun's body: BOXES says where they are, measured as the skins measure a gun (metres; along it from the muzzle back, and up),
## as [middle along, middle up, half its length, half its height, degrees it leans]. The workspace's smgtest/map.tscn draws them.

const NAMES := ["mag", "grip", "handle_low", "stock", "butt", "sight", "eotech", "scope", "suppressor", "bipod", "bolt_001_low", "bolt_002_low"]
const NOT_NAMES := ["mag_button", "ejection", "release", "cylinder", "trigger", "rounds", "magazine_bolt"]

const BOXES := {
	"ak47": [[0.028, 0.150, 0.016, 0.021, 0], [0.363, 0.1665, 0.038, 0.0085, 0], [0.607, 0.026, 0.040, 0.054, 0]],
	"battle_rifle": [[0.039, 0.135, 0.0385, 0.020, 0], [0.091, 0.153, 0.012, 0.0105, 0], [0.611, 0.153, 0.009, 0.009, 0], [0.740, 0.070, 0.115, 0.080, 0]],
	"ga_smg": [[0.083, 0.196, 0.026, 0.018, 0], [0.408, 0.1995, 0.039, 0.0205, 0], [0.100, 0.014, 0.042, 0.074, 0], [0.302, 0.014, 0.046, 0.080, 8], [0.665, 0.0415, 0.192, 0.0965, 0]],
	"crossbow": [[0.017, 0.177, 0.0105, 0.018, 0], [0.479, 0.172, 0.034, 0.0205, 0], [0.720, 0.020, 0.140, 0.100, 0]],
	"heavy_mg": [[0.0375, 0.135, 0.0385, 0.020, 0], [0.120, 0.165, 0.012, 0.020, 0], [0.536, 0.170, 0.0145, 0.009, 0], [0.349, 0.052, 0.018, 0.055, 0], [0.617, 0.061, 0.033, 0.038, 0], [0.752, 0.105, 0.1045, 0.060, 0]],
	"hunting_rifle": [[0.0275, 0.135, 0.0285, 0.020, 0], [0.084, 0.1525, 0.012, 0.0085, 0], [0.589, 0.153, 0.006, 0.006, 0], [0.750, 0.070, 0.113, 0.065, 0]],
	"lmg": [[0.0255, 0.135, 0.0265, 0.015, 0], [0.184, 0.167, 0.013, 0.024, 0], [0.566, 0.179, 0.026, 0.012, 0], [0.5815, 0.0485, 0.0355, 0.0385, 0], [0.750, 0.105, 0.105, 0.065, 0]],
	"pump_shotgun": [[0.0145, 0.1445, 0.008, 0.004, 0], [0.729, 0.078, 0.160, 0.140, -12.5]],
	"sawn_off": [[0.478, 0.1745, 0.016, 0.0065, 0], [0.751, 0.016, 0.150, 0.160, -25]],
	"typewriter": [[0.0425, 0.135, 0.0435, 0.022, 0], [0.129, 0.172, 0.0125, 0.026, 0], [0.786, 0.177, 0.037, 0.0185, 0], [0.374, 0.024, 0.0385, 0.0615, 0], [0.7165, 0.014, 0.062, 0.076, 0]],
	"sniper_rifle": [[0.030, 0.135, 0.033, 0.020, 0]],
	"rifle": [[0.031, 0.135, 0.032, 0.015, 0], [0.588, 0.012, 0.033, 0.062, 28], [0.740, 0.080, 0.1135, 0.085, 0]],
	"shotgun": [[0.735, 0.055, 0.125, 0.090, 0]],
	"deagle": [[0.0125, 0.1365, 0.0075, 0.004, 0], [0.2165, 0.136, 0.0075, 0.0055, 0]],
	"duty_pistol": [[0.0125, 0.135, 0.0095, 0.0035, 0], [0.220, 0.135, 0.0085, 0.0035, 0], [0.2265, 0.025, 0.0275, 0.060, 15]],
	"pistol": [[0.0125, 0.1335, 0.007, 0.003, 0], [0.2175, 0.1335, 0.0055, 0.003, 0], [0.2255, 0.022, 0.0265, 0.062, 16]],
	"machine_pistol": [[0.0165, 0.110, 0.018, 0.020, 0], [0.074, 0.1365, 0.008, 0.0055, 0], [0.217, 0.138, 0.0135, 0.0075, 0], [0.241, 0.034, 0.0305, 0.0425, 0]],
	"magnum": [[0.012, 0.1275, 0.012, 0.0025, 0], [0.171, 0.127, 0.005, 0.0025, 0]],
	"navy_revolver": [[0.0085, 0.1225, 0.002, 0.0015, 0], [0.243, 0.055, 0.030, 0.040, 0]],
}

## Rounds that are one mesh with their magazine or box: brass stays brass.
const ROUNDS := {
	"heavy_mg": [0.482, 0.1375, 0.034, 0.019, 0],
	"lmg": [0.455, 0.1255, 0.040, 0.0325, 0],
}


static func is_own_part(mesh_name: String) -> bool:
	var n := mesh_name.to_lower()
	if NOT_NAMES.any(func(w: String) -> bool: return n.contains(w)):
		return false
	return NAMES.any(func(w: String) -> bool: return n.contains(w))
