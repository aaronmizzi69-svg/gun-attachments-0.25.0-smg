extends SceneTree
func _load(p: String) -> Node:
	var doc := GLTFDocument.new(); var st := GLTFState.new()
	doc.append_from_file(p, st); return doc.generate_scene(st)
func _sk(n: Node) -> Skeleton3D:
	for s in n.find_children("*", "Skeleton3D", true, false): if (s as Skeleton3D).get_bone_count() > 20: return s
	return null
func _aabb(n: Node, rel: Node3D) -> AABB:
	var box := AABB(); var first := true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.skin != null: continue
		var xf := rel.global_transform.affine_inverse() * mi.global_transform
		var b := xf * mi.get_aabb()
		box = b if first else box.merge(b); first = false
	return box
func _initialize() -> void:
	var src := _load("res://smg_src.glb"); root.add_child(src)
	var game := _load("res://Base_Rifle.glb"); root.add_child(game)
	var gi := _load("res://Rifle_Idle.glb"); root.add_child(gi)
	var ga := _load("res://ga_smg.glb"); root.add_child(ga)
	await process_frame
	var ap := src.find_child("AnimationPlayer", true, false) as AnimationPlayer
	ap.play("allanims"); ap.seek(0.0, true); ap.advance(0)
	var ss := _sk(src)
	print("SRC skel global ", ss.global_transform)
	var smg := src.find_child("smg", true, false) as Node3D
	print("SRC smg global ", smg.global_transform)
	print("SRC gun aabb (smg local) ", _aabb(smg, smg))
	print("SRC gun aabb (root) ", _aabb(smg, src as Node3D))
	for b in ["L_arm_02","L_elbow_03","L_wrist_04","R_arm_025","R_elbow_026","R_wrist_027","root_01"]:
		var i := ss.find_bone(b)
		print("SRC ", b, " ", ss.global_transform * ss.get_bone_global_pose(i))
	# game
	var gap := gi.find_child("AnimationPlayer", true, false) as AnimationPlayer
	print("GAME idle anims ", gap.get_animation_list())
	var gs := _sk(game)
	print("GAME skel global ", gs.global_transform)
	var tracks := gap.get_animation(gap.get_animation_list()[0])
	for k in range(min(5, tracks.get_track_count())): print(" track ", tracks.track_get_path(k))
	for n in game.find_children("*", "Skeleton3D", true, false): print("GAME skel ", n.get_path(), " bones ", (n as Skeleton3D).get_bone_count())
	for n in game.find_children("*", "MeshInstance3D", true, false): print("GAME mesh ", (n as MeshInstance3D).name, " skel ", (n as MeshInstance3D).skeleton)
	for b in ["camera","root","shoulder_L","upper_arm_L","forearm_L","hand_L","shoulder_R","upper_arm_R","forearm_R","hand_R","handIK_L","handIK_R"]:
		var i := gs.find_bone(b)
		print("GAME ", b, " ", gs.global_transform * gs.get_bone_global_pose(i))
	var gun := (game.find_children("*", "Skeleton3D", true, false).filter(func(s): return (s as Skeleton3D).get_bone_count() < 20))[0] as Skeleton3D
	for i in gun.get_bone_count(): print("GAMEGUN ", gun.get_bone_name(i), " ", gun.global_transform * gun.get_bone_global_pose(i))
	print("GA smg aabb ", _aabb(ga, ga as Node3D))
	for n in ga.find_children("*", "Node3D", true, false): print("GA node ", n.name, " ", (n as Node3D).position)
	quit()
