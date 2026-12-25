extends SceneTree
func _initialize() -> void:
	for f in ["res://Rifle_Idle.glb", "res://Rifle_Reload.glb"]:
		var doc := GLTFDocument.new(); var st := GLTFState.new(); doc.append_from_file(f, st)
		var sc := doc.generate_scene(st)
		var ap := sc.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var an := ap.get_animation(ap.get_animation_list()[0])
		var names := []
		for k in an.get_track_count(): names.append(str(an.track_get_path(k)).get_file() + ":" + str(an.track_get_type(k)))
		print(f, " ", an.get_track_count(), " ", names)
	quit()
