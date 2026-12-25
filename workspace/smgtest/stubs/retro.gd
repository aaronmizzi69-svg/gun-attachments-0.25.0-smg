class_name RetroStyle extends RefCounted
enum TextureKind { FLAT, NOISE, FABRIC, METAL }
# 0.39.0: a stand-in for the game's gun shader (RETRO=1): snapped vertices, stepped light, its own uv tiling. Not the game's: that one was never seen.
static var _sh: Shader
static func get_surface_shader() -> Shader:
	if OS.get_environment("RETRO") == "": return null
	if _sh == null: _sh = Shader.new(); _sh.code = "shader_type spatial;\nrender_mode diffuse_lambert, specular_disabled;\nuniform vec4 albedo_color : source_color = vec4(1.0);\nuniform sampler2D albedo_texture : source_color, filter_nearest_mipmap, repeat_enable;\nuniform vec2 uv_tiling = vec2(1.0);\nuniform float emission_strength = 0.0;\nuniform vec4 emission_color : source_color = vec4(0.0);\nuniform float ambient_floor = 0.1;\nvoid vertex() { vec4 c = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0); c.xy = floor(c.xy / c.w * 480.0 + 0.5) / 480.0 * c.w; POSITION = c; }\nvoid fragment() { // } a brace in a remark\n\tvec2 at = UV * uv_tiling; vec4 t = texture(albedo_texture, at) * albedo_color; ALBEDO = t.rgb; ROUGHNESS = 1.0; if (emission_strength > 0.0) { EMISSION = emission_color.rgb * emission_strength; } EMISSION += t.rgb * ambient_floor; }\n"
	return _sh
static var _flat: Texture2D
static func texture(_a = null, _b = null, _c = null, _d = null) -> Texture2D:
	if OS.get_environment("RETRO") == "": return null
	if _flat == null: var i := Image.create(64, 64, false, Image.FORMAT_RGB8); i.fill(Color.WHITE); _flat = ImageTexture.create_from_image(i)
	return _flat
static func textured_material(_a = null, _b = null, _c = null, _d = null, _e = null) -> Material: return null
