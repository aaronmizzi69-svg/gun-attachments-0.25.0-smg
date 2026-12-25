extends SkeletonModifier3D
## Gun Attachments 0.27.0: a pose laid over whatever the game's animations are doing, on one skeleton (the arms' or
## the gun's), as strongly as "amount" says. The DKS-501's bolt is worked with it after each shot, so it does not
## matter how the game plays its fire and aim clips: those are left alone, and at amount 0 nothing is touched.
## The keys are the "layer" of a clips file (retarget/kit.gd in the workspace).

var amount := 0.0
var at := 0.0                            # 0..1 through the clip
var _rows: Array = []                    # [bone, turns, places]
var _keys := 0


## which: "arms" or "gun". False if a bone isn't there.
func setup(layer: Dictionary, which: String, skel: Skeleton3D) -> bool:
	_keys = int(layer.get("keys", 0))
	if _keys < 2 or not (layer.get("bones") is Dictionary):
		return false
	for key: String in layer.bones:
		if key.get_slice("/", 0) != which:
			continue
		var bone := skel.find_bone(key.get_slice("/", 1))
		var r: Array = layer.bones[key].r
		var p: Array = layer.bones[key].p
		if bone < 0 or (r.size() != 4 and r.size() != 4 * _keys) or (p.size() != 3 and p.size() != 3 * _keys):
			return false
		var turns: Array[Quaternion] = []
		var places: Array[Vector3] = []
		for k in r.size() / 4:
			turns.append(Quaternion(r[k * 4], r[k * 4 + 1], r[k * 4 + 2], r[k * 4 + 3]).normalized())
		for k in p.size() / 3:
			places.append(Vector3(p[k * 3], p[k * 3 + 1], p[k * 3 + 2]))
		_rows.append([bone, turns, places])
	return not _rows.is_empty()


func _process_modification_with_delta(_delta: float) -> void:
	var skel := get_skeleton()
	if amount <= 0.0 or skel == null:
		return
	var x := clampf(at, 0.0, 1.0) * (_keys - 1)
	var k := mini(int(x), _keys - 2)
	for row: Array in _rows:
		var bone: int = row[0]
		var turns: Array[Quaternion] = row[1]
		var places: Array[Vector3] = row[2]
		var q := turns[0] if turns.size() == 1 else turns[k].slerp(turns[k + 1], x - k)
		var v := places[0] if places.size() == 1 else places[k].lerp(places[k + 1], x - k)
		if amount < 1.0:
			q = skel.get_bone_pose_rotation(bone).normalized().slerp(q, amount)
			v = skel.get_bone_pose_position(bone).lerp(v, amount)
		skel.set_bone_pose_rotation(bone, q)
		skel.set_bone_pose_position(bone, v)
