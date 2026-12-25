extends MuzzleFlash
## Gun Attachments: the game's muzzle flash at the front of a muzzle attachment, made smaller
## (strength < 1) or never shown (strength 0, the flash hider).

var strength := 1.0


func fire() -> void:
	if strength <= 0.01:
		visible = false
		set_process(false)
		return
	super.fire()
	scale *= strength
