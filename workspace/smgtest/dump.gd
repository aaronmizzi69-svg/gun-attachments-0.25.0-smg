extends "res://attach.gd"
func _show(g: String, slot: String, att: String, step: Callable) -> void:
	step.call()
	if slot != "none": return
	var v: Node3D = ga._fp_views.values()[0][0]
	var fr: Dictionary = ga._mag_frame(v, true, G[g][1]); var L: float = fr.length
	var side: Vector3 = (fr.f as Vector3).cross(fr.down).normalized()
	var sg: Dictionary = ga._stock_guess(fr, "rifle", "replace"); print("DUMP len ", L, " cut ", sg.get("cut"))
	var tris: PackedVector3Array = ga._gun_points(v, true, fr.space, true)
	var f := FileAccess.open("/tmp/claude-0/s/486856244045/scratchpad/tri_%s.txt" % g, FileAccess.WRITE)
	for p: Vector3 in tris: var q: Vector3 = p - fr.m; f.store_line("%f %f %f" % [-q.dot(fr.f) / L, q.dot(fr.down) / L, q.dot(side) / L])
	f.close()
