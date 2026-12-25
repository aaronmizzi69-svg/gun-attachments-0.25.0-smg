extends Node
## Gun Attachments 0.37.0: gun skins. A skin is painted onto a copy of the gun's own texture on the graphics card, once per gun
## and skin: every spot of the texture is coloured by where it is on the gun, so a pattern runs over the whole gun without seams,
## and the gun's own shadows, engraving and worn edges stay. Only the texture changes: the game's shading and everything else
## about the gun is as before. Works on this mod's guns and the game's.
## Other mods: nothing here is shared; the painted guns are this mod's and the game's own.

## 0.39.0: all of them drawn anew (skin_shader.gd), with a light that moves; attachments have skins of their own (PARTS), painted where
## they sit so a pattern runs on from the gun; a part skin and its gun skin make a set, and then one light runs along both.

const Paint := preload("res://mods/gun_attachments/skin_shader.gd")
const Own := preload("res://mods/gun_attachments/skin_parts.gd")
const SIZE_MAX := 1536
const KEEP := 12                         # painted textures held on to when nothing wears them any more
const ON := &"ga_skin"                   # on a host: what it is painted with
const PARTS_ON := &"ga_part_skin"        # and what its attachments are
const HOLDERS := ["GAMuzzle", "GAGrip", "GAMag", "GALaser", "GAStock", "GAOptic"]
const NOT_PART := ["lens", "glass", "dot", "reticle", "beam", "glow", "shell", "bulb", "screen", "receiver", "window", "bottle", "bullet", "cartridge", "round", "spent"]
const ACCENT := ["trigger", "hammer", "bolt", "charging", "lever", "striker", "safety", "mag_release"]
# 0.40.0: a gun's own sight or scope is the gun's; rounds are not
const NOT_GUN := ["lens", "glass", "bullet", "cartridge", "shell", "projectile", "rounds", "magazine_bolt", "inside", "arms", "hand", "sleeve", "flash", "smoke", "spent"]
const COPIES := ["inhand", "spent"]      # second ones of a magazine or shells, for the reload: painted, but the gun isn't measured by them

