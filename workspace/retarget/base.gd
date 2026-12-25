extends "res://retarget.gd"
## The game's own reload, side on, as a baseline for how its arm mesh bends.
func _render_all() -> void:
	var vt := _vp(game, Transform3D(), 50.0, 0.01)
	var at := Vector3(-0.05, -0.15, 0.3); var from := at + Vector3(0.75, 0.1, 0.1)
	for ch in vt.get_children(): if ch is Camera3D: (ch as Camera3D).transform = Transform3D(Basis.looking_at(at - from, Vector3.UP), from)
	var sc := _load("res://Rifle_Reload.glb"); var ap := sc.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var gp := AnimationPlayer.new(); game.add_child(gp); gp.root_node = gp.get_path_to(game)
	var l := AnimationLibrary.new(); l.add_animation("a", _remap(ap.get_animation(ap.get_animation_list()[0]))); gp.add_animation_library("", l); gp.play("a"); gp.pause()
	for k in 8:
		gp.seek(2.1 * k / 7.0, true)
		for f in 3: await process_frame
		await RenderingServer.frame_post_draw
		vt.get_texture().get_image().save_png("res://out/%02d.png" % k)
