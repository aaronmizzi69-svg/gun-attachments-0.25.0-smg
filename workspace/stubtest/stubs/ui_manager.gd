extends Node
enum ToastKind { INFO, GOOD, WARN, ERROR }
var windows := {}
var toasts: Array[String] = []
func find_window(id: StringName) -> Node:
	return windows.get(id, null)
func toast(text: String, _kind: int = 0, _d: float = 2.0) -> void:
	toasts.append(text)