# kind: the pattern (see SHADER). need: {} free, {"kills": with this gun}, {"total": with any gun}, {"medal": on the range with this
# gun, 1 bronze 2 silver 3 gold}. Order = how they are shown. acc: trigger, bolt and hammer. live: how the glow moves (skin_shader.gd,
# 0 not at all), power: how strong, shine: light that follows the eye, film: rainbow on it.
const SKINS := {
	"woodland": {"name": "Woodland", "kind": 0, "c": ["2c3322", "4c5a34", "6d5a3c", "161913"], "need": {}, "acc": "3a3f36"},
	"desert": {"name": "Dustbowl", "kind": 0, "c": ["b89c6d", "8d6f47", "d8c49a", "5e4a30"], "need": {}, "acc": "5e4a30"},
	"whiteout": {"name": "Whiteout", "kind": 0, "c": ["dfe5e8", "aab4bb", "f6f8f8", "6d7880"], "need": {}, "acc": "8d99a1"},
	"blockwork": {"name": "City Block", "kind": 1, "c": ["6b7075", "3c4045", "9aa0a4", "1e2124"], "need": {}, "acc": "4a4f55"},
	"red_rag": {"name": "Red Rag", "kind": 7, "c": ["8f1118", "f1e9df", "4c060b", "120607"], "need": {}, "acc": "d9b36a"},
	"blue_rag": {"name": "Blue Rag", "kind": 7, "c": ["15387f", "ecf0f3", "0a1d47", "06080f"], "need": {}, "acc": "b9c6d6"},
	"tiger": {"name": "Tiger", "kind": 2, "c": ["d9761a", "17110c", "f8ddb4", "b0520c"], "need": {"kills": 10}, "acc": "c98a2c"},
	"leopard": {"name": "Big Cat", "kind": 14, "c": ["cf9a4e", "1c120a", "8a5420", "e9c88d"], "need": {"kills": 20}, "acc": "c08a3a"},
	"candy": {"name": "Candy Cane", "kind": 15, "c": ["d3151f", "f7f4ef", "1f7a35", "8c0a12"], "need": {"kills": 5}, "acc": "2f8f3f", "shine": 0.7, "live": 4, "power": 0.8},
	"carbon": {"name": "Carbon", "kind": 5, "c": ["15171a", "3a3f45", "0a0b0c", "6f7880"], "need": {"kills": 30}, "acc": "c4281e", "shine": 0.9},
	"splatter": {"name": "Paint Fight", "kind": 8, "c": ["17181b", "ff2e7a", "21d4c6", "ffd21f"], "need": {"kills": 40}, "acc": "7a3cf0", "shine": 0.6},
	"flames": {"name": "Hot Rod", "kind": 16, "c": ["101114", "ffcf2e", "ff6a12", "c21807"], "need": {"kills": 50}, "acc": "ffe9b0", "live": 2, "power": 0.5, "shine": 0.8},
	"blossom": {"name": "Blossom", "kind": 17, "c": ["15233a", "f7a8c0", "ffe3ea", "7b3a55"], "need": {"kills": 60}, "acc": "e8b45a", "live": 1, "power": 0.3},
	"topo": {"name": "Contour", "kind": 6, "c": ["12201f", "2fbf9a", "0b1413", "7cf0cf"], "need": {"medal": 1}, "acc": "2fbf9a", "live": 2, "power": 0.6},
	"money": {"name": "Fresh Cash", "kind": 13, "c": ["2f6b45", "cfe3c5", "1b4029", "8fc09a"], "need": {"kills": 75}, "acc": "c9a13a"},
	"circuit": {"name": "Hacked", "kind": 10, "c": ["07130d", "28ff7e", "0d2a1c", "b6ffd2"], "need": {"medal": 2}, "acc": "28ff7e", "live": 2, "power": 0.9},
	"magma": {"name": "Magma", "kind": 11, "c": ["17100e", "ff5a14", "ffd03a", "2b1a15"], "need": {"kills": 100}, "acc": "ff7a1e", "live": 1, "power": 0.75, "shine": 0.2},
	"galaxy": {"name": "Deep Space", "kind": 9, "c": ["0a0920", "6a2fd0", "1c7fd6", "ff5fb0"], "need": {"kills": 125}, "acc": "b56cff", "live": 4, "power": 0.8, "shine": 0.6},
	# v0.38.0
	"rust": {"name": "Barn Find", "kind": 24, "c": ["4a5a57", "8a3d16", "c96f2c", "2a1a12"], "need": {"kills": 15}, "acc": "8a5a34"},
	"dazzle": {"name": "Dazzle", "kind": 22, "c": ["0e0f12", "eef1f2", "2f6f9f", "0e0f12"], "need": {"kills": 25}, "acc": "2f6f9f", "shine": 0.4},
	"toxic": {"name": "Toxic", "kind": 12, "c": ["10150f", "4be01a", "e9ff6a", "1f2c1a"], "need": {"kills": 35}, "acc": "4be01a", "live": 1, "power": 0.55, "shine": 0.8},
	"oil": {"name": "Oil Slick", "kind": 21, "c": ["08070d", "1fb5a8", "c23ab8", "e8b03a"], "need": {"kills": 45}, "acc": "1fb5a8", "film": 0.75, "shine": 0.9, "live": 1, "power": 0.4},
	"ghostfire": {"name": "Ghost Fire", "kind": 16, "c": ["0b0d13", "e6fbff", "35b8ff", "1a35c9"], "need": {"kills": 70}, "acc": "bff2ff", "live": 2, "power": 0.9, "shine": 0.8},
	"dragon": {"name": "Dragon Scale", "kind": 19, "c": ["1d5a3c", "07140e", "5fd08a", "c9a13a"], "need": {"kills": 80}, "acc": "c9a13a", "shine": 0.9, "film": 0.12},
	"black_frost": {"name": "Black Frost", "kind": 18, "c": ["04070d", "7fc4ea", "eefaff", "12304f"], "need": {"kills": 90}, "acc": "9fd6f5", "live": 4, "power": 0.9, "shine": 0.8},
	"storm": {"name": "Storm", "kind": 20, "c": ["0c0f1c", "7d8dff", "f2f4ff", "26305e"], "need": {"kills": 110}, "acc": "aab4ff", "live": 3, "power": 1.2, "shine": 0.4},
	"neon": {"name": "Neon Nights", "kind": 23, "c": ["12062b", "ff2fa0", "23e6ff", "ffb02e"], "need": {"medal": 2}, "acc": "23e6ff", "live": 2, "power": 0.8, "shine": 0.6},
	"blood_frost": {"name": "Blood Frost", "kind": 18, "c": ["0a0304", "e0333a", "ffe4e0", "4a0a10"], "need": {"total": 500}, "acc": "ff5a5a", "live": 4, "power": 0.9, "shine": 0.8},
	"damascus": {"name": "Damascus", "kind": 4, "c": ["8d949b", "2a2d31", "d7dde2", "50565c"], "need": {"total": 150}, "acc": "b08a4a", "shine": 0.8},
	"chrome": {"name": "Chrome", "kind": 3, "c": ["0e1216", "8f9aa4", "f8fbfd", "3a434b"], "need": {"total": 250}, "acc": "3a434b", "var": 1.0, "shine": 1.2, "film": 0.12},
	"rose": {"name": "Rose Gold", "kind": 3, "c": ["35110f", "c77768", "ffe0d2", "6b2c26"], "need": {"total": 400}, "acc": "ffe0d2", "shine": 1.1},
	"gold": {"name": "Solid Gold", "kind": 3, "c": ["3a2000", "d99a1c", "fff0a8", "7a4a05"], "need": {"medal": 3}, "acc": "fff0a8", "shine": 1.2},
}

