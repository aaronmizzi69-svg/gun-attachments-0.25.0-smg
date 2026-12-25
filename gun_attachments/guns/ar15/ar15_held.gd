extends Node3D
## The AR-15 as seen in a hand from outside (other players, third person) and lying on the ground.
## Character.puff_held_muzzle() calls puff_muzzle() on whatever is held, so this gives the AR-15 the
## game's own muzzle flash at the end of the suppressor. Unlike the game's held_pistol.gd it keeps
## the model's own textures.

@export var flash_scale: float = 1.35   # same as the game's rifle

var _flash: Node3D = null


func muzzle_global() -> Vector3:
	var marker := get_node_or_null(^"Muzzle") as Node3D
	return marker.global_position if marker != null else global_position


func puff_muzzle() -> void:
	flash_muzzle()


func flash_muzzle() -> void:
	if _flash == null or not is_instance_valid(_flash):
		var marker := get_node_or_null(^"Muzzle") as Node3D
		if marker == null:
			return
		_flash = MuzzleFlash.attach(marker, 1.0, flash_scale)
	if _flash != null and _flash.has_method(&"fire"):
		_flash.call(&"fire")


func muzzle_flash() -> Node3D:
	return _flash if _flash != null and is_instance_valid(_flash) else null


# HandHolder tweens a kick when this returns false, like the game's guns without a recoil clip.
func play_recoil() -> bool:
	puff_muzzle()
	return false
