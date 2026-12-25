extends RefCounted
## Gun Attachments 0.36.0: how lasers look. Used by main.gd (_draw_beams), which says where a laser shines from and to,
## how strongly, and in what colour; nothing here changes what a laser does.
## The beam is a faint light at the lens that is gone after about a metre (a flat strip that always faces you, with dust in
## it); from there to the dot nothing is drawn, as with a real laser in clear air. The dot goes where the gun points (follow).
## It lies on what it hits (turned to the surface), with a hot middle
## and a grainy edge, a glow round it and a little light on the surface. The lens itself glows, and flares when it points at you.
## DECLARED in mod.json ("hidden_code"): three visual shaders built from the texts below. They only draw.

const PLAIN := 0
const IR := 1                           # only its owner sees it: a ring for a dot
const GLIMMER := 1.1                    # metres of light in front of the lens
const LEARN := 5.0                      # seconds in which a new way of holding the gun becomes "straight ahead"
const HOME := 2                         # the home-made one: an uneven blob, and it cuts out (power)

static var _shaders := {}


static func _shader(id: String, code: String) -> Shader:
	if not _shaders.has(id):
		var s := Shader.new()
		s.code = code
		_shaders[id] = s
	return _shaders[id]


static func _part(root: Node3D, part_name: String, mesh: Mesh, id: String, code: String, priority: int) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _shader(id, code)
	mat.render_priority = priority
	var mi := MeshInstance3D.new()
	mi.name = part_name
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 2.0
	root.add_child(mi)
	return mat


## One player's laser: {root, beam, spot, glow, lens, light, label} and their materials.
static func make(parent: Node) -> Dictionary:
	var root := Node3D.new()
	root.name = "GALaserBeam"
	root.top_level = true
	parent.add_child(root)
	var strip := PlaneMesh.new()
	strip.orientation = PlaneMesh.FACE_Z
	strip.size = Vector2.ONE
	strip.subdivide_depth = 31
	var quad := QuadMesh.new()
	var out := {"root": root}
	out["beam_mat"] = _part(root, "Beam", strip, "beam", BEAM, 1)
	out["glow_mat"] = _part(root, "Glow", quad, "glow", GLOW, 2)
	out["spot_mat"] = _part(root, "Dot", quad, "spot", SPOT, 3)
	out["lens_mat"] = _part(root, "Lens", quad, "glow", GLOW, 2)
	for part: String in ["Beam", "Glow", "Dot", "Lens"]:
		out[part] = root.get_node(NodePath(part))
	var light := OmniLight3D.new()               # lights up what the dot is on
	light.name = "Light"
	light.shadow_enabled = false
	light.light_specular = 0.2
	root.add_child(light)
	out["light"] = light
	var label := Label3D.new()                   # the rangefinder's number, beside the dot
	label.name = "Range"
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.fixed_size = true
	label.font_size = 36
	label.outline_size = 12
	label.outline_modulate = Color(0.0, 0.0, 0.0, 0.75)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.offset = Vector2(26.0, 26.0)
	label.no_depth_test = true
	label.visible = false
	root.add_child(label)
	out["label"] = label
	return out


