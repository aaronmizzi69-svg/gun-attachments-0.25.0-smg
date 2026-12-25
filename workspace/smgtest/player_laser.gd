extends "res://player_aim.gd"
var peer_id := 1; var character = null; var look := Vector3.FORWARD
func aim_origin() -> Vector3: return camera.global_position if camera else global_position
func aim_direction() -> Vector3: return -camera.global_basis.z if camera else look
var net_state := 0
