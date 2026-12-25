extends Node
func _ready() -> void:
	var s := load("res://mods/gun_attachments/main.gd") as Script; print("CAN ", s != null and s.can_instantiate())
	if s and s.can_instantiate(): var m = s.new(); print("models ", m._load_mag_models(), " ", m._mag_models.size())
	get_tree().quit()
