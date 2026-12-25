extends "res://retarget.gd"
## Writes the SMG's clips for Gun Attachments (guns/smg/smg_clips.json): godot --headless --path . -s bake.gd -- <out.json>
## name: [first source second, last, seconds it is played in (0 = as long as the game's own clip), keys]
const CLIPS := {"reload": [0.2, 2.9, 0.0, 64], "draw": [5.4, 6.9, 0.8, 36]}

func _render_all() -> void:
	var out := {"_about": "SMG first-person clips (v0.25), made from \"smg animated\" by DJMaesen (CC-BY-4.0) with tools retarget.gd / bake.gd. bone: r = turns (x y z w per key), p = places (x y z per key); one key = it stays put. length: seconds, 0 = as long as the game's rifle clip it replaces. fit: where the gun model sits on the gun bone these were made for.", "fit": [m_fit.origin.x, m_fit.origin.y, m_fit.origin.z].map(func(v: float) -> float: return snappedf(v, 0.0001)), "clips": {}}
	var mag_i := gk.find_bone("Magazine")
	var mag0 := gk.get_bone_pose(mag_i)
	for name: String in CLIPS:
		var c_: Array = CLIPS[name]; var n := int(c_[3])
		var rows := {}
		for k in n:
			var p := _pose(lerpf(c_[0], c_[1], k / float(n - 1)))
			_apply(p)
			_set_local(gk, mag_i, m_fit * (p.mag as Transform3D) * m_fit.affine_inverse() * mag0)
			for sk: Skeleton3D in [ts, gk]:
				for i in sk.get_bone_count():
					var key := ("gun/" if sk == gk else "arms/") + sk.get_bone_name(i)
					if not rows.has(key): rows[key] = {"r": [], "p": [], "sk": sk, "i": i}
					var q := sk.get_bone_pose_rotation(i).normalized()
					var qs: Array = rows[key].r
					if not qs.is_empty() and (qs[-1] as Quaternion).dot(q) < 0.0: q = -q
					qs.append(q); (rows[key].p as Array).append(sk.get_bone_pose_position(i))
		var bones := {}
		for key: String in rows:
			var row: Dictionary = rows[key]
			var rs: Array = row.r; var ps: Array = row.p
			if not rs.all(func(q: Quaternion) -> bool: return absf(q.dot(rs[0])) > 0.9999999): pass
			else: rs = [rs[0]]
			if ps.all(func(v: Vector3) -> bool: return v.distance_to(ps[0]) < 0.00005): ps = [ps[0]]
			var b := {"r": [], "p": []}
			for q: Quaternion in rs: for v in [q.x, q.y, q.z, q.w]: (b.r as Array).append(snappedf(v, 0.00001))
			for v3: Vector3 in ps: for v in [v3.x, v3.y, v3.z]: (b.p as Array).append(snappedf(v, 0.00001))
			bones[key] = b
		(out.clips as Dictionary)[name] = {"length": c_[2], "keys": n, "bones": bones}
		print("baked ", name, " ", bones.size(), " bones")
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_string(JSON.stringify(out)); f.close()
