extends Node3D
var is_local := true; var held_item_id := &""; var rifle_view: Node3D; var pistol_view: Node3D; var shotgun_view: Node3D; var velocity := Vector3.ZERO; var hand = null; var rounds := 32; var rel := false
func is_reloading() -> bool: return rel
func magazine_rounds(_g) -> int: return rounds
