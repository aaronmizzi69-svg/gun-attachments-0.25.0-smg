extends Node3D
## The DKS-501 as seen in a hand from outside (other players, third person) and lying on the ground.
## Character.puff_held_muzzle() calls puff_muzzle() on whatever is held, on every player's game, so
## this gives the shot the game's muzzle flash at the end of the barrel, a deep boom on top of the
## game's shot sound (it plays the pistol's shot for a gun that isn't full-auto) and the two clicks
## of the bolt being worked. Keeps the model's own textures.

@export var flash_scale: float = 1.6

const BOOM_DB := 9.0
const BOOM_PITCH := 0.62
const BOOM_RANGE := 60.0
const BOLT_OPEN_AT := 0.68              # seconds after the shot: when its bolt goes back and is home again
const BOLT_CLOSE_AT := 0.99           # (v0.29.0: everyone sees it worked, held_parts.gd; was 0.35 and 0.75)

var _flash: Node3D = null


## main.gd looks for this to know the local player's body already plays the shot.
func is_sniper_held() -> bool:
	return true


func muzzle_global() -> Vector3:
	var marker := get_node_or_null(^"Muzzle") as Node3D
	return marker.global_position if marker != null else global_position


func puff_muzzle() -> void:
	flash_muzzle()
	_move_parts()
	shot_sounds(self)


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


## The boom and the bolt's clicks, played at `at`. main.gd uses it too (first person).
static func shot_sounds(at: Node3D, open_at := BOLT_OPEN_AT, close_at := BOLT_CLOSE_AT) -> void:
	if at == null or not at.is_inside_tree():
		return
	Sfx.play_at(&"rifle", at, BOOM_DB, randf_range(BOOM_PITCH - 0.03, BOOM_PITCH + 0.03), BOOM_RANGE, 6.0, 14.0)
	bolt_sounds(at, open_at, close_at)


## The bolt on its own (v0.37.0: after an empty reload).
static func bolt_sounds(at: Node3D, open_at := BOLT_OPEN_AT, close_at := BOLT_CLOSE_AT) -> void:
	var tree := at.get_tree()
	for step: Array in [[open_at, 0.72], [close_at, 0.85]]:
		tree.create_timer(float(step[0])).timeout.connect(func () -> void:
			if is_instance_valid(at) and at.is_inside_tree():
				Sfx.play_at(&"switch_click", at, -4.0, float(step[1]), 12.0))


# v0.29.0: the slide or bolt of a gun in someone's hands goes back with the shot (guns/held_parts.gd).
func _move_parts() -> void:
	var path := "res://mods/gun_attachments/guns/held_parts.gd"
	if has_meta(&"ga_held") and ResourceLoader.exists(path):
		(load(path) as Script).call(&"fired", self)
