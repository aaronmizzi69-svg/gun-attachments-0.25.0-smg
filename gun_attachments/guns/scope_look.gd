extends RefCounted
## Gun Attachments 0.35.0: how sights look. Shared by main.gd (every optic) and by the AR-15 and the DKS-501 (their own
## sights): the coated glass, the lit dot or ring on it, and the picture you see through a scope.
## DECLARED in mod.json ("hidden_code"): three visual shaders built from the texts below. They only draw.

const STYLES := {"dot": 0, "ring": 1, "chevron": 2, "cross": 3, "wire": 4, "horseshoe": 5, "tree": 6}
const RED := Color(1.0, 0.055, 0.035)
const RETICLE_SIZE := {"dot": 0.010, "ring": 0.022}       # the lit reticle's square, metres (its glow fades out inside)

static var _shaders := {}


static func _shader(id: String, code: String) -> Shader:
	if not _shaders.has(id):
		var s := Shader.new()
		s.code = code
		_shaders[id] = s
	return _shaders[id]


## The glass of a sight. "clear": you look through it (dot sights); "lens": a scope's coated lens, seen from outside;
## "dirty": the home-made scope's scratched plastic.
static func glass(kind: String) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _shader("glass", GLASS)
	mat.set_shader_parameter(&"kind", {"clear": 0, "lens": 1, "dirty": 2}.get(kind, 0))
	return mat


## The lit dot or ring on a sight's glass: a square facing the eye. `per_metre`: the model's units in a metre.
static func reticle(style: String, per_metre := 1.0, tint := RED) -> MeshInstance3D:
	var size := float(RETICLE_SIZE.get(style, 0.010))
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size) * per_metre
	var mat := ShaderMaterial.new()
	mat.shader = _shader("reticle", RETICLE)
	mat.render_priority = Material.RENDER_PRIORITY_MAX
	mat.set_shader_parameter(&"size", size)
	mat.set_shader_parameter(&"tint", tint)
	mat.set_shader_parameter(&"style", int(STYLES.get(style, 0)))
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## The picture through a scope, drawn over the whole screen. Its uniforms: style, radius, aspect, settle.
static func scope() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _shader("scope", SCOPE)
	mat.render_priority = Material.RENDER_PRIORITY_MAX
	return mat


const GLASS := """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform int kind = 0;             // 0 clear, 1 a scope's lens, 2 scratched plastic

void fragment() {
	float face = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float rim = pow(1.0 - clamp(face, 0.0, 1.0), 3.0);
	vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	vec3 bounce = reflect(-normalize(VIEW), normalize(NORMAL) * (FRONT_FACING ? 1.0 : -1.0));
	float sky = smoothstep(-0.1, 0.9, dot(bounce, up));
	vec3 coat = mix(vec3(0.16, 0.34, 0.40), vec3(0.42, 0.26, 0.10), smoothstep(0.15, 0.75, 1.0 - face));
	if (kind == 1) {                  // purple in the middle, green and amber towards the edge, dark behind
		coat = mix(vec3(0.10, 0.07, 0.24), vec3(0.04, 0.22, 0.20), smoothstep(0.02, 0.30, 1.0 - face));
		coat = mix(coat, vec3(0.36, 0.20, 0.06), smoothstep(0.30, 0.75, 1.0 - face));
		ALBEDO = coat * (0.45 + 0.9 * sky);
		ALPHA = 0.90;
		ROUGHNESS = 0.08;
		SPECULAR = 0.8;
	} else {
		ALBEDO = coat;
		ALPHA = 0.035 + 0.30 * rim + 0.05 * sky;
		ROUGHNESS = 0.12;
		SPECULAR = 0.35;
		if (kind == 2) {
			ALBEDO = mix(coat, vec3(0.42, 0.43, 0.33), 0.8);
			ALPHA += 0.22;
			ROUGHNESS = 0.5;
		}
	}
}
"""

const RETICLE := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled, fog_disabled;
uniform float size = 0.010;       // the square's side, metres
uniform int style = 0;            // 0 dot, 1 ring (a dot in a ring with four marks)
uniform vec3 tint = vec3(1.0, 0.055, 0.035);

