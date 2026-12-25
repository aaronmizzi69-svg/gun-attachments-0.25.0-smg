extends "res://retarget.gd"
func _render_all() -> void:
	for n in game.find_children("*", "MeshInstance3D", true, false): (n as MeshInstance3D).visible = true
	ours.visible = false
	var cp := Camera3D.new(); var vp := _vp(game, Transform3D(Basis.looking_at(Vector3(-1,-0.1,0),Vector3.UP), Vector3(0.9,-0.02,0.42)), 50, 0.01)
	for b in gk.get_bone_count(): print("gun bone ", gk.get_bone_name(b), " ", (gk.global_transform*gk.get_bone_global_pose(b)).origin)
	print("m_fit ", m_fit, " main0 ", main0)
	for m in game.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D; print("mesh ", mi.name, " ", mi.mesh.get_aabb(), " skin ", mi.skin != null)
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
