extends "res://attach.gd"
## 0.34.0: how far each laser's foot is from the gun's real surface under it, in mm (+ in the air, - inside the gun)
func _show(g: String, slot: String, att: String, step: Callable) -> void:
	step.call()
	if slot != "laser": return
	var v: Node3D = ga._fp_views.values()[0][0]; var h: Node3D
	for n: Node3D in v.get_meta(&"ga_nodes", []): if String(n.name).begins_with("GALaser"): h = n
	var sp: Node3D = h.get_parent(); var o := h.transform; var up := o.basis.y.normalized(); var f := o.basis.z.normalized()
	var fr: Dictionary = ga._mag_frame(v, true, G[g][1]); if f.dot(fr.f) < 0.0: f = -f
	var gs := sp.global_basis.get_scale(); var sc := (gs.x + gs.y + gs.z) / 3.0
	var qs := PackedVector3Array(); var top := -INF      # (up points into the gun)
	for m: MeshInstance3D in h.find_children("*", "MeshInstance3D", true, false):
		var xf: Transform3D = sp.global_transform.affine_inverse() * m.global_transform
		for p: Vector3 in m.mesh.get_faces():
			var q := xf * p - o.origin; q = Vector3(q.dot(f), q.dot(up), q.dot(f.cross(up))); qs.append(q); top = maxf(top, q.y)
	var box := AABB(); var first := true      # the model's foot: what is within 3 mm of the side it is fixed by
	for q in qs:
		if q.y < top - 0.003 / sc: continue
		if first: box = AABB(q, Vector3.ZERO); first = false
		else: box = box.expand(q)
	var tris: PackedVector3Array = ga._gun_points(v, true, sp, true)
	var c: Vector3 = o.origin + f * box.get_center().x + f.cross(up) * box.get_center().z
	var cut: Array = ga._underside_cuts(tris, c, f, -up, box.size.z * 0.5, 0.0, box.size.x * 0.5)[1]
	var best := -INF; for x: float in cut: best = maxf(best, x)
	var gap := (-top - best) * sc * 1000.0
	ok(gap < 1.5 and gap > -8.0, "%s %s: foot %.1f mm off the gun (foot %.0f x %.0f mm)" % [g, att, gap, box.size.x * sc * 1000, box.size.z * sc * 1000])