# Skins for what is fitted on a gun. "match" wears the gun's own skin. set: the gun skins it belongs with, and what the two are called together.
const PARTS := {
	"match": {"name": "Match the gun", "need": {}},
	"wrap": {"name": "Camo Wrap", "kind": 49, "c": ["5b5a40", "3a4028", "8a7a55", "1f2216"], "acc": "3a4028", "need": {}, "set": ["Field Issue", ["woodland", "desert"]]},
	"hazard": {"name": "Hazard", "kind": 45, "c": ["e8b412", "17181a", "6d7276", "8a5a10"], "acc": "17181a", "need": {}, "set": ["Condemned", ["rust", "blockwork"]]},
	"ano_red": {"name": "Anodised Red", "kind": 44, "c": ["2a0306", "c0121c", "ff7a72", "6e0a12"], "acc": "d8dde2", "shine": 1.1, "need": {"kills": 5}, "set": ["Track Day", ["carbon", "red_rag"]]},
	"ano_blue": {"name": "Anodised Blue", "kind": 44, "c": ["030a2a", "1450c8", "86b8ff", "0a2470"], "acc": "d8dde2", "shine": 1.1, "need": {"kills": 5}, "set": ["Showroom", ["chrome", "blue_rag"]]},
	"viper": {"name": "Viper", "kind": 46, "c": ["8a6a34", "2a1c10", "e6cf90", "120c07"], "acc": "2a1c10", "shine": 0.7, "need": {"kills": 15}, "set": ["Apex Predator", ["tiger", "leopard"]]},
	"snowcap": {"name": "Snow Cap", "kind": 42, "c": ["12602c", "c3d2cb", "d6e2ea", "9fc0da"], "acc": "c4182a", "live": 4, "power": 1.0, "shine": 0.7, "need": {"kills": 10}, "set": ["Sleigh Ride", ["candy", "whiteout"]]},
	"heat": {"name": "Heat Blued", "kind": 40, "c": ["d8b46a", "a8508c", "3a4fc8", "18244e"], "acc": "d8b46a", "shine": 1.2, "film": 0.45, "need": {"kills": 25}, "set": ["Full Throttle", ["flames", "ghostfire"]]},
	"slime": {"name": "Slime", "kind": 12, "c": ["16101f", "a6ff1f", "f3ff9a", "2a1f38"], "acc": "a6ff1f", "live": 1, "power": 0.8, "shine": 0.9, "need": {"kills": 35}, "set": ["Biohazard", ["toxic", "splatter"]]},
	"holo": {"name": "Hologram", "kind": 33, "c": ["2c3350", "7de0ff", "c6d2ee", "3a4256"], "acc": "f4f7ff", "live": 4, "power": 0.35, "shine": 1.0, "film": 1.1, "need": {"kills": 45}, "set": ["Prism", ["oil", "dazzle"]]},
	"petals": {"name": "Petal Fall", "kind": 36, "c": ["f3dfe2", "f28bb0", "ffe9f0", "e6bccb"], "acc": "e0ac48", "live": 1, "power": 0.3, "shine": 0.7, "need": {"kills": 55}, "set": ["Hanami", ["blossom"]]},
	"coins": {"name": "Coin Hoard", "kind": 48, "c": ["3a2404", "e0a526", "fff2b0", "8a5a0c"], "acc": "fff2b0", "shine": 1.2, "need": {"kills": 65}, "set": ["Payday", ["money"]]},
	"dragon_eye": {"name": "Dragon's Eye", "kind": 34, "c": ["12382a", "ff9a1a", "ffe45a", "c9a13a"], "acc": "c9a13a", "live": 1, "power": 1.1, "shine": 0.7, "need": {"kills": 80}, "set": ["Wyrm", ["dragon"]]},
	"icicles": {"name": "Icicles", "kind": 30, "c": ["060c16", "6fb2dc", "b9d9ea", "16365a"], "acc": "8fd0f2", "live": 4, "power": 1.0, "shine": 0.9, "need": {"kills": 90}, "set": ["Absolute Zero", ["black_frost"]]},
	"molten": {"name": "Molten Core", "kind": 31, "c": ["1a1210", "ff5a10", "ffc42e", "2b1a15"], "acc": "ff7a1e", "live": 1, "power": 0.75, "shine": 0.2, "need": {"kills": 100}, "set": ["Eruption", ["magma"]]},
	"plasma": {"name": "Plasma Coil", "kind": 32, "c": ["1c120c", "3f55ff", "cdd4ff", "8a5528"], "acc": "aab4ff", "live": 3, "power": 1.4, "shine": 0.8, "need": {"kills": 110}, "set": ["Overcharge", ["storm"]]},
	"stars": {"name": "Star Signs", "kind": 35, "c": ["0a0c26", "7f8cff", "ffffff", "2a1c5a"], "acc": "b56cff", "live": 4, "power": 1.2, "shine": 0.6, "need": {"kills": 125}, "set": ["Event Horizon", ["galaxy"]]},
	"code": {"name": "Falling Code", "kind": 47, "c": ["030806", "1fe06a", "d8ffe6", "06301a"], "acc": "1fe06a", "live": 2, "power": 1.3, "need": {"medal": 1}, "set": ["Zero Day", ["circuit", "topo"]]},
	"arcade": {"name": "High Score", "kind": 38, "c": ["0c0820", "ff3fa4", "2fe8ff", "ffd23a"], "acc": "2fe8ff", "live": 1, "power": 0.9, "shine": 0.5, "need": {"medal": 2}, "set": ["Insert Coin", ["neon"]]},
	"royal": {"name": "Royal", "kind": 39, "c": ["2c0a44", "d99a1c", "fff0a8", "7a4a05"], "acc": "e0203a", "live": 4, "power": 0.6, "shine": 1.2, "need": {"medal": 3}, "set": ["Kingpin", ["gold"]]},
	"gilded": {"name": "Gilded", "kind": 43, "c": ["0d0d10", "d99a1c", "fff0a8", "7a4a05"], "acc": "d99a1c", "shine": 1.0, "need": {"total": 200}, "set": ["Heirloom", ["damascus", "rose"]]},
	"veins": {"name": "Living Veins", "kind": 41, "c": ["1c0407", "e01226", "ff8a7a", "3c070d"], "acc": "e01226", "live": 5, "power": 1.3, "shine": 0.9, "need": {"total": 450}, "set": ["Bloodline", ["blood_frost"]]},
}

var log_fn := Callable()
var _shader: Shader
var _baked := {}                         # "texture id|skin|where" -> WeakRef of the painted texture, null while it is being made, false if it can't be
var _recent: Array = []                  # the last few painted textures, held on to
var _mats := {}                          # "material id|skin|set|texture id" -> WeakRef of the painted material
var _live_of := {}                       # the game's shader's id -> the same with the moving light in it, or null
var _over: Shader
var _queue: Array = []
var _busy := false


