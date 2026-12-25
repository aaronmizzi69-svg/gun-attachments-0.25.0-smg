extends Node
enum ToastKind { INFO, GOOD, WARN, ERROR }
func toast(_t: String, _k: int = 0, _d: float = 2.0) -> void: pass
var windows := {}
func find_window(id: StringName) -> Node: return windows.get(id)
var focus := true
func gameplay_has_focus() -> bool: return focus
func open(_a) -> void: pass
var local_player: Node = null
