extends ShotgunViewmodel
## First person for a modded gun built on the game's shotgun: the game's shotgun arms and animations
## (BaseShotgun.glb). mod_gun.gd sets gun_id before the view enters the tree, then shows and drives it.

var gun_id := &""


func _weapon_id() -> StringName:
	return gun_id


# ---- smooth aiming (0.17.3, ads_smooth.gd) -----------------------------------------------------
const AdsSmooth := preload("res://mods/gun_attachments/guns/ads_smooth.gd")

var ads := AdsSmooth.new()


func _process(delta: float) -> void:
	ads.pre(self, delta)
	super._process(delta)


func play_fire() -> void:
	super.play_fire()
	ads.fired(self)      # 0.38.0


func _set_tree_active(on: bool) -> void:
	super._set_tree_active(on)
	ads.reset()


func _is_ads() -> bool:
	return ads.is_ads() if ads.on else super._is_ads()


func _tick_aim() -> void:
	if not ads.on:
		super._tick_aim()
		return
	var held_back := _busy and (_oneshot == &"draw" or _oneshot == &"holster" or _oneshot == &"reload")
	ads.tick(self, _want_aim and not held_back)


## The aim weight (0 hip .. 1 aimed), or -1 while the game's own aiming runs.
func ads_weight() -> float:
	return ads.weight()
