extends "res://rangefilm.gd"
## 0.39.0: a gun's moving parts on the range: they move in the reload, stay together when it fires, and are back after it (GUN=magnum).
func _gun(g: String) -> void:
	var id: StringName = G[g]; _setup(g); win.visible = false; UIManager.focus = false
	var r: Control = (load("res://mods/gun_attachments/gun_range.gd") as Script).new(); r.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(r); r.size = Vector2(1280, 720); r.mod = ga
	r.show_gun(id, {}); r.choose("free"); await frames(20); r.start(); await frames(60)
	var h: Node = r._hands; var gun: Node = h._gun; var v: Node3D = h.view
	var c: Dictionary = gun._cover; ok(not c.is_empty(), g + ": the part that opens is found"); 
	var cy: Node3D = c.parts[0].node if not c.is_empty() else null; if g == "magnum": cy = gun._fp_model.find_child("Cylinder", true, false)
	var mg: Node3D = gun._fp_model.find_child("Magazine*", true, false); ok(mg != null, g + ": the magazine or rounds are found")
	print("NODES ", cy, " ", mg, " ", cy.transform, mg.transform, " works ", gun._works != null)
	var mid := func(n: Node3D) -> Vector3: return h.view.to_local(n.to_global((n as MeshInstance3D).mesh.get_aabb().get_center()))
	var gap0: Vector3 = mid.call(cy) - mid.call(mg); var in_gun := func(n: Node3D) -> Transform3D: return gun._fp_model.global_transform.affine_inverse() * n.global_transform
	var rest := [cy.transform, mg.transform]; var mr: Vector3 = in_gun.call(mg).origin; var shots := 0; var worst := 0.0
	r._try_shot()
	for i in 20: await frames(1); worst = maxf(worst, ((mid.call(cy) - mid.call(mg)) - gap0).length())
	if g == "magnum": ok(worst < 0.002, "%s: the rounds stay in the cylinder as it turns (%.1f mm)" % [g, worst * 1000])
	r._start_reload(); var far := 0.0; var fm := 0.0; var t := 0.0
	while r._reload > 0.0 and t < 20.0:
		await frames(1); t += get_process_delta_time(); far = maxf(far, rad_to_deg((cy.transform.basis.orthonormalized().inverse() * (rest[0] as Transform3D).basis.orthonormalized()).get_rotation_quaternion().get_angle())); if t > shots * 0.19: shots += 1; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/c_%s_%02d.png" % [OS.get_environment("OUT"), g, shots])
		fm = maxf(fm, (in_gun.call(mg) as Transform3D).origin.distance_to(mr))
	ok(far > 25.0, "%s: it opens in the reload (%.0f degrees)" % [g, far]); ok(fm > 0.04, "%s: the old ones go, new ones come (%.0f cm)" % [g, fm * 100]); await frames(40)
	ok(cy.transform.is_equal_approx(rest[0]) and mg.transform.is_equal_approx(rest[1]), g + ": all back in its place after it"); r.step_out(); r.queue_free(); await frames(3)
