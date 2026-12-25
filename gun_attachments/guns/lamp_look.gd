extends RefCounted
## Gun Attachments 0.37.0: a flashlight on a gun. Used by main.gd (_show_beam), next to laser_look.gd, in the same nodes.
## A round pool of light where the gun points, a soft wider one round it, a faint shine in front of the glass, and a flare
## when it is pointed at you. The light reaches a little past what it hits first, so it doesn't light the room behind.

const LaserLook := preload("res://mods/gun_attachments/guns/laser_look.gd")
const WARM := Color(1.0, 0.955, 0.87)
const REACH := 32.0


static func _light(root: Node3D, light_name: String, angle: float, energy: float, soft: float) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.name = light_name
	l.light_color = WARM
	l.spot_angle = angle
	l.spot_angle_attenuation = soft
	l.spot_attenuation = 0.7
	l.light_energy = energy
	l.light_specular = 0.3
	l.shadow_enabled = false
	root.add_child(l)
	return l


static func show(b: Dictionary, lamp: Dictionary, cam: Camera3D, delta: float) -> void:
	var root := b.root as Node3D
	if not b.has("lamp"):
		b["lamp"] = _light(root, "LampMiddle", 13.0, 5.0, 0.55)
		b["lamp_wide"] = _light(root, "LampWide", 34.0, 0.9, 0.9)
		var strip := (b.Beam as MeshInstance3D).mesh
		b["shine_mat"] = LaserLook._part(root, "LampShine", strip, "beam", LaserLook.BEAM, 1)
		b["flare_mat"] = LaserLook._part(root, "LampFlare", QuadMesh.new(), "glow", LaserLook.GLOW, 2)
		b["shine"] = root.get_node(^"LampShine")
		b["flare"] = root.get_node(^"LampFlare")
		b["lamp_reach"] = REACH
	var from: Vector3 = lamp.from
	var dir: Vector3 = (lamp.dir as Vector3).normalized()
	var power := clampf(float(lamp.power), 0.0, 1.0)
	var reach := clampf(float(lamp.reach) * 1.12 + 1.2, 3.0, REACH)
	b.lamp_reach = lerpf(float(b.lamp_reach), reach, 1.0 - exp(-delta * 18.0))       # no jump as it sweeps past an edge
	var side := dir.cross(Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT).normalized()
	var turned := Basis(side, side.cross(dir).normalized(), -dir)
	for key: String in ["lamp", "lamp_wide"]:
		var l := b[key] as SpotLight3D
		l.visible = power > 0.02
		l.global_transform = Transform3D(turned, from)
		l.spot_range = float(b.lamp_reach) * (1.0 if key == "lamp" else 0.6)
		l.light_energy = (10.0 if key == "lamp" else 2.2) * power
	var eye := cam.global_position if cam != null else from
	var plain := power > 0.02 and not bool(lamp.scoped)
	var shine := b.shine as MeshInstance3D
	shine.visible = plain
	if plain:
		var x := dir.cross(Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT).normalized()
		var span := minf(0.55, float(lamp.reach))
		shine.global_transform = Transform3D(Basis(x * 0.1, dir * span, x.cross(dir).normalized() * 0.1), from + dir * span * 0.5)
		LaserLook._params(b.shine_mat, {&"color": WARM, &"power": power * 0.30, &"span": span, &"reach": 0.55})
	var flare := b.flare as MeshInstance3D
	var facing := pow(maxf(dir.dot((eye - from).normalized()), 0.0), 10.0)
	flare.visible = plain
	if flare.visible:
		flare.global_position = from
		LaserLook._params(b.flare_mat, {&"color": WARM, &"power": power * (0.25 + 0.75 * facing), &"half_size": 0.03 + 0.30 * facing,
			&"min_px": 4.0 + 60.0 * facing, &"star": facing * 0.6})


static func off(b: Dictionary) -> void:
	if b.has("lamp"):
		for key: String in ["lamp", "lamp_wide", "shine", "flare"]:
			(b[key] as Node3D).visible = false
