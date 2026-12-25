extends Node3D
## A modded gun (mod_gun.gd) as seen in a hand from outside (other players, third person) and lying
## on the ground. Character.puff_held_muzzle() calls puff_muzzle() on whatever is held, so this gives it the
## game's own muzzle flash at its muzzle. mod_gun.gd sets flash_scale (the base gun's) and gives the
## model the game's shading itself (the game's held_pistol.gd would put the pistol's texture on it).

@export var flash_scale: float = 1.0    # set by mod_gun.gd: the base gun's (pistol 1.0, rifle 1.35, shotgun 1.6)

var _flash: Node3D = null


func muzzle_global() -> Vector3:
	var marker := get_node_or_null(^"Muzzle") as Node3D
	return marker.global_position if marker != null else global_position


func puff_muzzle() -> void:
	flash_muzzle()
	_move_parts()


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


# v0.29.0: the slide or bolt of a gun in someone's hands goes back with the shot (guns/held_parts.gd).
func _move_parts() -> void:
	var path := "res://mods/gun_attachments/guns/held_parts.gd"
	if has_meta(&"ga_held") and ResourceLoader.exists(path):
		(load(path) as Script).call(&"fired", self)
