extends SceneTree
func _load(p: String) -> Node3D:
	var doc := GLTFDocument.new(); var st := GLTFState.new(); doc.append_from_file(p, st); return doc.generate_scene(st) as Node3D
func _initialize() -> void:
	var game := _load("res://Base_Rifle.glb"); root.add_child(game)
	var idle := _load("res://Rifle_Idle.glb")
	await process_frame
	var iap := idle.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var an := iap.get_animation(iap.get_animation_list()[0])
	for k in 3: print("track ", an.track_get_path(k))
	print("game tree: ", game.name)
	for n in game.get_children(): print("  ", n.name, " ", n.get_class())
	print("idle tree: ", idle.name)
	for n in idle.get_children(): print("  ", n.name, " ", n.get_class())
	var ts: Skeleton3D
	for s in game.find_children("*", "Skeleton3D", true, false):
		if (s as Skeleton3D).get_bone_count() > 20: ts = s
	print("skel path from game: ", game.get_path_to(ts))
	var ub := ts.find_bone("upper_arm_L")
	print("before ", ts.get_bone_pose_rotation(ub))
	var gap := AnimationPlayer.new(); game.add_child(gap); gap.root_node = gap.get_path_to(game)
	var lib := AnimationLibrary.new(); lib.add_animation("idle", an); gap.add_animation_library("", lib)
	gap.play("idle"); gap.seek(0.0, true); gap.advance(0)
	print("after ", ts.get_bone_pose_rotation(ub))
	await process_frame
	print("after frame ", ts.get_bone_pose_rotation(ub))
	quit()