void fragment() {
	vec2 p = (UV - 0.5) * size;
	float r = length(p);
	float aa = max(fwidth(r) * 0.8, 0.00002);
	float body = 0.0;
	float near = 0.0;                 // how far off the lit part, for the glow
	if (style == 0) {
		body = 1.0 - smoothstep(0.00072 - aa, 0.00072 + aa, r);
		near = max(r - 0.00072, 0.0);
	} else {
		float w = max(0.00026, aa * 0.9);
		float d = abs(r - 0.0055) - w;
		float along = max(abs(p.x), abs(p.y));
		float across = min(abs(p.x), abs(p.y));
		d = min(d, max(across - w, abs(along - 0.0063) - 0.0009));     // the marks at 12, 3, 6 and 9
		d = min(d, r - max(0.00042, aa * 1.2));
		body = 1.0 - smoothstep(-aa, aa, d);
		near = max(d, 0.0);
	}
	float glow = exp(-near / (style == 0 ? 0.00070 : 0.00045)) * 0.42;
	glow *= 1.0 - smoothstep(size * 0.36, size * 0.5, r);
	float hot = style == 0 ? 1.0 - smoothstep(0.0, 0.00060, r) : body * 0.35;
	ALBEDO = mix(tint, mix(tint, vec3(1.0), 0.45), hot * 0.75);
	ALPHA = clamp(max(body, glow), 0.0, 1.0);
}
"""

const SCOPE := """
shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_disabled, blend_mix, shadows_disabled, fog_disabled;
uniform float aspect = 1.7778;
uniform int style = 3;            // 2 chevron, 3 cross, 4 wire, 5 horseshoe, 6 tree
uniform vec3 lit_color = vec3(1.0, 0.055, 0.035);
uniform float radius = 0.46;      // the picture's (share of the screen's height)
uniform float settle = 1.0;       // 0..1: the eye coming in behind the scope: its shadow slides off the picture

float on(float d, float aa) { return 1.0 - smoothstep(-aa, aa, d); }          // d: distance outside a shape
float seg(vec2 p, vec2 a, vec2 b) { vec2 q = p - a; vec2 e = b - a; return length(q - e * clamp(dot(q, e) / dot(e, e), 0.0, 1.0)); }
float rect(vec2 p, vec2 c, vec2 h) { vec2 q = abs(p - c) - h; return max(q.x, q.y); }
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float soft(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y); }

float digit(vec2 p, int n, float h) {      // a number 3 x 5 squares big, h high, middle at 0
	int bits[10] = int[10](31599, 9362, 29671, 29647, 23497, 31183, 31215, 29257, 31727, 31695);
	vec2 c = vec2(p.x / h * 5.0 + 1.5, p.y / h * 5.0 + 2.5);
	if (c.x < 0.0 || c.y < 0.0 || c.x >= 3.0 || c.y >= 5.0) { return 0.0; }
	return float((bits[n] >> (14 - (int(c.y) * 3 + int(c.x)))) & 1);
}

