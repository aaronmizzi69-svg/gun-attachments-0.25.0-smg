extends "res://menu.gd"
## 0.40.0: writes each gun as the skins see it (skins.gd _sheets' own measure: z from the muzzle back, y up) to OUT/<gun>.bin, per mesh, for tools that look for its sights, grip and stock.
func _craft() -> void: pass
func _ready() -> void:
	me = Me.new(); add_child(me); ga = (load("res://mods/gun_attachments/ga_menu.gd") as Script).new(); ga.who = me; add_child(ga)
	var sk: Node = (load("res://mods/gun_attachments/skins.gd") as Script).new(); add_child(sk)
	for g: String in G.keys() + ["rifle", "pistol", "shotgun"]:
		var item: ItemData; var host: Node3D
		if g in ["rifle", "pistol", "shotgun"]:
			item = ItemDB.get_item(StringName(g)); if item == null: item = ItemData.new(); item.id = StringName(g); item.long_gun = g != "pistol"
			host = (load("res://scenes/weapons/%s_fp.tscn" % g) as PackedScene).instantiate()
		else:
			item = _setup(g); if item == null: continue
			host = item.hand_scene.instantiate() as Node3D
		add_child(host); await frames(2); var parts: Array = []
		for mi: MeshInstance3D in host.find_children("*", "MeshInstance3D", true, false):
			var sk3 := mi.get_node_or_null(mi.skeleton) as Skeleton3D if mi.skin != null else null
			if mi.mesh != null and not (sk3 != null and sk3.find_bone("hand_L") >= 0): parts.append(mi)
		var real: Array = sk._parts(host); var texs := {}
		for mi: MeshInstance3D in parts: for i in mi.mesh.get_surface_count(): var t: Texture2D = sk._own_texture(mi.get_active_material(i)) if mi.get_active_material(i) != null else null; if t != null: texs[t] = true
		var f := FileAccess.open("%s/%s.bin" % [OUT_DIR(), g], FileAccess.WRITE); var head: Array = []; var blob := PackedByteArray()
		for mi: MeshInstance3D in parts:
			for t: Texture2D in texs:
				var m: ArrayMesh = sk._sheets(t, [mi], real, item)
				for s in m.get_surface_count():
					var a := m.surface_get_arrays(s); var p: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]; var n: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM1]; var x: PackedInt32Array = a[Mesh.ARRAY_INDEX]
					head.append([String(mi.name), p.size() / 4, x.size(), real.has(mi), mi.is_visible_in_tree()]); blob.append_array(p.to_byte_array()); blob.append_array(n.to_byte_array()); blob.append_array(x.to_byte_array())
		var h := JSON.stringify(head).to_utf8_buffer(); f.store_32(h.size()); f.store_buffer(h); f.store_buffer(blob); f.close(); print("MAP ", g, " ", head.size(), " ", String(host.name)); host.queue_free(); await frames(1)
	get_tree().quit()
func OUT_DIR() -> String: return OS.get_environment("OUT")