## Draws it for this frame. shot: {from, to, normal, hit, dist, color, power 0..1, bright, kind, scoped, readout, text}.
static func show(b: Dictionary, shot: Dictionary, cam: Camera3D) -> void:
	var root := b.root as Node3D
	root.visible = true
	var from: Vector3 = shot.from
	var to: Vector3 = shot.to
	var color: Color = shot.color
	var hit := bool(shot.hit)
	var dist := float(shot.dist)
	var bright := float(shot.bright)
	var power := clampf(float(shot.power), 0.0, 1.0)
	var kind := int(shot.kind)
	var scoped := bool(shot.scoped)              # through a scope the gun isn't drawn: only the dot
	var lit := power > 0.02
	var span := from.distance_to(to)
	var eye := cam.global_position if cam != null else from
	var dir := (to - from) / maxf(span, 0.0001)
	var beam := b.Beam as MeshInstance3D
	beam.visible = lit and span > 0.05 and not scoped
	if beam.visible:
		var x := dir.cross(Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT).normalized()
		var reach := GLIMMER * minf(bright, 1.4) * (0.7 if kind == IR else 1.0)
		var drawn := minf(reach, span)
		beam.global_transform = Transform3D(Basis(x * 0.1, dir * drawn, x.cross(dir).normalized() * 0.1), from + dir * drawn * 0.5)
		_params(b.beam_mat, {&"color": color, &"power": power * (0.7 if kind == IR else 1.0), &"span": drawn, &"reach": reach})
	var lens := b.Lens as MeshInstance3D
	lens.visible = lit and not scoped and kind != IR
	if lens.visible:
		var facing := maxf(dir.dot((eye - from).normalized()), 0.0)      # 1: it shines straight at you
		var flare := pow(facing, 24.0)
		lens.global_position = from
		_params(b.lens_mat, {&"color": color, &"power": power * (0.35 + 0.65 * flare), &"half_size": 0.022 + 0.10 * bright * flare,
			&"min_px": 3.0 + 34.0 * flare, &"star": flare})
	var spot := b.Dot as MeshInstance3D
	var glow := b.Glow as MeshInstance3D
	var light := b.light as OmniLight3D
	spot.visible = lit and hit
	glow.visible = lit and hit and kind != IR
	light.visible = lit and hit and kind != IR
	if spot.visible:
		var to_eye := (eye - to).normalized() if eye.distance_to(to) > 0.01 else -dir
		var n: Vector3 = shot.normal if (shot.normal as Vector3).length_squared() > 0.5 else -dir
		if n.dot(to_eye) < 0.0:
			n = -n                              # seen from behind (a thin wall): it is still where the beam ends
		# flat on the surface, but never so edge-on that you can't see where it is
		n = n.slerp(to_eye, smoothstep(0.62, 0.05, n.dot(to_eye)) * 0.6) if absf(n.dot(to_eye)) < 0.999 else to_eye
		var side := n.cross(Vector3.UP if absf(n.y) < 0.95 else Vector3.RIGHT).normalized()
		var size := (0.0065 + 0.00065 * dist) * (1.25 if bright > 1.0 else 1.0)       # the core's radius, metres
		spot.global_transform = Transform3D(Basis(side, n.cross(side).normalized(), n), to + n * 0.004 + to_eye * (0.004 + 0.002 * dist))
		_params(b.spot_mat, {&"color": color, &"power": power, &"core": size, &"kind": kind})
		glow.global_position = to
		_params(b.glow_mat, {&"color": color, &"power": power * (0.20 if scoped else 0.42) * minf(bright, 1.4), &"half_size": size * (3.0 if scoped else 6.0),
			&"min_px": 13.0 if bright <= 1.0 else 17.0, &"star": 0.0})
		light.global_position = to + n * 0.12 + to_eye * 0.03
		light.light_color = color
		light.light_energy = (0.25 if scoped else 0.55) * power * minf(bright, 1.4)
		light.omni_range = clampf(0.45 + dist * 0.012, 0.45, 1.3)
	var label := b.label as Label3D
	label.visible = bool(shot.readout) and lit
	if label.visible:
		label.text = String(shot.text)
		label.global_position = to
		var fov := cam.fov if cam != null else 75.0
		label.pixel_size = 0.0011 * tan(deg_to_rad(fov) * 0.5) / 0.767       # as big through a scope as without
		label.modulate = Color(1.0, 0.93, 0.88)


## Nothing of the laser shows (a flashlight on its own).
static func dark(b: Dictionary) -> void:
	(b.root as Node3D).visible = true
	for part: String in ["Beam", "Lens", "Dot", "Glow"]:
		(b[part] as MeshInstance3D).visible = false
	(b.light as OmniLight3D).visible = false
	(b.label as Label3D).visible = false


