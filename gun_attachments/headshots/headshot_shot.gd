extends "res://scripts/gameplay/projectile.gd"
## Headshot Damage: the game's bullet (Projectile), with two additions.
## Installed by main.gd on every bullet the host fires, keeping all its values. Everything else is
## the game's own code.
## - _trace: the game's own hit test, plus heads (a person's hit capsule stops at 1.72 m, but the
##   head goes up to 1.86 m: without this, shots at the top of a head fly through it).
## - _impact: right before the bullet does its damage, main.gd checks whether it went through the
##   victim's head; if so the bullet's damage is multiplied.

const HS_META := &"headshots_mod"


func _hs_mod() -> Object:
	if not Engine.has_meta(HS_META):
		return null
	var mod: Variant = Engine.get_meta(HS_META)
	if mod == null or not is_instance_valid(mod):
		return null
	return mod as Object


func _trace(from: Vector3, to: Vector3) -> Dictionary:
	var hit := super._trace(from, to)
	var mod := _hs_mod()
	if mod != null:
		var head: Dictionary = mod.call(&"head_trace", self, from, to, hit)
		if not head.is_empty():
			return head
	return hit


func _impact(hit: Dictionary) -> void:
	var mod := _hs_mod()
	if mod != null:
		var mult := float(mod.call(&"headshot_mult", self, hit))
		if mult > 0.0 and not is_equal_approx(mult, 1.0):
			damage *= mult
	# Gun Attachments 0.37.0: who this bullet drops is counted for the gun (its skins)
	var victim: Variant = mod.call(&"alive_npc", hit) if mod != null else null
	var gun := StringName(get_meta(&"hs_gun", &""))
	var shooter := int(get(&"shooter_peer"))
	super._impact(hit)
	if victim != null and mod != null:
		mod.call(&"count_kill", victim, gun, shooter)