static func names() -> Array:
	return SKINS.keys()


static func part_names() -> Array:
	return PARTS.keys()


## What a skin is made of, gun skin or part skin; {} for none.
static func def_of(skin: String) -> Dictionary:
	return SKINS[skin] if SKINS.has(skin) else (PARTS[skin] if PARTS.has(skin) and skin != "match" else {})


## The name of the set a gun skin and a part skin make, "" if they are none.
static func set_of(skin: String, part_skin: String) -> String:
	var s: Array = (PARTS.get(part_skin, {}) as Dictionary).get("set", [])
	return String(s[0]) if s.size() == 2 and (s[1] as Array).has(skin) else ""


## Puts a skin ("" = the gun's own paint) on everything of the gun under this node, and one on what is fitted on it. Cheap when nothing changed.
func paint(host: Node3D, item: ItemData, skin: String, look_again := true, part_skin := "") -> void:
	if host == null or not is_instance_valid(host) or item == null:
		return
	if not SKINS.has(skin):
		skin = ""
	if not PARTS.has(part_skin):
		part_skin = ""
	var both := set_of(skin, part_skin)
	var on_parts := skin if part_skin == "match" else part_skin
	var want := [skin + ("+" if both != "" else ""), on_parts + ("+" if both != "" else "")]
	if String(host.get_meta(ON, "")) == skin and String(host.get_meta(PARTS_ON, "")) == want[1] and (not look_again or (skin == "" and on_parts == "")):
		return
	var glow := Color(0, 0, 0, 0)
	if both != "":
		glow = Color(String(def_of(part_skin).c[1])).lerp(Color(String(def_of(part_skin).c[2])), 0.35)
		glow.a = 0.65
	var parts := _parts(host)
	# 0.40.0: the gun's own magazine, grip, stock and sights wear the attachments' skin, if there is one; else the gun's
	var on_own := skin if part_skin in ["", "match"] else part_skin
	var waiting := _paint_all(parts, parts, item, skin, glow, "", on_own)
	host.set_meta(ON, "..." if waiting else skin)
	waiting = false
	for holder: Node in _holders(host):
		var meshes := _part_meshes(holder)
		waiting = _paint_all(meshes, parts, item, on_parts, glow, String(item.id) + String(holder.name).left(6), on_parts) or waiting
	host.set_meta(PARTS_ON, "..." if waiting else want[1])


func _paint_all(meshes: Array, gun: Array, item: ItemData, skin: String, glow: Color, where: String, on_own: String) -> bool:
	var waiting := false
	for mi: MeshInstance3D in meshes:
		for i in mi.mesh.get_surface_count():
			var now := mi.get_active_material(i)
			if now == null:
				continue
			var own: Material = now.get_meta(&"ga_own", now)
			var shown := _texture_of(own)
			if shown != null and shown.has_meta(&"ga_from"):     # restyled after it was painted: its own texture back first
				own = _with_texture(own, shown.get_meta(&"ga_from"))
				now.set_meta(&"ga_own", own)
			if skin == "" and on_own == "":
				if own != now:
					mi.set_surface_override_material(i, own)
				continue
			var tex := _texture_of(own)
			if tex == null or (where != "" and tex.get_width() < 96):     # the game's small plain textures are shared by everything
				continue
			var painted: Variant = _bake(tex, skin, on_own, meshes, gun, item, where)
			if painted == null:
				waiting = true
				continue
			if not (painted is Texture2D):
				continue
			var mat := _material(own, skin, on_own, painted, glow)
			if now != mat:
				mi.set_surface_override_material(i, mat)
	return waiting


# The meshes that are the gun: not the arms, not what is fitted on it, not rounds or glass.
func _parts(host: Node3D) -> Array:
	var out: Array = []
	for node: Node in host.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		var skel := mi.get_node_or_null(mi.skeleton) as Skeleton3D if mi.skin != null else null
		if skel != null and skel.find_bone("hand_L") >= 0:
			continue
		var name_l := String(mi.name).to_lower()
		name_l = name_l.replace("handle", "").replace("handguard", "").replace("outer_shell", "")       # v0.38.0: a grip is not a hand
		if NOT_GUN.any(func(w: String) -> bool: return name_l.contains(w)):
			continue
		var at := node
		var ours := false
		while at != null and at != host:
			if String(at.name).begins_with("GA") and not at.has_meta(&"ga_paint"):
				ours = true
				break
			at = at.get_parent()
		if not ours:
			out.append(mi)
	# 0.40.0: in first person the game's own gun is still there, hidden, under a mod's gun. Its meshes hang on bones, a mod gun's do not.
	# It is not this gun: measured along with it, it put every pattern in the wrong place and size.
	if out.any(func(mi: MeshInstance3D) -> bool: return mi.skin == null):
		out = out.filter(func(mi: MeshInstance3D) -> bool: return mi.skin == null)
	return out


# What is fitted on the gun: the holders main.gd put there. On the LMG a stock can be the gun's own (ga_paint): that is the gun's.
func _holders(host: Node3D) -> Array:
	return host.find_children("GA*", "Node3D", true, false).filter(func(n: Node) -> bool:
		return not n.has_meta(&"ga_paint") and HOLDERS.any(func(h: String) -> bool: return String(n.name).begins_with(h)) and String(n.name) not in ["GALasers", "GALaserBeam"])