## Where a laser points: `aim` (where the player aims) turned by how far the gun is off the way it is usually held. `state`:
## kept per gun; `held`: the laser's own basis; `t`: how far aimed in; `calm`: nothing is being done with the gun.
static func follow(state: Dictionary, held: Basis, aim: Vector3, t: float, calm: bool, local: bool, now: float) -> Vector3:
	var frame := Basis.looking_at(aim, Vector3.UP if absf(aim.y) < 0.999 else Vector3.RIGHT)
	var q := (frame.inverse() * held.orthonormalized()).get_rotation_quaternion()
	var delta := clampf(now - float(state.get("now", now)), 0.0, 0.1)
	state["now"] = now
	var last: Quaternion = state.get("last", q)
	state["last"] = q
	var still := 0.0
	if not calm:
		still = 0.0
	elif delta <= 0.0:
		still = float(state.get("still", 0.0))
	elif last.angle_to(q) / delta < deg_to_rad(8.0):
		still = float(state.get("still", 0.0)) + delta
	state["still"] = still
	var rest := q
	if not local:                       # someone else: their gun's quick movements, always coming back to where they aim
		rest = (state.get("hip", q) as Quaternion).slerp(q, 1.0 - exp(-delta / 0.35))
		state["hip"] = rest
	else:
		if calm and still > 0.25 and (t < 0.02 or t > 0.98):
			var which := "hip" if t < 0.02 else "aim"
			var known := float(state.get(which + "_known", 0.0))      # quickly at first (the gun may still be coming to rest)
			state[which + "_known"] = known + delta
			state[which] = (state[which] as Quaternion).slerp(q, 1.0 - exp(-delta / (0.2 if known < 1.0 else LEARN))) if state.has(which) else q
		if state.has("hip") and state.has("aim"):
			rest = (state["hip"] as Quaternion).slerp(state["aim"], t)
		elif state.has("hip"):
			rest = (state["hip"] as Quaternion).slerp(q, smoothstep(0.0, 1.0, t))
		elif state.has("aim"):
			rest = (state["aim"] as Quaternion).slerp(q, smoothstep(0.0, 1.0, 1.0 - t))
	return (frame * Basis(q * rest.inverse()) * Vector3.FORWARD).normalized()


static func _params(mat: ShaderMaterial, values: Dictionary) -> void:
	for key: StringName in values:
		mat.set_shader_parameter(key, values[key])


static func _hash(n: float) -> float:
	return fposmod(sin(n * 12.9898) * 43758.5453, 1.0)


## The home-made laser's bad wiring: 1 lit, 0 out. Unsteady all the time, and most of every 1.6 s or so it stutters: on and
## off several times in under a second. `on_for`: seconds since it came back on (it stutters then too).
static func sputter(now: float, seed_: float, on_for: float) -> float:
	now = fposmod(now, 4096.0) + fposmod(seed_, 97.0) * 3.7
	var turn := floorf(now / 1.6)
	var into := now - turn * 1.6
	var start := _hash(turn) * 0.7
	var long := 0.35 + 0.45 * _hash(turn + 0.37)
	var step := floorf(now * 15.0)
	if on_for < 0.45 or (into >= start and into < start + long and _hash(turn + 0.71) < 0.8):
		var h := _hash(step + 0.13)
		return 0.0 if h < 0.5 else (0.3 if h < 0.65 else 1.0)
	return 0.78 + 0.22 * _hash(step + 0.57)


const BEAM := """
shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, depth_draw_never, blend_mix, shadows_disabled, fog_disabled;
uniform vec3 color : source_color = vec3(1.0, 0.1, 0.06);
uniform float power = 1.0;
uniform float span = 1.1;             // metres drawn
uniform float reach = 1.1;            // metres until the light is gone
varying float half_w;                 // half the strip's width here, metres
varying float core;                   // half the bright line's width here
varying float along;                  // metres from the lens
varying float toward;                 // 1: it shines at you

float hash(float n) { return fract(sin(n * 12.9898) * 43758.5453); }
float soft(float x) { float i = floor(x); float f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(hash(i), hash(i + 1.0), f); }

void vertex() {
	vec3 a = (MODELVIEW_MATRIX * vec4(0.0, -0.5, 0.0, 1.0)).xyz;
	vec3 b = (MODELVIEW_MATRIX * vec4(0.0, 0.5, 0.0, 1.0)).xyz;
	float t = clamp(VERTEX.y + 0.5, 0.0, 1.0);
	vec3 p = mix(a, b, t);
	vec3 dir = normalize(b - a);
	vec3 side = cross(dir, -p);
	side = length(side) > 0.00001 ? normalize(side) : vec3(1.0, 0.0, 0.0);
	float px = 2.0 * max(-p.z, 0.02) / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	along = t * span;
	core = max(0.0014, px * 0.9);
	half_w = max(0.007 + 0.012 * along / reach, core * 4.0);                      // opens out a little
	toward = max(dot(dir, normalize(-p)), 0.0);
	VERTEX = p + side * sign(VERTEX.x) * half_w;
	NORMAL = normalize(-p);
	UV = vec2(sign(UV.x - 0.5), t);
}

void fragment() {
	float x = abs(UV.x) * half_w;
	float line = exp(-pow(x / core, 2.0));
	float halo = pow(max(1.0 - x / half_w, 0.0), 1.8);
	float left = clamp(1.0 - along / reach, 0.0, 1.0);
	float dust = 0.75 + 0.5 * soft(along * 16.0 - TIME * 0.9);
	float a = (line * 0.50 * pow(left, 3.0) + halo * 0.34 * pow(left, 1.8)) * dust * (1.0 + 0.8 * pow(toward, 6.0));
	ALBEDO = mix(color, vec3(1.0), line * 0.45 * pow(left, 4.0));
	ALPHA = clamp(a * power, 0.0, 0.9);
}
"""

