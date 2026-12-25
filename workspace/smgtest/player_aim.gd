extends "res://player.gd"
## aim.gd: what the mod's per-frame optic code asks the player for as well.
var item: ItemData; var camera: Camera3D
func drawn_weapon() -> ItemData: return item
func is_in_vehicle() -> bool: return false
func is_sitting() -> bool: return false