func _part_meshes(holder: Node) -> Array:
	var out: Array = []
	for node: Node in holder.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		var at := node
		var skip := false
		while at != holder:
			var n := String(at.name).to_lower()
			skip = skip or String(at.name).begins_with("GA") or NOT_PART.any(func(w: String) -> bool: return n.contains(w))
			at = at.get_parent()
		if not skip:
			out.append(mi)
	return out


static func _texture_of(mat: Material) -> Texture2D:
	var base := mat as BaseMaterial3D
	if base != null:
		return base.albedo_texture if base.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED else null
	var sm := mat as ShaderMaterial
	return sm.get_shader_parameter(&"albedo_texture") as Texture2D if sm != null else null


func _with_texture(own: Material, tex: Texture2D) -> Material:
	var mat := own.duplicate() as Material
	mat.remove_meta(&"ga_own")
	if mat is BaseMaterial3D:
		(mat as BaseMaterial3D).albedo_texture = tex
		(mat as BaseMaterial3D).albedo_color = Color.WHITE
	else:
		(mat as ShaderMaterial).set_shader_parameter(&"albedo_texture", tex)
		(mat as ShaderMaterial).set_shader_parameter(&"albedo_color", Color.WHITE)
	return mat


func _material(own: Material, skin: String, on_own: String, tex: Texture2D, glow: Color) -> Material:
	var key := "%d|%s/%s|%s|%d" % [own.get_instance_id(), skin, on_own, glow.to_html(), tex.get_instance_id()]
	var had: WeakRef = _mats.get(key)
	if had != null and had.get_ref() != null:
		return had.get_ref()
	if _mats.size() > 200:
		for k: String in _mats.keys():
			if (_mats[k] as WeakRef).get_ref() == null:
				_mats.erase(k)
	var mat := _with_texture(own, tex)
	mat.set_meta(&"ga_own", own)
	var def := def_of(skin)
	var def2 := def_of(on_own)
	if tex.has_meta(&"ga_map") and (glow.a > 0.0 or [def, def2].any(func(d: Dictionary) -> bool: return d.has("live") or d.has("shine") or d.has("film"))):
		var top: ShaderMaterial = null
		if mat is ShaderMaterial:
			var sh := _live_shader((mat as ShaderMaterial).shader)
			if sh != null:
				(mat as ShaderMaterial).shader = sh
				top = mat
		elif mat.next_pass == null:
			if _over == null:
				_over = Shader.new()
				_over.code = Paint.LIVE_OVER % Paint.LIVE_UNIFORMS
			top = ShaderMaterial.new()
			top.shader = _over
			top.set_shader_parameter(&"albedo_texture", tex)
			mat.next_pass = top
		if top != null:
			top.set_shader_parameter(&"ga_map", tex.get_meta(&"ga_map"))
			for two: Array in [["", def], ["2", def2]]:
				var d: Dictionary = two[1]
				top.set_shader_parameter("ga_mode" + String(two[0]), int(d.get("live", 0)))
				top.set_shader_parameter("ga_power" + String(two[0]), float(d.get("power", 0.0)) * 0.55)
				top.set_shader_parameter("ga_shine" + String(two[0]), (0.0 if d.is_empty() else float(d.get("shine", 0.25))) * 0.34)
				top.set_shader_parameter("ga_film" + String(two[0]), float(d.get("film", 0.0)) * 0.34)
			top.set_shader_parameter(&"ga_set", glow)
	_mats[key] = weakref(mat)
	return mat


# The game's gun shader with the moving light added at the end of its fragment(); null if that can't be done (the skin is then only painted).
func _live_shader(from: Shader) -> Shader:
	if from == null:
		return null
	var id := from.get_instance_id()
	if _live_of.has(id):
		return _live_of[id]
	_live_of[id] = null
	var code := from.code
	var at := RegEx.create_from_string("void\\s+fragment\\s*\\(\\s*\\)\\s*\\{").search(code)
	var top := RegEx.create_from_string("shader_type\\s+spatial\\s*;").search(code)
	if at == null or top == null or not code.contains("albedo_texture") or code.contains("ga_map"):
		return null
	var depth := 1
	var end := at.get_end()
	while end < code.length() and depth > 0:
		var ch := code[end]
		if ch == "/" and code.substr(end, 2) == "//":        # a brace in a remark is none
			end = maxi(code.find("\n", end), end + 1)
			continue
		depth += 1 if ch == "{" else (-1 if ch == "}" else 0)
		end += 1
	if depth != 0:
		return null
	var modes := RegEx.create_from_string("render_mode[^;]*;").search(code)
	var into := "ALBEDO" if modes != null and modes.get_string().contains("unshaded") else "EMISSION"
	# where it looks up its own texture, word for word, so the light lies on the paint whatever the shader does to it
	var uv := "UV"
	var look := RegEx.create_from_string("texture\\s*\\(\\s*albedo_texture\\s*,\\s*([A-Za-z_][A-Za-z0-9_]*(?:\\s*\\*\\s*uv_tiling)?)\\s*\\)").search(code.substr(at.get_start(), end - at.get_start()))
	if look != null:
		uv = look.get_string(1)
	for how: String in ([uv] if uv == "UV" else [uv, "UV"]):
		var sh := Shader.new()
		var start := top.get_end() if modes == null else maxi(top.get_end(), modes.get_end())
		sh.code = code.substr(0, start) + Paint.LIVE_UNIFORMS + code.substr(start, end - 1 - start) + Paint.LIVE_LINE % [how, how, into] + code.substr(end - 1)
		if sh.get_shader_uniform_list().any(func(u: Dictionary) -> bool: return String(u.name) == "ga_map"):
			_live_of[id] = sh
			return sh
	if log_fn.is_valid():
		log_fn.call("skins: the game's gun shader is not as expected: skins are painted, without the moving light")
	return null


