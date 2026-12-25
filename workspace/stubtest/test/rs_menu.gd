extends Node
func _caption(slot: String, opt: String) -> String:
	return "cap.%s.%s" % [slot, opt]
