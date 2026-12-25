class_name Npc extends Node3D
func hear_combat(_a, _b = null) -> void: pass
static func vendor_price(_a, _b) -> int: return 1
const GROUP := &"npcs"
const SHOTGUN_HEAR_RANGE := 40.0
static func hear_radius(_a = null, _b = null) -> float: return 30.0