# The painted texture; null while it is being made, false if there is none to be had.
func _bake(tex: Texture2D, skin: String, on_own: String, meshes: Array, gun: Array, item: ItemData, where: String) -> Variant:
	var key := "%d|%s/%s|%s" % [tex.get_instance_id(), skin, on_own, where]
	if _baked.has(key):
		var had: Variant = _baked[key]
		if had == null or had is bool:
			return had
		var t: Variant = (had as WeakRef).get_ref()
		if t != null:
			_hold(t)
			return t
	if DisplayServer.get_name() == "headless" or meshes.is_empty() or gun.is_empty():
		return null
	_baked[key] = null
	_queue.append([key, tex, [skin, on_own], _sheets(tex, meshes, gun, item)])
	if not _busy:
		_work.call_deferred()
	return null


func _hold(tex: Texture2D) -> void:
	_recent.erase(tex)
	_recent.append(tex)
	if _recent.size() > KEEP:
		_recent.pop_front()


# The gun laid out flat as its texture is, every corner remembering where on the gun it is (metres: z along the barrel, y up)
# and which way it faces.
func _sheets(tex: Texture2D, meshes: Array, parts: Array, item: ItemData) -> ArrayMesh:
	var root := (parts[0] as Node3D).global_transform.affine_inverse()
	var box := AABB()
	var have := false
	var whole := _whole_meshes(parts)        # a gun with its magazine or stock cut away is painted whole: they come back
	var copies := func(mi: MeshInstance3D) -> bool: return COPIES.any(func(w: String) -> bool: return String(mi.name).to_lower().contains(w))
	var body := parts.filter(func(mi: MeshInstance3D) -> bool: return not copies.call(mi) and not String(mi.name).to_lower().begins_with("bow_"))      # a crossbow's bow is wider than the gun is long
	if body.is_empty():
		body = parts
	for mi: MeshInstance3D in body:
		var b := (root * mi.global_transform) * (whole[mi] as Mesh).get_aabb()
		box = box.merge(b) if have else b
		have = true
	# which way round the gun is in its file: the longest side is the barrel's, the muzzle is the thin end, and the barrel sits high
	var axes := [0, 1, 2]
	axes.sort_custom(func(a: int, b: int) -> bool: return box.size[a] > box.size[b])
	var ends := [[INF, -INF], [INF, -INF]]
	var tip := 0.05 if bool(item.get(&"long_gun")) else 0.12      # v0.38.0: a foregrip close behind the muzzle does not count
	for mi: MeshInstance3D in body:
		var xf := root * mi.global_transform
		for i in (whole[mi] as Mesh).get_surface_count():
			for q: Vector3 in (whole[mi] as Mesh).surface_get_arrays(i)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
				var w := xf * q
				var t: float = (w[axes[0]] - box.position[axes[0]]) / maxf(box.size[axes[0]], 0.0001)
				var e := 0 if t < tip else (1 if t > 1.0 - tip else -1)
				if e >= 0:
					ends[e][0] = minf(ends[e][0], w[axes[1]])
					ends[e][1] = maxf(ends[e][1], w[axes[1]])
	var muzzle := 0 if ends[0][1] - ends[0][0] <= ends[1][1] - ends[1][0] else 1
	var flip := [muzzle == 1, (ends[muzzle][0] + ends[muzzle][1]) * 0.5 < box.get_center()[axes[1]], false]
	var along := Vector3.ZERO
	along[axes[0]] = -1.0 if flip[0] else 1.0        # from the muzzle back
	var high := Vector3.ZERO
	high[axes[1]] = -1.0 if flip[1] else 1.0
	flip[2] = along.cross(high)[axes[2]] < 0.0
	var real := 0.85 if bool(item.get(&"long_gun")) else 0.27
	var scale_to := real / maxf(box.size[axes[0]], 0.0001)
	# the same height on every gun: the barrel's middle, so a sky or a drip falls on the receiver whatever hangs below
	var bore: float = (ends[muzzle][0] + ends[muzzle][1]) * 0.5 - box.position[axes[1]]
	var lift: float = (0.135 if bool(item.get(&"long_gun")) else 0.110) - (box.size[axes[1]] - bore if flip[1] else bore) * scale_to
	var mesh := ArrayMesh.new()
	var size := _size_of(tex)
	if meshes != parts:
		whole = _whole_meshes(meshes)
	for mi: MeshInstance3D in meshes:
		if copies.call(mi) and meshes.size() > 1:
			continue
		var word := String(mi.name).to_lower()
		var its_own := 1.0 if meshes == parts and Own.is_own_part(word) else 0.0
		var accent := 1.0 if ACCENT.any(func(w: String) -> bool: return word.contains(w)) else 0.0
		var xf := root * mi.global_transform
		var turn := xf.basis.orthonormalized()
		var shape := whole[mi] as Mesh
		for i in shape.get_surface_count():
			var mat := mi.get_active_material(i) if i < mi.mesh.get_surface_count() else shape.surface_get_material(i)
			if mat == null or _own_texture(mat) != tex:
				continue
			var a := shape.surface_get_arrays(i)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var uv: Variant = a[Mesh.ARRAY_TEX_UV]
			if v.is_empty() or not (uv is PackedVector2Array) or (uv as PackedVector2Array).size() != v.size():
				continue
			var nr: Variant = a[Mesh.ARRAY_NORMAL]
			var at := PackedVector2Array()
			at.resize(v.size())
			var pos := PackedFloat32Array()
			pos.resize(v.size() * 4)
			var nor := PackedFloat32Array()
			nor.resize(v.size() * 4)
			for k in v.size():
				at[k] = (uv as PackedVector2Array)[k] * Vector2(size)
				var q := (xf * v[k] - box.position) * scale_to
				for d in 3:
					if flip[d]:
						q[axes[d]] = box.size[axes[d]] * scale_to - q[axes[d]]
				var m := turn * (nr as PackedVector3Array)[k] if nr is PackedVector3Array else Vector3.UP
				for d in 3:
					if flip[d]:
						m[axes[d]] = -m[axes[d]]
				pos[k * 4] = q[axes[2]]
				pos[k * 4 + 1] = q[axes[1]] + lift
				pos[k * 4 + 2] = q[axes[0]]
				pos[k * 4 + 3] = its_own
				nor[k * 4] = m[axes[2]]
				nor[k * 4 + 1] = m[axes[1]]
				nor[k * 4 + 2] = m[axes[0]]
				nor[k * 4 + 3] = accent
			var out := []
			out.resize(Mesh.ARRAY_MAX)
			out[Mesh.ARRAY_VERTEX] = at
			out[Mesh.ARRAY_TEX_UV] = uv
			out[Mesh.ARRAY_CUSTOM0] = pos
			out[Mesh.ARRAY_CUSTOM1] = nor
			out[Mesh.ARRAY_INDEX] = a[Mesh.ARRAY_INDEX]
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES
				| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	mesh.set_meta(&"long", 1.0 / real)
	if meshes == parts:
		mesh.set_meta(&"boxes", Own.BOXES.get(String(item.id), []))
		mesh.set_meta(&"rounds", Own.ROUNDS.get(String(item.id), []))
	return mesh


