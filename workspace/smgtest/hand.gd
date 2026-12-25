extends Node
## Stand-in for the game's hand: aims in and out in a straight line.
var current_id := &""; var _visual = null; var _aiming := false; var _aim_t := 0.0; var aim_in_speed := 5.0; var aim_out_speed := 6.0
func aim_blend() -> float: return _aim_t
func tick(d: float) -> void: _aim_t = move_toward(_aim_t, 1.0 if _aiming else 0.0, d * (aim_in_speed if _aiming else aim_out_speed))
