extends RefCounted
## Gun Attachments 0.23: tells which guns are Reshape Arms' own, so this mod leaves them alone.
##
## Reshape Arms' guns, their parts and its T menu are Reshape Arms' alone: this mod fits nothing to
## them, changes nothing in their spread or aim, and uses none of Reshape Arms' models or files. This
## only finds Reshape Arms' gun manager (through the player's Combat node) and asks it
## has_attachments(gun) and _base_of(gun). Without Reshape Arms it always answers false.
## (0.19-0.22 put Reshape's parts in this mod's gunsmith and its part models on this mod's guns;
## the Reshape Arms creator asked us not to, so that is gone.)

var _gm: Object = null


## Reshape Arms' gun manager, or null when Reshape Arms is not running.
func gm(tree: SceneTree) -> Object:
	if _gm != null and is_instance_valid(_gm):
		return _gm
	_gm = null
	if tree == null:
		return null
	for p: Node in tree.get_nodes_in_group(&"player"):
		var combat: Variant = p.get(&"combat") if "combat" in p else null
		if not (combat is Object) or not is_instance_valid(combat) or not ("mags" in (combat as Object)):
			continue
		var mags: Variant = (combat as Object).get(&"mags")
		if not (mags is Object) or not is_instance_valid(mags) or not ("gm" in (mags as Object)):
			continue
		var g: Variant = (mags as Object).get(&"gm")
		if g is Object and is_instance_valid(g) and (g as Object).has_method(&"att_set") \
				and (g as Object).has_method(&"has_attachments"):
			_gm = g
			return _gm
	return null


func base_of(g: Object, gun: StringName) -> String:
	return String(g.call(&"_base_of", String(gun))) if g.has_method(&"_base_of") else String(gun)


## True when this gun is one of Reshape Arms' guns with its own parts.
func is_gun(tree: SceneTree, gun: StringName) -> bool:
	var g := gm(tree)
	return g != null and bool(g.call(&"has_attachments", base_of(g, gun)))