static func _own_texture(mat: Material) -> Texture2D:
	var t := _texture_of(mat.get_meta(&"ga_own", mat))
	return t.get_meta(&"ga_from", t) if t != null else null


func _whole_meshes(parts: Array) -> Dictionary:
	var out := {}
	for mi: MeshInstance3D in parts:
		out[mi] = mi.mesh
	for mi: MeshInstance3D in parts:
		var at: Node = mi
		while at != null:
			for pair: Variant in at.get_meta(&"ga_meshes", []) if at.has_meta(&"ga_meshes") else []:
				if pair is Array and (pair as Array).size() == 2 and is_instance_valid(pair[0]) and pair[0] == mi and pair[1] is Mesh:
					out[mi] = pair[1]
					break
			at = at.get_parent()
	return out


func _size_of(tex: Texture2D) -> Vector2i:
	var s := Vector2i(tex.get_size())
	var most := maxi(maxi(s.x, s.y), 1)
	var up := maxi(1, ceili(768.0 / most))            # a small texture has too few dots for a pattern
	return Vector2i(mini(s.x * up, SIZE_MAX), mini(s.y * up, SIZE_MAX))


func _work() -> void:
	if _busy or _queue.is_empty() or not is_inside_tree():
		return
	_busy = true
	while not _queue.is_empty():
		var job: Array = _queue.pop_front()
		var made := await _render(job[1], job[2][0], job[3], Vector2i.ZERO, job[2][1])
		if made == null:                     # never tried again and again: the gun keeps its own paint
			_baked[job[0]] = false
			if log_fn.is_valid():
				log_fn.call("skins: %s could not be painted on this gun" % " / ".join(job[2]))
			continue
		made.set_meta(&"ga_from", job[1])
		_baked[job[0]] = weakref(made)
		_hold(made)
	_busy = false


