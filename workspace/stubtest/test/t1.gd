extends SceneTree
func _initialize() -> void:
	var t := Time.get_ticks_msec()
	var lib := load("res://mods/reshape_arms/glock_lib.gd") as Script
	print("loaded script ", Time.get_ticks_msec() - t)
	var s = lib.call(&"scene")
	print("scene ", s, " ", Time.get_ticks_msec() - t, " ms")
	var p = lib.call(&"part", "Slide")
	print("part ", p, " fit ", lib.call(&"fit"))
	quit()
