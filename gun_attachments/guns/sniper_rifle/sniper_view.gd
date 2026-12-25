extends RifleViewmodel
## First-person DKS-501: the game's rifle arms and animations (Base_Rifle.glb) with the DKS-501 model
## on the gun bone instead of the stock rifle. main.gd builds it, fits the model and drives it.

const SNIPER_ID := &"sniper_rifle"


func _weapon_id() -> StringName:
	return SNIPER_ID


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
