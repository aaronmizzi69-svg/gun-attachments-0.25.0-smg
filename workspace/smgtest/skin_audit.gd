extends RefCounted
## 0.40.0: which visible surfaces of a gun a skin did not reach. [[mesh, surface, material, triangles, texture width], ...]
static func left_out(host: Node3D) -> Array:
	var out: Array = []
	for mi: MeshInstance3D in host.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree(): continue
		var sk := mi.get_node_or_null(mi.skeleton) as Skeleton3D if mi.skin != null else null
		if sk != null and sk.find_bone("hand_L") >= 0: continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i); if m != null and m.has_meta(&"ga_own"): continue
			var own := mi.mesh.surface_get_material(i); var t: Texture2D = null
			if m is BaseMaterial3D: t = m.albedo_texture
			elif m is ShaderMaterial: t = m.get_shader_parameter(&"albedo_texture") as Texture2D
			var x: Variant = mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX]; var up := ""; var n: Node = mi
			while n != host:
				if String(n.name).begins_with("GA"): up = String(n.name)
				n = n.get_parent()
			out.append([up + "/" + String(mi.name), i, own.resource_name if own != null else "none", (x.size() if x != null else 0) / 3, t.get_width() if t != null else 0])
	return out
