extends Node
## Gun Attachments 0.33.0: runs what main.gd gives it once, later in the same frame (its process_priority puts it
## after the game's gun views have moved their arms): the optic line-up.

var what := Callable()


func _process(delta: float) -> void:
	var now := what
	what = Callable()
	if now.is_valid():
		now.call(delta)
