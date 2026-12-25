extends Node
## Gun Attachments 0.23: reshape_parts.gd only tells which guns are Reshape Arms' (left alone), and
## nothing in Gun Attachments loads Reshape Arms' files or fits to its guns.
const RP := preload("res://mods/gun_attachments/reshape_parts.gd")
var pass_n := 0
var fail_n := 0
func ok(c: bool, w: String) -> void:
	if c: pass_n += 1
	else:
		fail_n += 1
		print("FAIL: ", w)
func _ready() -> void:
	await get_tree().process_frame
	var rp = RP.new()
	ok(rp.gm(get_tree()) == null and not rp.is_gun(get_tree(), &"glock19"), "no Reshape Arms: nothing is a Reshape gun")
	var gm := Node.new()
	gm.set_script(load("res://test/rs_gm.gd"))
	add_child(gm)
	var H := load("res://test/holder.gd") as Script
	var mags := Node.new(); mags.set_script(H); mags.set(&"gm", gm)
	var combat := Node.new(); combat.set_script(H); combat.set(&"mags", mags)
	var player := Node.new(); player.set_script(H); player.set(&"combat", combat)
	player.add_to_group(&"player")
	add_child(player)
	ok(rp.gm(get_tree()) == gm, "manager found through the player's Combat node")
	ok(rp.is_gun(get_tree(), &"glock19") and rp.is_gun(get_tree(), &"glock19_rds") and rp.is_gun(get_tree(), &"mp15_sbr"), "its guns are recognised")
	ok(not rp.is_gun(get_tree(), &"pistol") and not rp.is_gun(get_tree(), &"ar15") and not rp.is_gun(get_tree(), &"deagle"), "the game's and GA's guns are not")
	for m in ["options", "fit", "owned", "def_of", "icon_of", "preview", "stat_mult", "foreign_defs", "part_scene", "quiet_reshape_menu", "fitted"]:
		ok(not rp.has_method(m), "no " + m + " any more")
	# no Reshape Arms file is read anywhere in Gun Attachments
	var dir := "res://mods/gun_attachments/"
	var found: Array[String] = []
	var stack: Array[String] = [dir]
	while not stack.is_empty():
		var d: String = stack.pop_back()
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".gd") or f.ends_with(".json") or f.ends_with(".tscn"):
				var t := FileAccess.get_file_as_string(d + f)
				if t.contains("res://mods/reshape_arms/") or t.contains("rs_model") or t.contains("\"rs_item\""):
					found.append(d + f)
		for sub in DirAccess.get_directories_at(d):
			stack.append(d + sub + "/")
	ok(found.is_empty(), "no Reshape Arms file paths or borrowed-model fields: %s" % str(found))
	var main := FileAccess.get_file_as_string(dir + "main.gd")
	ok(main.contains("if is_inside_tree() and _rs.is_gun(get_tree(), gun):\n\t\treturn false"), "can_fit: nothing fits a Reshape gun")
	ok(main.contains("return 1.0                      # v0.23 (jo): Reshape Arms' guns keep their own spread"), "spread untouched on Reshape guns")
	ok(main.contains("return Vector3.INF              # v0.23"), "ADS muzzle untouched on Reshape guns")
	ok(main.contains("fit its parts with T"), "U on a Reshape gun points to T")
	ok(not main.contains("KEY_T"), "T is not this mod's key")
	ok(main.contains("const OLD_RS_PARTS := {\"rs_supp\": \"gk_supp\", \"rs_duty\": \"gk_duty\", \"rs_scout\": \"gk_scout\", \"rs_vfg\": \"gk_vfg\"}"), "old borrowed parts go back as their items")
	print("RESULT %d passed, %d failed" % [pass_n, fail_n])
	get_tree().quit(1 if fail_n else 0)
