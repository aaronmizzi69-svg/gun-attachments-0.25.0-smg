extends "res://attach.gd"
## 0.40.0: attach.gd with skins on: A gun skin, B attachment skin. Prints what they did not reach on the gun in first person, bare and with every attachment.
const Audit := preload("res://skin_audit.gd")
var sk: Node; var n_ok := 0
func _show(g: String, slot: String, att: String, step: Callable) -> void:
	if sk == null: sk = (load("res://mods/gun_attachments/skins.gd") as Script).new(); add_child(sk)
	step.call(); var v: Node3D = ga._fp_views.values()[0][0]; var a := OS.get_environment("A"); var b := OS.get_environment("B"); var t0 := Time.get_ticks_msec()
	for k in 300:
		sk.paint(v, ItemDB.items[String(G[g][1])], a, true, b); await get_tree().process_frame
		if k > 1 and v.get_meta(&"ga_skin") != "..." and v.get_meta(&"ga_part_skin") != "...": break
	ok(v.get_meta(&"ga_skin") == a, "%s %s: painted in %d ms" % [g, att, Time.get_ticks_msec() - t0])
	if att == "none": for mi: MeshInstance3D in sk._parts(v): var t: Texture2D = sk._texture_of(mi.get_active_material(0)); if t != null and t.has_meta(&"ga_map"): ok(sk._drawn((t.get_meta(&"ga_map") as Texture2D).get_image()), "%s %s: drawn" % [g, mi.name])
	for q: Array in Audit.left_out(v): print("LEFT ", g, " | ", att, " | ", q)
	if att == "none" or OS.get_environment("ALL") != "": await super._show(g, slot, att, step)
	sk.paint(v, ItemDB.items[String(G[g][1])], "", true, ""); await get_tree().process_frame