func _render(tex: Texture2D, skin: String, mesh: ArrayMesh, size := Vector2i.ZERO, on_own := "") -> Texture2D:
	if mesh.get_surface_count() == 0:
		return null
	if _shader == null:
		_shader = Shader.new()
		_shader.code = Paint.PAINT
	var small := size != Vector2i.ZERO        # a picture for the menu
	# [skin, 0 everywhere / 1 not on the gun's own attachments / 2 only there]
	var coats: Array = [[skin, 0]] if small or on_own == skin else [[skin, 1], [on_own, 2]].filter(func(c: Array) -> bool: return c[0] != "")
	if not small:
		size = _size_of(tex)
	var views: Array = []
	for map: bool in ([false] if small else [false, true]):
		var vp := SubViewport.new()
		vp.size = size / 2 if map else size
		vp.disable_3d = true
		vp.transparent_bg = true
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		var brushes: Array = coats.map(func(c: Array) -> ShaderMaterial: return _brush(tex, String(c[0]), int(c[1]), map, mesh))
		var sc := Vector2(vp.size) / Vector2(size)
		if map:
			var none := ColorRect.new()
			none.color = Color.BLACK
			none.size = Vector2(vp.size)
			vp.add_child(none)
		else:
			var back := TextureRect.new()     # whatever isn't on the gun right now keeps its own paint
			back.texture = tex
			back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			back.size = Vector2(size)
			vp.add_child(back)
		# drawn a little to every side first, so the edges of each piece don't show the background
		for off: Vector2 in [Vector2(-3, 0), Vector2(3, 0), Vector2(0, -3), Vector2(0, 3), Vector2(-1.5, -1.5), Vector2(1.5, -1.5), Vector2(-1.5, 1.5), Vector2(1.5, 1.5), Vector2.ZERO]:
			for mat: ShaderMaterial in brushes:
				var m := MeshInstance2D.new()
				m.mesh = mesh
				m.material = mat
				m.scale = sc
				m.position = off
				vp.add_child(m)
		add_child(vp)
		views.append(vp)
	# 0.40.0: drawn once everything in it is ready, and looked at: a sheet that came back with nothing on it is drawn again
	var sheets: Array = []
	for go in 4:
		await get_tree().process_frame
		await get_tree().process_frame
		for vp: Variant in views:
			if is_instance_valid(vp):
				(vp as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
		for i in 2:
			await RenderingServer.frame_post_draw
		sheets.clear()
		for vp: Variant in views:
			if is_instance_valid(vp):
				sheets.append((vp as SubViewport).get_texture().get_image())
		if sheets.size() != views.size() or small or _drawn(sheets[1]):
			break
	for vp: Variant in views:
		if is_instance_valid(vp):
			(vp as SubViewport).queue_free()
	if sheets.size() != views.size() or (not small and not _drawn(sheets[1])):
		return null
	var out: Array = []
	for img: Image in sheets:
		if img == null or img.is_empty():
			return null
		img.convert(Image.FORMAT_RGB8 if out.is_empty() else Image.FORMAT_RGBA8)      # the map's alpha: 1 the gun's skin, 0 its attachments'
		img.generate_mipmaps()
		out.append(ImageTexture.create_from_image(img))
	if out.size() == 2:
		(out[0] as Texture2D).set_meta(&"ga_map", out[1])
	return out[0]


# The map is black where nothing was drawn, and never without blue where something was (how far back on the gun the spot is).
static func _drawn(map: Image) -> bool:
	if map == null or map.is_empty():
		return false
	for y in 48:
		for x in 48:
			if map.get_pixel((x * 2 + 1) * map.get_width() / 96, (y * 2 + 1) * map.get_height() / 96).b > 0.015:
				return true
	return false


func _brush(tex: Texture2D, skin: String, only: int, map: bool, mesh: ArrayMesh) -> ShaderMaterial:
	var def := def_of(skin)
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	mat.set_shader_parameter(&"src", tex)
	mat.set_shader_parameter(&"kind", int(def.kind))
	mat.set_shader_parameter(&"var", float(def.get("var", 0.0)))
	mat.set_shader_parameter(&"map", map)
	mat.set_shader_parameter(&"long1", float(mesh.get_meta(&"long", 1.0)))
	mat.set_shader_parameter(&"acc", Color(String(def.get("acc", def.c[1]))))
	for i in 4:
		mat.set_shader_parameter("c%d" % i, Color(String(def.c[i])))
	mat.set_shader_parameter(&"only", only)
	var at := PackedVector4Array()
	var lean := PackedFloat32Array()
	for b: Array in mesh.get_meta(&"boxes", []):
		at.append(Vector4(b[0], b[1], b[2], b[3]))
		lean.append(deg_to_rad(float(b[4])))
	mat.set_shader_parameter(&"boxes", at.size())
	at.resize(8)
	lean.resize(8)
	mat.set_shader_parameter(&"box", at)
	mat.set_shader_parameter(&"lean", lean)
	var r: Array = mesh.get_meta(&"rounds", [])
	mat.set_shader_parameter(&"rounds", Vector4(r[0], r[1], r[2], r[3]) if not r.is_empty() else Vector4.ZERO)
	return mat


# ---- small pictures for the menu
var _swatches := {}


func swatches_ready() -> int:
	return _swatches.values().filter(func(t: Variant) -> bool: return t != null).size()


func swatch(skin: String) -> Texture2D:
	if skin == "" or skin == "match":
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		g.colors = PackedColorArray([Color(0.62, 0.64, 0.67), Color(0.36, 0.38, 0.41), Color(0.14, 0.15, 0.17)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill_to = Vector2(0.12, 1.0)
		return t
	if def_of(skin).is_empty() or DisplayServer.get_name() == "headless":
		return null
	if not _swatches.has(skin):
		_swatches[skin] = null
		_draw_swatch(skin)
	return _swatches[skin]


# A curved piece of metal, 17 x 6 cm, painted like a gun.
func _draw_swatch(skin: String) -> void:
	var size := Vector2i(320, 112)
	var img := Image.create(4, 4, false, Image.FORMAT_RGB8)
	img.fill(Color(0.32, 0.32, 0.32))
	var mesh := ArrayMesh.new()
	var v := PackedVector2Array()
	var uv := PackedVector2Array()
	var pos := PackedFloat32Array()
	var nor := PackedFloat32Array()
	var idx := PackedInt32Array()
	for i in 9:
		for x in 2:
			var t := i / 8.0
			v.append(Vector2(x * size.x, t * size.y))
			uv.append(Vector2(0.5, 0.5))
			pos.append_array([0.0, 0.13 - 0.06 * t, 0.30 + 0.17 * x, 0.0])
			nor.append_array([1.0, 0.9 - 1.5 * t, 0.0, 0.0])
			if i < 8 and x == 0:
				idx.append_array([i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 1, i * 2 + 3, i * 2 + 2])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_CUSTOM0] = pos
	a[Mesh.ARRAY_CUSTOM1] = nor
	a[Mesh.ARRAY_INDEX] = idx
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES
		| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	mesh.set_meta(&"long", 1.3)
	_swatches[skin] = await _render(ImageTexture.create_from_image(img), skin, mesh, size)


func _exit_tree() -> void:
	_queue.clear()