void over(inout vec3 col, inout float alpha, vec3 c, float a) {      // lays a colour over what is there
	a = clamp(a, 0.0, 1.0);
	float to = a + alpha * (1.0 - a);
	if (to > 0.0001) { col = (c * a + col * alpha * (1.0 - a)) / to; }
	alpha = to;
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(aspect, 1.0);                                   // the screen's height is 1, +y is down
	float px = 1.0 / max(VIEWPORT_SIZE.y, 1.0);
	float aa = px * 0.75;
	float hair = max(0.00055, px * 0.55);                                       // half a thin line's width
	float r = length(p);
	float ang = atan(p.y, p.x);
	bool home = style == 4;
	float edge = radius * (home ? 1.0 + 0.012 * sin(ang * 2.0 + 0.6) + 0.007 * sin(ang * 5.0 + 1.3) : 1.0);

	// ---- the marks
	float ink = 0.0;                                                            // black
	float lit = 0.0;                                                            // red
	float glow = 0.0;
	if (style == 2) {                                                           // a lit chevron, drop marks under it
		float y = p.y;
		float ax = abs(p.x);
		float band = max(max(1.25 * ax - y, y - 1.25 * ax - 0.0125) * 0.62, ax - 0.0185);
		lit = on(band, aa);
		glow = exp(-max(band, 0.0) / 0.006) * 0.35;
		float stem = rect(p, vec2(0.0, 0.106), vec2(hair, 0.066));
		float marks = 1.0;
		for (int i = 0; i < 4; i++) {
			float h = 0.062 + float(i) * 0.034;
			float half_w = 0.0165 - float(i) * 0.0028;
			marks = min(marks, rect(p, vec2(0.0, h), vec2(half_w, hair)));
			ink = max(ink, digit(p - vec2(half_w + 0.0085, h), i + 4, 0.0115));
		}
		ink = max(ink, on(min(stem, marks), aa));
		float post = rect(vec2(ax, y), vec2(radius * 0.80, 0.0), vec2(radius * 0.22, 0.0016));
		ink = max(ink, on(post, aa));
	} else if (style == 3) {                                                    // fine cross, a mark every half mil, a lit dot
		vec2 a = abs(p);
		float along = max(a.x, a.y);
		float across = min(a.x, a.y);
		float unit = 0.022;
		float cross_ = max(across - hair, 0.0075 - along);
		float n = floor(along / unit + 0.5);
		bool major = mod(n, 2.0) < 0.5;
		float tick = max(abs(along - n * unit) - hair, across - (major ? 0.0075 : 0.0042));
		if (n < 1.0 || n > 9.0) { tick = 1.0; }
		float post = max(across - mix(0.0008, 0.0042, smoothstep(0.215, 0.250, along)), 0.215 - along);
		ink = on(min(min(cross_, tick), post), aa);
		for (int i = 1; i <= 4; i++) {
			float at = float(i) * unit * 2.0;
			ink = max(ink, digit(p - vec2(0.0145, at), i * 2, 0.0110));
			ink = max(ink, digit(p - vec2(at, 0.0165), i * 2, 0.0110) + digit(p - vec2(-at, 0.0165), i * 2, 0.0110));
		}
		float dot_ = r - max(0.0027, px * 1.4);
		lit = on(dot_, aa);
		glow = exp(-max(dot_, 0.0) / 0.0035) * 0.35;
	} else if (style == 5) {                                                    // a lit horseshoe round a dot, three drop marks
		float d = abs(r - 0.052) - 0.0034;
		d = max(d, 0.60 * p.y - abs(p.x) + 0.004);                               // open at the bottom
		d = min(d, r - max(0.0032, px * 1.5));
		lit = on(d, aa);
		glow = exp(-max(d, 0.0) / 0.0055) * 0.32;
		float marks = rect(p, vec2(0.0, 0.040), vec2(0.0105, hair * 1.3));
		marks = min(marks, rect(p, vec2(0.0, 0.066), vec2(0.0080, hair * 1.3)));
		marks = min(marks, rect(p, vec2(0.0, 0.098), vec2(0.0055, hair * 1.3)));
		marks = min(marks, rect(p, vec2(0.0, 0.069), vec2(hair, 0.029)));
		marks = min(marks, rect(vec2(abs(p.x), p.y), vec2(radius * 0.86, 0.0), vec2(radius * 0.16, 0.0015)));
		ink = on(marks, aa);
	} else if (style == 6) {                                                    // a cross with a tree of wind marks under it
		vec2 a = abs(p);
		float unit = 0.026;
		float along = max(a.x, a.y);
		float across = min(a.x, a.y);
		float arms = max(max(across - hair, 0.0085 - along), along - radius);
		float n = floor(along / unit + 0.5);
		float tick = (n < 1.0 || n > 10.0) ? 1.0 : max(abs(along - n * unit) - hair, across - (mod(n, 2.0) < 0.5 ? 0.0065 : 0.0036));
		float d = min(arms, tick);
		float row = floor(p.y / unit + 0.5);
		if (row >= 2.0 && row <= 9.0) {                                              // dots, one more to each side every row
			float col_ = clamp(floor(a.x / unit + 0.5), 1.0, floor(row * 0.5));
			d = min(d, length(vec2(a.x - col_ * unit, p.y - row * unit)) - max(0.0015, px * 0.9));
		}
		d = min(d, max(across - 0.0034, radius * 0.80 - along + (p.y > a.x ? 1.0 : 0.0)));     // heavy posts, not at the bottom
		ink = on(d, aa);
		for (int i = 1; i <= 4; i++) {
			float at = float(i) * unit * 2.0;
			ink = max(ink, digit(p - vec2(float(i) * unit + 0.0150, at), i * 2, 0.0112));
		}
		float dot_ = r - max(0.0024, px * 1.3);
		lit = on(dot_, aa);
		glow = exp(-max(dot_, 0.0) / 0.0035) * 0.35;
	} else if (home) {                                                          // two twisted wires, a bit crooked
		vec2 q = vec2(p.x * 0.99875 - p.y * 0.04998, p.x * 0.04998 + p.y * 0.99875);
		q += vec2(0.0012 * sin(q.y * 31.0), 0.0014 * sin(q.x * 27.0 + 1.0));
		float d = min(abs(q.x), abs(q.y)) - max(0.0017, px);
		ink = on(d, aa);
	}

	// ---- the picture: clear in the middle, darker to the edge, the lens's coat and rim
	vec3 col = vec3(0.0);
	float alpha = 0.0;
	float in_ = r / edge;
	float slide = 1.0 - settle;
	vec2 pupil = p - vec2(-0.10, 0.16) * slide * slide;
	float shade = smoothstep(0.80 - 0.45 * slide, 1.0 - 0.25 * slide, length(pupil) / edge);
	shade = max(shade * shade * 0.92, smoothstep(0.55, 1.0, in_) * 0.22);
	alpha = shade;
	float coat = smoothstep(0.90, 0.985, in_) * 0.20;
	over(col, alpha, vec3(0.10, 0.20, 0.34), coat);
	float glare = smoothstep(0.80, 0.93, in_) * (1.0 - smoothstep(0.93, 0.965, in_)) * smoothstep(0.55, 1.0, dot(p / max(r, 0.0001), vec2(-0.55, -0.835)));
	over(col, alpha, vec3(0.75, 0.85, 1.0), glare * 0.16);
	if (home) {                                                                 // scratches, smears and dust on the plastic
		float smear = soft(p * vec2(9.0, 5.0) + 3.0) * soft(p * 23.0);
		float scr = 0.0;
		for (int i = 0; i < 7; i++) {
			vec2 a = (vec2(hash(vec2(float(i), 1.0)), hash(vec2(float(i), 2.0))) - 0.5) * 0.62;
			vec2 b = a + (vec2(hash(vec2(float(i), 3.0)), hash(vec2(float(i), 4.0))) - 0.5) * 0.30;
			scr = max(scr, on(seg(p, a, b) - px * 0.35, aa) * (0.25 + 0.5 * soft(p * 90.0)));
		}
		float dust = step(0.9965, hash(floor(p * 260.0))) * 0.5;
		float grime = smoothstep(0.60, 1.0, in_ + 0.12 * soft(p * 14.0)) * 0.45;
		vec3 dirt = mix(vec3(0.52, 0.52, 0.40), vec3(0.20, 0.15, 0.09), grime);
		float a = max(max(smear * 0.17, scr * 0.45), max(dust, grime));
		over(col, alpha, dirt, a);
	}

	// ---- the marks over it
	float inside = 1.0 - smoothstep(0.985, 1.0, in_);
	glow *= inside;
	over(col, alpha, lit_color, glow);
	vec3 line_col = vec3(0.012);
	if (home) { line_col = mix(vec3(0.05, 0.035, 0.025), vec3(0.30, 0.17, 0.09), 0.5 + 0.5 * sin((p.x - p.y) * 900.0)); }
	over(col, alpha, line_col, ink * inside);
	over(col, alpha, mix(lit_color, vec3(1.0), 0.05), lit * inside);

	// ---- the scope's own body round the picture: a bright rim, then the dark wall of the tube
	float wall = r - edge;
	if (wall > -aa) {
		float light = 0.5 - 0.5 * p.y / max(r, 0.0001);                            // 1 at the top, 0 at the bottom
		float w = wall / radius;
		vec3 body = vec3(0.0);
		if (home) {
			float rust = soft(vec2(ang * 14.0, w * 60.0)) * 0.6 + soft(vec2(ang * 40.0, w * 160.0)) * 0.4;
			body = mix(vec3(0.17, 0.155, 0.13), vec3(0.23, 0.11, 0.05), smoothstep(0.35, 0.7, rust)) * (0.35 + 0.75 * light);
			body *= 1.0 - smoothstep(0.02, 0.17, w);
			body += vec3(0.30, 0.27, 0.22) * (1.0 - smoothstep(0.0, 0.010, w)) * (0.3 + 0.7 * light);
		} else {
			body = vec3(0.060, 0.063, 0.070) * (0.25 + 0.9 * light * light);
			float step_ = smoothstep(0.030, 0.034, w) * (1.0 - smoothstep(0.042, 0.046, w));
			body *= 1.0 - 0.7 * step_;                                                // a groove round the tube
			body += vec3(0.20, 0.22, 0.25) * (1.0 - smoothstep(0.0, 0.011, w)) * (0.12 + 0.88 * light * light);
			body += vec3(0.07) * smoothstep(0.044, 0.050, w) * (1.0 - smoothstep(0.050, 0.060, w)) * light;
			body *= 1.0 - smoothstep(0.055, 0.115, w);
		}
		body += (hash(floor(p / px)) - 0.5) * 0.008 * step(0.001, body.r);
		float cover = smoothstep(-aa, aa, wall);
		col = mix(col, max(body, vec3(0.0)), cover);
		alpha = max(alpha, cover);
	}
	ALBEDO = col;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
"""
