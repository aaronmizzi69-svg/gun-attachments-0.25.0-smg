extends Node
func _ready() -> void:
	await get_tree().process_frame
	var body: Node = (load(OS.get_environment("BODY") if OS.get_environment("BODY") != "" else "res://test/body.gd") as Script).new()
	add_child(body)
