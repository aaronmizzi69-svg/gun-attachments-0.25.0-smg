extends SceneTree
func _initialize() -> void:
	for n in ["glock19_supp_lib", "glock19_rds2_lib", "glock19_tl_lib", "glock19_sw_lib", "ar15p_lib"]:
		var t := Time.get_ticks_msec()
		print("start ", n)
		var lib := load("res://mods/reshape_arms/%s.gd" % n) as Script
		print(" script ok ", lib != null)
		var s = lib.call(&"scene")
		print(" ", n, " scene ", s != null, " ", Time.get_ticks_msec() - t, " ms")
	quit()