const SPOT := """
shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, depth_draw_never, blend_mix, shadows_disabled, fog_disabled;
uniform vec3 color : source_color = vec3(1.0, 0.1, 0.06);
uniform float power = 1.0;
uniform float core = 0.02;            // the bright middle's radius, metres
uniform int kind = 0;                 // 1: infrared, a ring; 2: home-made, an uneven blob

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	vec3 mid = MODELVIEW_MATRIX[3].xyz;
	float px = 2.0 * max(-mid.z, 0.02) / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float r = max(core, px * (kind == 1 ? 4.5 : 2.2)) * 3.0;                      // never too small to see
	VERTEX = mid + (MODELVIEW_MATRIX * vec4(VERTEX.xy * 2.0 * r, 0.0, 0.0)).xyz;
	NORMAL = normalize((MODELVIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
}

void fragment() {
	vec2 p = (UV - 0.5) * 6.0;                                                    // 1 = the core's edge
	float r = length(p);
	float aa = max(fwidth(r), 0.02);
	float ang = atan(p.y, p.x);
	if (kind == 2) { r *= 1.0 + 0.16 * sin(ang * 2.0 + 0.7) + 0.09 * sin(ang * 5.0 + 2.0); }
	float body = 1.0 - smoothstep(1.0 - max(aa, 0.25), 1.0 + max(aa, 0.25), r);
	float hot = 1.0 - smoothstep(0.10, 0.80, r);
	float skirt = exp(-max(r - 0.8, 0.0) * 2.1) * (1.0 - smoothstep(2.2, 3.0, r));
	float grain = hash(floor(p * 5.0) + floor(TIME * 12.0) * 0.37);               // a laser's dot is grainy, and shimmers
	skirt *= mix(0.55 + 0.75 * grain, 0.8, clamp(aa * 1.5, 0.0, 1.0));
	float a = max(body, skirt * 0.62);
	vec3 c = mix(color, vec3(1.0), hot * 0.82);
	if (kind == 1) {
		float w = max(0.16, aa);
		a = max((1.0 - smoothstep(w * 0.5, w, abs(r - 1.0))) * 0.75, (1.0 - smoothstep(0.25, 0.25 + aa, r)) * 0.9);
		c = mix(color, vec3(1.0), 0.25);
	}
	ALBEDO = c;
	ALPHA = clamp(a * power, 0.0, 1.0);
}
"""

const GLOW := """
shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, depth_draw_never, blend_mix, shadows_disabled, fog_disabled;
uniform vec3 color : source_color = vec3(1.0, 0.1, 0.06);
uniform float power = 0.4;
uniform float half_size = 0.1;        // metres
uniform float min_px = 12.0;          // never smaller on the screen
uniform float star = 0.0;             // 1: a lens shining straight at you: streaks and a white middle

void vertex() {
	vec3 mid = MODELVIEW_MATRIX[3].xyz;
	float px = 2.0 * max(-mid.z, 0.02) / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float r = max(half_size, px * min_px);
	float near = 1.0 - min(r * 0.7 / max(length(mid), 0.001), 0.5);                // drawn a little nearer, the same size,
	VERTEX = (mid + vec3(VERTEX.xy * 2.0 * r, 0.0)) * near;                       // so the wall doesn't cut it in half
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float edge = 1.0 - smoothstep(0.55, 1.0, r);
	float a = exp(-r * 4.2) * edge;
	float ray = exp(-abs(p.y) * 38.0) * exp(-abs(p.x) * 3.2) + 0.45 * exp(-abs(p.x) * 38.0) * exp(-abs(p.y) * 5.0);
	float mid = exp(-r * r * 90.0);
	a += star * (ray * 0.8 * edge + mid);
	ALBEDO = mix(color, vec3(1.0), clamp(star * (mid + ray * 0.45), 0.0, 0.95));
	ALPHA = clamp(a * power, 0.0, 1.0);
}
"""
