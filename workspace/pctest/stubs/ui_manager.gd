extends Node
enum ToastKind { INFO, GOOD, WARN, ERROR }
var local_player: Node = null
var toasts: Array = []
func toast(text: String, _kind: int = 0, _secs: float = 3.0) -> void:
	toasts.append(text)
