extends SceneTree
func _initialize() -> void:
	await process_frame
	var s := load(OS.get_environment("BODY")) as Script
	var n: Node = s.new()
	root.add_child(n)
