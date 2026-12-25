extends "res://kit_game.gd"
## the game's own shotgun reload as it is: -- <n> <out.png> <side|fp|left>
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); await setup("sawn_off"); ours.visible = false
	for m: MeshInstance3D in game.find_children("*", "MeshInstance3D", true, false): if not ours.is_ancestor_of(m): m.visible = true
	await sheet(int(a[0]), a[1], a[2]); quit()
func write_pose(p: Dictionary) -> void: pass
func pose(t: float) -> Dictionary: seek("reload", t); return {}
