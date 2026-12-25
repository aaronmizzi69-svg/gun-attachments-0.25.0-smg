extends Control
## Gun Attachments 0.37.0: the gun range in the gunsmith (U, RANGE). START puts you in it, first person over the whole screen: your arms
## and your gun with what is on it (range_hands.gd), the mouse to look, WASD to walk, and ESC back to the gunsmith. It is a small room of
## its own and shoots with the gun's real numbers (damage, spread, fire rate, magazine, recoil, reload); no ammo is used, nothing in
## the world hears it and your player doesn't move. Best scores and medals are kept outside the save (player_file.gd); medals open skins.

signal finished(drill: String, score: int, medal: int, better: bool, opened: Array)

const Look := preload("res://mods/gun_attachments/ui_look.gd")
const Hands := preload("res://mods/gun_attachments/range_hands.gd")
const FOV := 72.0
const TURN := 0.0021                     # radians for each step of the mouse, x mine.range_look
const EYES := 1.62
const DRILLS := {
	"popup": {"name": "POP-UPS", "how": "30 seconds. Drop every target that stands up. Heads count double.", "time": 30.0},
	"bull": {"name": "BULLSEYE", "how": "10 shots, 25 metres. Take your time: only where they land counts.", "time": 60.0},
	"movers": {"name": "MOVERS", "how": "30 seconds. They don't stand still. Lead them.", "time": 30.0},
	"free": {"name": "FREE SHOOTING", "how": "No clock and no score. Try the gun, the sights and the reload for as long as you like.", "time": 0.0},
}
const MEDALS := ["", "BRONZE", "SILVER", "GOLD"]
const MEDAL_COLORS := [Color(1, 1, 1, 0.25), Color(0.80, 0.50, 0.28), Color(0.80, 0.84, 0.88), Color(1.0, 0.80, 0.27)]
const HEALTH := 100.0
const TARGET := "
shader_type spatial;
render_mode cull_disabled;
uniform int kind = 0;
uniform float hurt = 0.0;
float cap(vec2 p, vec2 a, vec2 b, float r) { vec2 q = p - a; vec2 d = b - a; return length(q - d * clamp(dot(q, d) / dot(d, d), 0.0, 1.0)) - r; }
void fragment() {
	vec2 p = vec2((UV.x - 0.5), 1.0 - UV.y);
	vec3 c; float g = fract(sin(dot(floor(UV * 180.0), vec2(12.9, 78.2))) * 43758.5) * 0.04;
	if (kind == 0) {
		p.x *= 0.62; float body = min(cap(p, vec2(-0.11, 0.55), vec2(0.11, 0.55), 0.13), cap(p, vec2(0.0, 0.05), vec2(0.0, 0.50), 0.19));
		float head = length((p - vec2(0.0, 0.83)) * vec2(1.12, 0.9)) - 0.095; float d = min(min(body, head), cap(p, vec2(0.0, 0.6), vec2(0.0, 0.76), 0.05));
		if (d > 0.012) discard;
		c = d > 0.0 ? vec3(0.92, 0.90, 0.84) : vec3(0.075, 0.085, 0.10);
		float chest = length((p - vec2(0.0, 0.50)) * vec2(1.0, 0.8)); float line = min(min(abs(chest - 0.055), abs(chest - 0.11)), min(abs(chest - 0.165), abs(head + 0.035)));
		c = mix(c, vec3(0.86, 0.85, 0.80), smoothstep(0.005, 0.0025, line) * step(d, -0.008)); c = mix(c, vec3(0.93, 0.33, 0.13), step(chest, 0.028));
		c = mix(c, vec3(0.93, 0.33, 0.13), step(length((p - vec2(0.0, 0.83))), 0.022));
	} else {
		vec2 q = UV - 0.5; float r = length(q) * 2.0; if (r > 1.0) discard;
		float ring = r * 10.0; c = r < 0.4 ? vec3(0.07, 0.08, 0.09) : vec3(0.93, 0.91, 0.85); float e = abs(fract(ring + 0.5) - 0.5);
		c = mix(c, r < 0.4 ? vec3(0.8) : vec3(0.15), smoothstep(0.07, 0.03, e)); c = mix(c, vec3(0.93, 0.25, 0.12), step(r, 0.1)); }
	c = mix(c, vec3(0.95, 0.30, 0.12), hurt); ALBEDO = c + g; ROUGHNESS = 0.9;
}"

var mod: Object
var gun: StringName = &""
var item: ItemData
var drill := "popup"
var running := false
var score := 0

var _view: SubViewport
var _box: SubViewportContainer
var _hud: Hud
var _world: Node3D
var _cam: Camera3D
var _hand: Node3D                        # holds the gun
var _model: Node3D
var _targets: Array = []                 # {node, mat, hp, up, t, life, vx, kind}
var _side: VBoxContainer
var _tabs := {}
var _go: Button
var _best: Label
var _medal: Label
var _disc: Look.Medal
var _how: Label
var _marks: Label
var _st := {}
var _mag := 30
var _left := 30
var _cool := 0.0
var _reload := 0.0
var _time := 0.0
var _count := 0.0
var _shots := 0
var _hits := 0
var _heads := 0
var _next := 0.0
var _look := Vector2.ZERO                # yaw, pitch
var _kick := Vector2.ZERO                # what the shots add to it for a moment
var inside := false                      # standing in the range: the whole screen, the mouse caught
var _layer: CanvasLayer
var _black: ColorRect
var _hands: Hands
var _keys := {}
var _pointer := false                    # the mouse can't be caught here: the view follows the cursor instead
var _focus_was := true
var _dealt := 0.0
var _row := {}
var _dress_t := 0.0
var _step := 0.0
var _back := 0.0
var _heat := 0.0
var _aim := 0.0
var _down := false
var _aiming := false
var _flash: OmniLight3D
var _puff: MeshInstance3D
var _holes: Array = []
var _shader: Shader
var _rng := RandomNumberGenerator.new()


class Hud extends Control:
	var range_page: Control
	var pops: Array = []                 # [text, at, age, colour, size]
	var trail: Array = []                # [from, to, age]
	var hit := 0.0
	var gap := 12.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		for list: Array in [pops, trail]:
			for i in range(list.size() - 1, -1, -1):
				list[i][2] += delta
				if list[i][2] > (0.9 if list == pops else 0.07):
					list.remove_at(i)
		hit = maxf(0.0, hit - delta * 5.0)
		queue_redraw()

	func _draw() -> void:
		var font := get_theme_default_font()
		var r: Control = range_page
		for t: Array in trail:
			draw_line(t[0], t[1], Color(1.0, 0.85, 0.5, 0.75 * (1.0 - t[2] / 0.07)), 2.0, true)
		var at: Vector2 = r.aim_at()
		var hip: float = r.cross()
		var c := Color(1, 1, 1, 0.9 * hip)
		if hip > 0.01:
			for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				draw_line(at + d * gap, at + d * (gap + 8.0), Color(0, 0, 0, 0.6 * hip), 4.0)
				draw_line(at + d * gap, at + d * (gap + 8.0), c, 2.0)
			draw_circle(at, 1.6, c)
		if hit > 0.0:
			for d: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				draw_line(at + d * 7.0, at + d * 14.0, Color(1.0, 0.35, 0.2, hit), 2.5)
		for p: Array in pops:
			var a: float = 1.0 - smoothstep(0.45, 0.9, p[2])
			var where: Vector2 = p[1] + Vector2(0.0, -46.0 * (1.0 - pow(1.0 - p[2] / 0.9, 3.0)))
			var big: int = p[4]
			draw_string_outline(font, where, p[0], HORIZONTAL_ALIGNMENT_CENTER, -1, big, 6, Color(0, 0, 0, 0.8 * a))
			draw_string(font, where, p[0], HORIZONTAL_ALIGNMENT_CENTER, -1, big, Color(p[3], a))
		r.draw_board(self, font)


func _init() -> void:
	name = "Range"
	process_priority = 50                       # after the arms have moved this frame
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.randomize()
	_box = SubViewportContainer.new()
	_box.name = "Lane"
	_box.stretch = true
	_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_box.offset_right = -276.0
	_box.mouse_filter = Control.MOUSE_FILTER_STOP
	_box.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_box.gui_input.connect(_on_lane_click)
	add_child(_box)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_box.add_child(_view)
	_hud = Hud.new()
	_hud.range_page = self
	_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.offset_right = -276.0
	_hud.clip_contents = true
	add_child(_hud)
	_build_room()
	_build_side()
	visibility_changed.connect(_on_shown)


# ---- THE ROOM --------------------------------------------------------------------------------------

static func _mat(color: Color, rough := 0.9, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m


func _slab(size_m: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size_m
	mi.mesh = b
	mi.material_override = mat
	mi.position = at
	_world.add_child(mi)
	return mi


func _build_room() -> void:
	_world = Node3D.new()
	_view.add_child(_world)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.035, 0.045)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.68, 0.80)
	env.ambient_light_energy = 0.62
	env.fog_enabled = true
	env.fog_light_color = Color(0.10, 0.12, 0.15)
	env.fog_density = 0.012
	var we := WorldEnvironment.new()
	we.environment = env
	_world.add_child(we)
	var concrete := _mat(Color(0.30, 0.31, 0.33))
	var dark := _mat(Color(0.13, 0.14, 0.155))
	var wood := _mat(Color(0.36, 0.25, 0.16))
	var tape := _mat(Color(0.93, 0.62, 0.12), 0.7)
	_slab(Vector3(14.0, 0.2, 44.0), Vector3(0.0, -0.1, -18.0), concrete)
	_slab(Vector3(14.0, 0.2, 44.0), Vector3(0.0, 4.3, -18.0), dark)
	for x: float in [-7.0, 7.0]:
		_slab(Vector3(0.2, 4.6, 44.0), Vector3(x, 2.1, -18.0), dark)
		for i in 7:                             # sound panels
			_slab(Vector3(0.12, 2.4, 3.4), Vector3(x - signf(x) * 0.16, 2.1, -4.0 - i * 4.6), _mat(Color(0.20, 0.215, 0.24) if i % 2 else Color(0.24, 0.15, 0.12)))
	_slab(Vector3(14.0, 4.6, 0.6), Vector3(0.0, 2.1, -33.0), _mat(Color(0.17, 0.135, 0.10)))
	for i in 9:                                 # the rubber bullet trap at the back
		var s := _slab(Vector3(13.6, 0.5, 0.12), Vector3(0.0, 0.3 + i * 0.48, -32.5), _mat(Color(0.10, 0.10, 0.11)))
		s.rotation_degrees.x = 24.0
	for i in 6:                                 # lamps across the ceiling, light on the lane
		var z := -3.0 - i * 5.4
		_slab(Vector3(5.0, 0.06, 0.28), Vector3(0.0, 4.14, z), _mat(Color(1.0, 0.95, 0.85), 0.5, 2.2))
		_slab(Vector3(5.3, 0.12, 0.42), Vector3(0.0, 4.2, z), dark)
	for spec: Array in [[-6.0, 2.2], [-14.0, 2.6], [-22.0, 2.8], [-29.0, 2.4]]:
		var l := OmniLight3D.new()
		l.position = Vector3(0.0, 3.5, spec[0])
		l.omni_range = 11.0
		l.light_color = Color(1.0, 0.93, 0.82)
		l.light_energy = spec[1]
		_world.add_child(l)
	for d: float in [5.0, 10.0, 15.0, 20.0, 25.0]:      # lines on the floor
		_slab(Vector3(13.6, 0.01, 0.07), Vector3(0.0, 0.006, -d), tape)
		var n := Label3D.new()
		n.text = "%d m" % int(d)
		n.font_size = 64
		n.pixel_size = 0.006
		n.position = Vector3(-6.0, 0.02, -d + 0.4)
		n.rotation_degrees.x = -90.0
		n.modulate = Color(0.93, 0.62, 0.12)
		_world.add_child(n)
	for x: float in [-2.35, 2.35]:
		_slab(Vector3(0.05, 0.012, 26.0), Vector3(x, 0.004, -14.0), _mat(Color(0.55, 0.56, 0.58)))
	_slab(Vector3(5.6, 0.09, 0.62), Vector3(0.0, 0.93, -1.25), wood)          # the counter
	_slab(Vector3(5.6, 0.9, 0.08), Vector3(0.0, 0.45, -1.5), dark)
	for x: float in [-2.75, 2.75]:
		_slab(Vector3(0.1, 2.5, 1.3), Vector3(x, 1.25, -1.0), _mat(Color(0.17, 0.18, 0.20)))
	_slab(Vector3(14.0, 4.6, 0.2), Vector3(0.0, 2.1, 3.9), dark)              # behind you: the way back, a bench, the light over it
	_slab(Vector3(1.5, 2.5, 0.08), Vector3(0.0, 1.25, 3.78), _mat(Color(0.20, 0.215, 0.24), 0.6))
	_slab(Vector3(1.24, 2.26, 0.06), Vector3(0.0, 1.13, 3.74), _mat(Color(0.33, 0.13, 0.09), 0.5))
	_slab(Vector3(0.9, 0.26, 0.05), Vector3(0.0, 2.75, 3.76), _mat(Color(0.05, 0.05, 0.06)))
	var sign_ := Label3D.new()
	sign_.text = "GUNSMITH"
	sign_.font_size = 64
	sign_.pixel_size = 0.0022
	sign_.position = Vector3(0.0, 2.75, 3.72)
	sign_.rotation_degrees.y = 180.0
	sign_.modulate = Color(1.0, 0.62, 0.2)
	_world.add_child(sign_)
	for x: float in [-4.0, 4.0]:
		_slab(Vector3(3.6, 0.08, 0.5), Vector3(x, 0.5, 3.45), wood)
		_slab(Vector3(3.4, 0.46, 0.06), Vector3(x, 0.24, 3.5), dark)
	var back := OmniLight3D.new()
	back.position = Vector3(0.0, 3.2, 2.0)
	back.omni_range = 7.0
	back.light_color = Color(1.0, 0.93, 0.82)
	back.light_energy = 1.4
	_world.add_child(back)
	_cam = Camera3D.new()
	_cam.position = Vector3(0.0, EYES, 0.0)
	_cam.fov = FOV
	_cam.near = 0.02
	_cam.current = true
	_world.add_child(_cam)
	_hand = Node3D.new()
	_cam.add_child(_hand)
	var lamp := OmniLight3D.new()               # so the gun itself is lit
	lamp.position = Vector3(-0.35, 0.5, 0.15)
	lamp.omni_range = 2.2
	lamp.light_energy = 0.9
	_cam.add_child(lamp)
	_flash = OmniLight3D.new()
	_flash.light_color = Color(1.0, 0.72, 0.36)
	_flash.omni_range = 7.0
	_flash.light_energy = 0.0
	_flash.position = Vector3(0.15, -0.05, -1.0)
	_cam.add_child(_flash)
	_puff = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.22, 0.22)
	_puff.mesh = q
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	pm.albedo_texture = Look.glow(Color(1.0, 0.78, 0.4, 1.0))
	_puff.material_override = pm
	_puff.visible = false
	_hand.add_child(_puff)


func _build_side() -> void:
	var panel := PanelContainer.new()
	panel.name = "Side"
	panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	panel.offset_left = -260.0
	panel.add_theme_stylebox_override("panel", Look.panel(14.0))
	add_child(panel)
	_side = VBoxContainer.new()
	_side.add_theme_constant_override("separation", 8)
	panel.add_child(_side)
	for id: String in DRILLS:
		var b := Button.new()
		b.name = "Drill_" + id
		b.text = DRILLS[id].name
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0.0, 40.0)
		b.pressed.connect(choose.bind(id))
		_side.add_child(b)
		_tabs[id] = b
	_how = Look.label("", UITheme.FONT_SM, UITheme.TEXT_DIM)
	_how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_how.custom_minimum_size = Vector2(200.0, 66.0)
	_side.add_child(_how)
	_disc = Look.Medal.new(48.0)
	var won := HBoxContainer.new()
	won.add_theme_constant_override("separation", 10)
	_side.add_child(won)
	won.add_child(_disc)
	var says := VBoxContainer.new()
	says.alignment = BoxContainer.ALIGNMENT_CENTER
	says.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	won.add_child(says)
	_medal = Look.label("", UITheme.FONT_MD, UITheme.TEXT, true)
	_best = Look.label("", UITheme.FONT_MD, UITheme.TEXT)
	_marks = Look.label("", UITheme.FONT_SM, UITheme.TEXT_DIM)
	says.add_child(_medal)
	says.add_child(_best)
	_side.add_child(_marks)
	var room := Control.new()
	room.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_side.add_child(room)
	for hint: Array in [["LEFT", "Shoot"], ["RIGHT", "Aim"], ["R", "Reload"], ["WASD", "Walk"]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.add_child(Look.tag(hint[0], UITheme.TEXT_DIM))
		row.add_child(Look.label(hint[1], UITheme.FONT_SM, UITheme.TEXT_DIM))
		_side.add_child(row)
	_go = Button.new()
	_go.name = "Start"
	_go.focus_mode = Control.FOCUS_NONE
	_go.custom_minimum_size = Vector2(0.0, 52.0)
	Look.main_button(_go)
	_go.add_theme_font_size_override("font_size", UITheme.FONT_MD)
	_go.pressed.connect(func() -> void:
		Sfx.play_ui(&"ui_click", -10.0)
		start())
	_side.add_child(_go)


# ---- THE GUN ----------------------------------------------------------------------------------------

func show_gun(id: StringName, row: Dictionary) -> void:
	stop()
	gun = id
	item = ItemDB.get_item(id)
	if item == null:
		return
	_st = mod.call(&"range_stats", id, row)
	_mag = maxi(1, int(_st.mag))
	_left = _mag
	_row = row.duplicate()
	_drop_gun()
	_hands = Hands.new()
	_world.add_child(_hands)
	if _hands.setup(mod, item, row, _cam, mod.call(&"local_player")):
		_hands.aim_speed = float(_st.aim_speed)
		_hands.rounds = _mag
		_hands.draw_gun()
	else:                                       # no arms to be had: the gun on its own
		_hands.clear()
		_hands = null
		_model = Placeholder.visual_for(item)
		if _model != null:
			_hand.add_child(_model)
			mod.call(&"fit_preview", _model, id, row)
			_model.rotation_degrees = Vector3(0.0, 180.0, 0.0)      # the barrel is along +Z in the hand
			_seat.call_deferred()
	choose(drill)


func _drop_gun() -> void:
	if is_instance_valid(_hands):
		_hands.clear()
	_hands = null
	if is_instance_valid(_model):
		_model.queue_free()
	_model = null


# The page is closed: nothing of it stays, and the mouse is left as the game has it by now.
func _on_shown() -> void:
	if not is_visible_in_tree():
		if inside:
			_come_back(false)
		stop()
		_drop_gun()


# The gun low on the right, its back end by the shoulder (or the hand), its muzzle known for the flash.
func _seat() -> void:
	if not is_instance_valid(_model) or not _model.is_inside_tree():
		return
	var inv := _hand.global_transform.affine_inverse()
	var box := AABB()
	var have := false
	for mi: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh != null and mi.is_visible_in_tree():
			var b := (inv * mi.global_transform) * mi.mesh.get_aabb()
			box = box.merge(b) if have else b
			have = true
	if not have:
		return
	var long: bool = box.size.z > 0.45
	_model.position += Vector3(-box.get_center().x, -box.end.y, -box.end.z) + (Vector3(0.0, 0.0, 0.10) if long else Vector3(0.0, 0.0, -0.24))
	_puff.position = Vector3(0.0, -box.size.y * 0.22, _model.position.z * 0.0 - box.size.z + (0.10 if long else -0.24) - 0.05)


func choose(id: String) -> void:
	stop()
	_board = []
	drill = id
	for d: String in _tabs:
		Look.card(_tabs[d], d == id)
	_how.text = DRILLS[id].how
	_clear_targets()
	if id == "bull":
		_add_target(Vector3(0.0, 1.62, -25.0), 1, 1.5)
	elif id == "free":
		choose_targets()
	else:
		for i in 3:
			_add_target(Vector3(-2.2 + i * 2.2, 0.0, -9.0 - i * 4.0), 0, 1.75)
	_tell_best()


func choose_targets() -> void:
	for at: Vector2 in [Vector2(-1.9, -6.0), Vector2(1.6, -10.0), Vector2(-0.6, -15.0), Vector2(2.6, -20.0), Vector2(-2.9, -26.0)]:
		_add_target(Vector3(at.x, 0.0, at.y), 0, 1.75)
	_add_target(Vector3(4.7, 1.62, -25.0), 1, 1.5)


func _tell_best() -> void:
	var mine: Variant = mod.get(&"extras") if mod != null else null
	var best := 0
	var medal := 0
	if mine != null:
		best = int((mine.mine.scores.get(String(gun), {}) as Dictionary).get(drill, 0))
		medal = int((mine.mine.medals.get(String(gun), {}) as Dictionary).get(drill, 0))
	_medal.text = MEDALS[medal] + " MEDAL" if medal > 0 else "NO MEDAL YET"
	_medal.add_theme_color_override("font_color", MEDAL_COLORS[medal])
	_disc.set_to(MEDAL_COLORS[medal], medal > 0)
	_best.text = "Best: %d" % best if best > 0 else "Not shot yet"
	var m := marks()
	_marks.text = "Bronze %d   Silver %d   Gold %d" % m
	(_disc.get_parent() as Control).visible = drill != "free"
	_marks.visible = drill != "free"
	_go.text = "STEP IN"


## What each medal takes: worked out from the gun, so a slow gun isn't asked for a fast gun's score.
func marks() -> Array:
	if drill == "free":
		return [0, 0, 0]
	if drill == "bull":
		# where this gun's shots land on average when it is held dead still, 25 m away on a 1.5 m target
		var each := 8.5 if int(_st.get("pellets", 1)) > 1 else 10.0 - 10.0 * 25.0 * tan(deg_to_rad(float(_st.get("aimed", 1.0)) * 0.5)) * 0.67 / 0.75
		each = clampf(each, 1.5, 9.4)
		return [roundi(each * 7.6), roundi(each * 9.0), roundi(each * 10.0)]
	var need := ceilf(HEALTH / maxf(float(_st.get("damage", 30.0)) * maxi(1, int(_st.get("pellets", 1))) * (0.7 if int(_st.get("pellets", 1)) > 1 else 1.0), 1.0))
	var each := (0.95 if drill == "popup" else 1.25) + (need - 1.0) * float(_st.get("gap", 0.2)) + float(_st.get("reload", 2.0)) * need / float(_mag)
	var par := 30.0 / each * 100.0
	return [snappedi(int(par * 0.45), 50), snappedi(int(par * 0.7), 50), snappedi(int(par * 0.95), 50)]


# ---- TARGETS ----------------------------------------------------------------------------------------

func _clear_targets() -> void:
	for t: Dictionary in _targets:
		(t.node as Node).queue_free()
	_targets.clear()
	for h: Variant in _holes:
		if is_instance_valid(h):
			(h as Node).queue_free()
	_holes.clear()


func _add_target(at: Vector3, kind: int, tall: float) -> Dictionary:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = TARGET
	var root := Node3D.new()
	root.position = at
	_world.add_child(root)
	var hinge := Node3D.new()
	root.add_child(hinge)
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(tall, tall) if kind == 1 else Vector2(tall * 0.62, tall)
	mi.mesh = q
	mi.position.y = 0.0 if kind == 1 else tall * 0.5
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	mat.set_shader_parameter(&"kind", kind)
	mi.material_override = mat
	hinge.add_child(mi)
	if kind == 0:
		var foot := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.7, 0.10, 0.22)
		foot.mesh = b
		foot.material_override = _mat(Color(0.22, 0.23, 0.25), 0.6)
		foot.position = Vector3(0.0, 0.05, -0.02)
		root.add_child(foot)
	var t := {"node": root, "hinge": hinge, "mesh": mi, "mat": mat, "hp": HEALTH, "up": 1.0, "want": 1.0, "life": INF, "vx": 0.0, "kind": kind, "tall": tall, "hurt": 0.0}
	_targets.append(t)
	return t


func _spawn() -> void:
	var up := _targets.filter(func(t: Dictionary) -> bool: return t.want > 0.5).size()
	if up >= (3 if drill == "popup" else 2):
		return
	var at := Vector3(_rng.randf_range(-3.6, 3.6), 0.0, -_rng.randf_range(6.0, 22.0))
	for t: Dictionary in _targets:
		if t.want > 0.5 and absf((t.node as Node3D).position.x - at.x) < 1.0:
			at.x = wrapf(at.x + 2.4, -3.6, 3.6)
	var t := _add_target(at, 0, 1.75)
	t.up = 0.0
	t.life = 3.4 if drill == "popup" else 7.0
	if drill == "movers":
		(t.node as Node3D).position.x = 4.6 * (1.0 if _rng.randf() < 0.5 else -1.0)
		t.vx = -signf((t.node as Node3D).position.x) * _rng.randf_range(1.5, 3.2)


# ---- SHOOTING ---------------------------------------------------------------------------------------

func aim_at() -> Vector2:
	return Vector2(_view.size) * 0.5


# The cross in the middle: only in the range, and gone once you look through the sights.
func cross() -> float:
	return clampf(1.0 - _aim * 2.0, 0.0, 1.0) if inside and _hands != null else (1.0 if inside else 0.0)


func _on_lane_click(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if not inside and click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		start()


# ---- IN AND OUT -------------------------------------------------------------------------------------

## Into the range: the lane over the whole screen, above every menu, and the mouse caught for looking.
func step_in() -> void:
	if inside or not is_visible_in_tree():
		return
	inside = true
	_keys.clear()
	_look = Vector2.ZERO
	_cam.position = Vector3(0.0, EYES, 0.0)
	if _layer == null:
		_layer = CanvasLayer.new()
		_layer.name = "GunRange"
		_layer.layer = 118
		add_child(_layer)
		_black = ColorRect.new()
		_black.color = Color.BLACK
		_black.set_anchors_preset(Control.PRESET_FULL_RECT)
		_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.visible = true
	_hud.theme = UITheme.get_theme()
	for c: Control in [_box, _hud]:
		c.reparent(_layer, false)
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if _black.get_parent() == null:
		_layer.add_child(_black)
	_layer.move_child(_black, -1)
	_fade()
	_focus_was = UIManager.gameplay_has_focus()
	_pointer = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if _hands != null:
		_hands.put_away()                       # and drawn again as you step in
		_hands.draw_gun.call_deferred()


func _fade() -> void:
	_black.color.a = 1.0
	var t := _black.create_tween()
	t.tween_property(_black, ^"color:a", 0.0, 0.35)


func step_out() -> void:
	if inside:
		Sfx.play_ui(&"ui_click", -10.0)
		_come_back(true)
		choose(drill)


func _come_back(to_menu: bool) -> void:
	inside = false
	_down = false
	_aiming = false
	_keys.clear()
	_look = Vector2.ZERO
	_kick = Vector2.ZERO
	_cam.position = Vector3(0.0, EYES, 0.0)
	for c: Control in [_box, _hud]:
		c.reparent(self, false)
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		c.offset_right = -276.0
	_layer.visible = false
	if to_menu:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and inside:
		step_out()
	elif what == NOTIFICATION_PREDELETE and is_instance_valid(_hands):
		_hands.clear()


# Everything pressed in the range stays in the range.
func _input(event: InputEvent) -> void:
	if not inside:
		return
	var key := event as InputEventKey
	var click := event as InputEventMouseButton
	var move := event as InputEventMouseMotion
	if move != null:
		if _pointer:
			var at := move.position / Vector2(get_viewport().get_visible_rect().size) - Vector2(0.5, 0.5)
			_look = Vector2(-at.x * 1.9, -at.y * 1.2)
		else:
			_look += -move.relative * TURN * _speed() * _cam.fov / FOV
			_look.y = clampf(_look.y, -1.2, 1.2)
	elif click != null:
		if click.button_index == MOUSE_BUTTON_LEFT:
			_down = click.pressed
			if click.pressed:
				if running:
					_try_shot()
				elif _count <= 0.0 and _ended_for > 0.5:
					start()
		elif click.button_index == MOUSE_BUTTON_RIGHT:
			_aiming = click.pressed
		elif click.pressed and click.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var mine: Variant = mod.get(&"extras") if mod != null else null
			if mine != null:
				mine.mine.range_look = clampf(snappedf(mine.mine.range_look + (0.1 if click.button_index == MOUSE_BUTTON_WHEEL_UP else -0.1), 0.1), 0.2, 4.0)
				mine.mine.touch()
				_said = ["Look speed %d%%" % roundi(mine.mine.range_look * 100.0), 1.5]
	elif key != null:
		var code: Key = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
		_keys[code] = key.pressed
		if key.pressed and not key.echo:
			if code == KEY_ESCAPE:
				step_out()
			elif code == KEY_R and running:
				_start_reload()
			elif code == _look_key() and _hands != null:
				_hands.inspect()
			elif code == KEY_V and mod.call(&"next_zoom", String(_row.get("optic", ""))):
				Sfx.play_ui(&"ui_click", -12.0)
			elif code >= KEY_1 and code < KEY_1 + DRILLS.size() and _count <= 0.0 and (not running or drill == "free"):
				choose(DRILLS.keys()[code - KEY_1])
				start()
	else:
		return
	get_viewport().set_input_as_handled()


func _look_key() -> Key:                 # v0.38.0: the same one as in the game
	var look: Variant = mod.get(&"inspect") if mod != null else null
	return (look as Object).get(&"key") if is_instance_valid(look) and _hands != null else KEY_NONE


func _speed() -> float:
	var mine: Variant = mod.get(&"extras") if mod != null else null
	return float(mine.mine.range_look) if mine != null else 1.0


var _ended_for := 9.0                    # seconds since the last round ended (a click meant for a target doesn't start the next one)
var _said: Array = ["", 0.0]


func start() -> void:
	if item == null:
		return
	score = 0
	_shots = 0
	_hits = 0
	_heads = 0
	_dealt = 0.0
	_left = _mag
	_reload = 0.0
	_count = 3.0 if drill != "free" else 0.6
	_board = []
	_next = 0.0
	_time = float(DRILLS[drill].time)
	_clear_targets()
	if drill == "bull":
		_add_target(Vector3(0.0, 1.62, -25.0), 1, 1.5)
	elif drill == "free":
		choose_targets()
	step_in()


func stop() -> void:
	running = false
	_count = 0.0
	_time = 0.0
	_down = false
	_ended_for = 0.0
	if _go != null:
		_go.text = "STEP IN"


func _finish() -> void:
	stop()
	var m := marks()
	var medal := 0
	for i in 3:
		if score >= int(m[i]):
			medal = i + 1
	var said: Array = [false, []]
	var mine: Variant = mod.get(&"extras") if mod != null else null
	if mine != null:
		said = mine.call(&"range_result", gun, drill, score, medal)
	_board = [medal, said[0], said[1]]
	for t: Dictionary in _targets:
		t.want = 0.0 if drill != "bull" else 1.0
	_tell_best()
	finished.emit(drill, score, medal, said[0], said[1])


var _board: Array = []                   # the last result, shown until the next start


var _reload_all := 1.0

func _start_reload() -> void:
	if _reload <= 0.0 and _left < _mag:
		_reload = _hands.reload(float(_st.reload)) if _hands != null else float(_st.reload)
		_reload_all = _reload
		Sfx.play_ui(&"empty_click", -14.0)


func _try_shot() -> void:
	if _cool > 0.0 or _reload > 0.0 or not running:
		return
	if drill == "bull" and _shots >= 10:
		return
	if _left <= 0:
		Sfx.play_ui(&"empty_click", -8.0)
		_start_reload()
		return
	_left -= 1
	_shots += 1
	_cool = float(_st.gap)
	if _hands != null:
		_hands.fired(_left)
	var from := _cam.global_position
	var spread := lerpf(float(_st.hip), float(_st.aimed), _aim) + _heat
	var sum := 0.0
	var ring := 0.0
	var struck := {}
	var was_head := false
	var end := aim_at()
	for p in maxi(1, int(_st.pellets)):
		var off := deg_to_rad(spread) * sqrt(_rng.randf()) * 0.5
		var dir := _cam.project_ray_normal(aim_at()).rotated(_cam.global_basis.x, off * sin(_rng.randf() * TAU))
		dir = dir.rotated(_cam.global_basis.y, off * cos(_rng.randf() * TAU)).normalized()
		var hit := _hit(from, dir)
		if hit.is_empty():
			_wall(from, dir)
			continue
		end = _cam.unproject_position(hit.at)
		_hole(hit)
		if int(hit.t.kind) == 1:
			ring = maxf(ring, hit.ring)
			struck[hit.t.node] = hit
			continue
		var by := float(_st.damage) * (float(_st.head) if hit.head else 1.0)
		was_head = was_head or hit.head
		hit.t.hp -= by
		sum += by
		struck[hit.t.node] = hit
	if not struck.is_empty():
		_hits += 1
		_hud.hit = 1.0
	_dealt += sum
	if drill == "bull" or (drill == "free" and ring > 0.0):
		score += int(ring)
		_hud.pops.append([str(int(ring)) if ring > 0.0 else "miss", end + Vector2(18, 0), 0.0, Look.GOOD if ring >= 9 else Color.WHITE, 26])
	elif sum > 0.0:
		_hud.pops.append([str(roundi(sum)) + ("!" if was_head else ""), end + Vector2(18, -6), 0.0, Color(1.0, 0.45, 0.2) if was_head else Color.WHITE, 26 if was_head else 21])
		for h: Dictionary in struck.values():
			h.t.hurt = 1.0
			if h.t.hp <= 0.0 and h.t.want > 0.5:
				h.t.want = 0.0
				var won: int = 200 if h.head else 100
				_heads += 1 if h.head else 0
				score += won
				h.t.life = 1.4
				if drill != "free": _hud.pops.append(["+%d" % won, end + Vector2(18, -34), 0.0, UITheme.ACCENT, 22])
	var muzzle := _muzzle()
	if muzzle.is_finite() and not _cam.is_position_behind(muzzle) and _aim < 0.6:
		_hud.trail.append([_cam.unproject_position(muzzle), end, 0.0])
	var kick := float(_st.kick) * (0.75 if _aim > 0.5 else 1.0)
	_kick += Vector2(_rng.randf_range(-0.35, 0.35) * kick, kick * 0.8) * deg_to_rad(1.0)
	_look.y = minf(_look.y + deg_to_rad(kick * 0.12), 1.2)
	_back = minf(_back + 0.6 + kick * 0.12, 1.6)
	_heat = minf(_heat + float(_st.hip) * 0.10, float(_st.hip) * 0.8)
	_flash.light_energy = 3.0 * float(_st.flash)
	_puff.visible = float(_st.flash) > 0.25 and _hands == null
	_puff.rotation.z = _rng.randf() * TAU
	_puff.scale = Vector3.ONE * _rng.randf_range(0.7, 1.3) * float(_st.flash)
	mod.call(&"range_sound", item, _st)


func _muzzle() -> Vector3:
	if _hands == null:
		return _puff.global_position
	var m: Variant = _hands.view.call(&"_muzzle") if _hands.view.has_method(&"_muzzle") else null
	return (m as Node3D).global_position if is_instance_valid(m) and m is Node3D else Vector3.INF


# A miss: a mark on whatever of the room it hits.
func _wall(from: Vector3, dir: Vector3) -> void:
	var near := INF
	var face := Vector3.ZERO
	for wall: Array in [[Vector3.RIGHT, -6.68], [Vector3.LEFT, -6.68], [Vector3.UP, 0.0], [Vector3.DOWN, -4.18], [Vector3.BACK, -32.3], [Vector3.FORWARD, -3.7]]:
		var toward := dir.dot(wall[0])
		if toward < -0.0001:
			var k: float = (float(wall[1]) - from.dot(wall[0])) / toward
			if k > 0.0 and k < near:
				near = k
				face = wall[0]
	if near == INF:
		return
	var mi := _mark(0.05, Color(0.0, 0.0, 0.0, 0.9))
	_world.add_child(mi)
	mi.global_position = from + dir * near + face * 0.012
	if absf(face.y) > 0.5:
		mi.rotation.x = -PI * 0.5 * signf(face.y)
	else:
		mi.rotation.y = atan2(face.x, face.z)


# Where a bullet lands: the nearest standing target it goes through, or the back wall.
func _hit(from: Vector3, dir: Vector3) -> Dictionary:
	var best := {}
	var near := INF
	for t: Dictionary in _targets:
		if t.want < 0.5 or t.up < 0.6:
			continue
		var at: Vector3 = (t.node as Node3D).position
		if dir.z > -0.01:
			continue
		var k := (at.z - from.z) / dir.z
		var p := from + dir * k
		if k >= near or k < 0.0:
			continue
		if int(t.kind) == 1:
			var r: float = Vector2(p.x - at.x, p.y - at.y).length() / (t.tall * 0.5)
			if r <= 1.0:
				best = {"t": t, "at": p, "head": false, "ring": float(10 - int(r * 10.0))}
				near = k
			continue
		var u := Vector2((p.x - at.x) / t.tall, p.y / t.tall)       # as in TARGET: 1 = the target's height
		var head := ((u - Vector2(0.0, 0.83)) * Vector2(1.12, 0.9)).length() < 0.098
		var body := _cap(u, Vector2(-0.11, 0.55), Vector2(0.11, 0.55)) < 0.133 or _cap(u, Vector2(0.0, 0.05), Vector2(0.0, 0.50)) < 0.193 or _cap(u, Vector2(0.0, 0.6), Vector2(0.0, 0.76)) < 0.05
		if head or body:
			best = {"t": t, "at": p, "head": head, "ring": 0.0}
			near = k
	if best.is_empty() and dir.z < -0.01:
		pass
	return best


static func _cap(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))


func _hole(hit: Dictionary) -> void:
	var mi := _mark(0.032, Color(0.9, 0.87, 0.8, 1.0) if int(hit.t.kind) == 0 else Color(0.95, 0.35, 0.15, 1.0))
	(hit.t.hinge as Node3D).add_child(mi)
	mi.global_position = (hit.at as Vector3) + Vector3(0.0, 0.0, 0.012)


func _mark(wide: float, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := QuadMesh.new()
	c.size = Vector2(wide, wide)
	mi.mesh = c
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = Look.glow(color)
	mi.material_override = m
	_holes.append(mi)
	if _holes.size() > 90:
		var old: Variant = _holes.pop_front()
		if is_instance_valid(old):
			(old as Node).queue_free()
	return mi


func _process(delta: float) -> void:
	if not is_visible_in_tree() or item == null:
		return
	if inside and not _pointer and not _focus_was and UIManager.gameplay_has_focus():
		_pointer = true                         # catching the mouse gave the game's player the controls: not that way, then
		Input.mouse_mode = Input.MOUSE_MODE_CONFINED_HIDDEN
	elif inside:
		var want := Input.MOUSE_MODE_CONFINED_HIDDEN if _pointer else Input.MOUSE_MODE_CAPTURED
		if Input.mouse_mode != want:
			Input.mouse_mode = want
	_ended_for += delta
	_said[1] = maxf(0.0, float(_said[1]) - delta)
	_cool = maxf(0.0, _cool - delta)
	_kick = _kick.lerp(Vector2.ZERO, minf(1.0, delta * 7.0))
	_back = lerpf(_back, 0.0, minf(1.0, delta * 13.0))
	_heat = maxf(0.0, _heat - delta * float(_st.get("hip", 2.0)) * 1.6)
	_flash.light_energy = maxf(0.0, _flash.light_energy - delta * 60.0)
	if _cool < float(_st.get("gap", 0.1)) - 0.045:
		_puff.visible = false
	var walking := _walk(delta)
	_cam.rotation = Vector3(_look.y + _kick.y, _look.x + _kick.x, 0.0)
	if _hands != null:
		_hands.rounds = _left
		_aim = _hands.tick(delta, _aiming and inside and _reload <= 0.0, walking, false)
		_dress_t -= delta
		if _dress_t <= 0.0:                     # a skin is painted in its own time
			_dress_t = 0.5
			mod.call(&"dress_range", _hands, _hands.view, item, _row)
	else:
		_aim = move_toward(_aim, 1.0 if _aiming and inside and _reload <= 0.0 else 0.0, delta * 6.0 * float(_st.get("aim_speed", 1.0)))
	if _reload > 0.0:
		_reload -= delta
		if _reload <= 0.0:
			_left = _mag
	if _count > 0.0:
		_board = []
		var was := ceili(_count)
		_count -= delta
		if ceili(_count) != was:
			Sfx.play_ui(&"ui_click", -8.0)
		if _count <= 0.0:
			running = true
	elif running and drill == "free":
		if _down and bool(item.automatic):
			_try_shot()
	elif running:
		_time -= delta
		_next -= delta
		if drill != "bull" and _next <= 0.0:
			_next = 0.55 if drill == "popup" else 0.9
			_spawn()
		if _down and bool(item.automatic):
			_try_shot()
		if _time <= 0.0 or (drill == "bull" and _shots >= 10 and _cool <= 0.0 and _hud.pops.is_empty()):
			_finish()
	for i in range(_targets.size() - 1, -1, -1):
		var t: Dictionary = _targets[i]
		var n := t.node as Node3D
		t.up = move_toward(t.up, t.want, delta * (6.0 if t.want > 0.5 else 5.0))
		(t.hinge as Node3D).rotation_degrees.x = -88.0 * (1.0 - ease(t.up, 0.6))
		t.hurt = maxf(0.0, t.hurt - delta * 6.0)
		(t.mat as ShaderMaterial).set_shader_parameter(&"hurt", t.hurt * 0.7)
		n.position.x += t.vx * delta
		if drill == "free":
			if t.want < 0.5:
				t.life -= delta
				if t.life <= 0.0:
					t.want = 1.0
					t.hp = HEALTH
		elif running:
			t.life -= delta
			if t.life <= 0.0 or (t.vx != 0.0 and absf(n.position.x) > 4.8 and signf(n.position.x) == signf(t.vx)):
				t.want = 0.0
		if t.want < 0.5 and t.up <= 0.0 and drill != "free":
			n.queue_free()
			_targets.remove_at(i)
	var mid := Vector2(_view.size) * 0.5
	var zoom := float(_st.get("zoom", 1.35))
	if String(_row.get("optic", "")) != "":
		zoom = maxf(1.2, float((mod.call(&"optic_def", String(_row.optic)) as Dictionary).zoom))
	var eased := _aim * _aim * (3.0 - 2.0 * _aim)
	_cam.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(FOV) * 0.5) / lerpf(1.0, zoom, eased)))
	if _hands == null:
		var low := 0.0 if _reload <= 0.0 else sin(clampf(1.0 - _reload / _reload_all, 0.0, 1.0) * PI)
		_hand.position = Vector3(0.15, -0.115, -0.30).lerp(Vector3(0.0, -0.075, -0.24), _aim) + Vector3(0.0, -0.22 * low, 0.045 * _back)
		_hand.rotation = Vector3(0.055 * _back - 0.7 * low, 0.03 * (1.0 - _aim), 0.35 * low)
	var pix := mid.y / tan(deg_to_rad(_cam.fov * 0.5))
	_hud.gap = maxf(4.0, tan(deg_to_rad((lerpf(float(_st.get("hip", 2.0)), float(_st.get("aimed", 1.0)), _aim) + _heat) * 0.5)) * pix)


# WASD behind the counter. True while walking.
func _walk(delta: float) -> bool:
	if not inside:
		return false
	var way := Vector2(float(_keys.get(KEY_D, false)) - float(_keys.get(KEY_A, false)), float(_keys.get(KEY_S, false)) - float(_keys.get(KEY_W, false)))
	if way == Vector2.ZERO:
		_cam.position.y = lerpf(_cam.position.y, EYES, minf(1.0, delta * 8.0))
		return false
	var go := (way.normalized() * delta * 2.6 * (1.0 - 0.45 * _aim)).rotated(-_look.x)
	_cam.position.x = clampf(_cam.position.x + go.x, -2.4, 2.4)
	_cam.position.z = clampf(_cam.position.z + go.y, -0.62, 2.9)
	_step += delta * 9.5
	_cam.position.y = EYES + 0.014 * sin(_step) * (1.0 - _aim)
	return true


## The score board over the lane (drawn by the Hud).
func draw_board(on: Control, font: Font) -> void:
	var w := on.size.x
	var big := 30
	if _count > 0.0:
		var n := str(ceili(_count))
		var s := 110 + int(40.0 * fposmod(_count, 1.0))
		var half := font.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x * 0.5
		on.draw_string_outline(font, Vector2(w * 0.5 - half, on.size.y * 0.45), n, HORIZONTAL_ALIGNMENT_LEFT, -1, s, 10, Color(0, 0, 0, 0.6))
		on.draw_string(font, Vector2(w * 0.5 - half, on.size.y * 0.45), n, HORIZONTAL_ALIGNMENT_LEFT, -1, s, UITheme.ACCENT)
	if float(_said[1]) > 0.0:
		on.draw_string_outline(font, Vector2(0, on.size.y * 0.72), _said[0], HORIZONTAL_ALIGNMENT_CENTER, w, 20, 6, Color(0, 0, 0, 0.7))
		on.draw_string(font, Vector2(0, on.size.y * 0.72), _said[0], HORIZONTAL_ALIGNMENT_CENTER, w, 20, Color.WHITE)
	if running or _count > 0.0:
		on.draw_rect(Rect2(0, 0, w, 54), Color(0.02, 0.02, 0.025, 0.72))
		on.draw_string(font, Vector2(18, 38), str(score) if drill != "free" else "%d damage" % roundi(_dealt), HORIZONTAL_ALIGNMENT_LEFT, -1, big, Color.WHITE)
		var left := "%d%% on target" % roundi(100.0 * _hits / maxf(_shots, 1)) if drill == "free" else "%.1f" % maxf(_time, 0.0) if drill != "bull" else "%d shots left" % maxi(0, 10 - _shots)
		on.draw_string(font, Vector2(0, 38), left, HORIZONTAL_ALIGNMENT_CENTER, w, big, UITheme.ACCENT if _time > 5.0 or drill == "free" else Look.BAD)
		on.draw_string(font, Vector2(0, 38), "RELOADING" if _reload > 0.0 else "%d / %d" % [_left, _mag], HORIZONTAL_ALIGNMENT_RIGHT, w - 18, big, Look.LOCK if _reload > 0.0 or _left == 0 else Color.WHITE)
		if drill in ["popup", "movers"]:
			on.draw_rect(Rect2(0, 54, w * clampf(_time / 30.0, 0.0, 1.0), 3), UITheme.ACCENT)
	elif not _board.is_empty():
		var tall := 210.0 + (30.0 if not (_board[2] as Array).is_empty() else 0.0)
		var r := Rect2(w * 0.5 - 190, on.size.y * 0.5 - tall * 0.5, 380, tall)
		var c: Color = MEDAL_COLORS[_board[0]]
		var s := Look.plate(Color(0.03, 0.03, 0.038, 0.95), c, 2, 0.0, 0, 26)
		on.draw_style_box(s, r)
		if _board[0] > 0:
			Look.Medal.paint(on, r.position + Vector2(190, -22), 34.0, c, true)
		on.draw_string(font, r.position + Vector2(0, 40), DRILLS[drill].name, HORIZONTAL_ALIGNMENT_CENTER, 380, 18, UITheme.TEXT_DIM)
		on.draw_string(font, r.position + Vector2(0, 100), str(score), HORIZONTAL_ALIGNMENT_CENTER, 380, 60, Color.WHITE)
		on.draw_string(font, r.position + Vector2(0, 134), (MEDALS[_board[0]] + " MEDAL" if _board[0] > 0 else "NO MEDAL") + ("   NEW BEST" if _board[1] else ""), HORIZONTAL_ALIGNMENT_CENTER, 380, 20, MEDAL_COLORS[maxi(_board[0], 0)] if _board[0] > 0 else UITheme.TEXT_DIM)
		on.draw_string(font, r.position + Vector2(0, 168), "%d%% on target   %d headshot%s" % [roundi(100.0 * _hits / maxf(_shots, 1)), _heads, "" if _heads == 1 else "s"] if drill != "bull" else "%d of 10 on the paper" % _hits, HORIZONTAL_ALIGNMENT_CENTER, 380, 16, UITheme.TEXT_DIM)
		if not (_board[2] as Array).is_empty():
			on.draw_string(font, r.position + Vector2(0, 204), "NEW SKIN: " + ", ".join((_board[2] as Array).map(func(s: String) -> String: return String(mod.get(&"extras")._row(s).name))), HORIZONTAL_ALIGNMENT_CENTER, 380, 18, Look.GOOD)
	else:
		_line(on, font, "Click to step in")
	if inside:
		var free := not running and _count <= 0.0
		_line(on, font, "CLICK  go again      1-4  another drill      ESC  back to the gunsmith" if free else
			"RIGHT  aim      R  reload      " + (OS.get_keycode_string(_look_key()) + "  inspect      " if _look_key() != KEY_NONE else "") + "WASD  walk      WHEEL  look speed      " + ("1-4  drills      " if drill == "free" else "") + "ESC  back to the gunsmith", 16)


func _line(on: Control, font: Font, text: String, big := 20) -> void:
	if inside:
		on.draw_rect(Rect2(0.0, on.size.y - 50.0, on.size.x, 50.0), Color(0.02, 0.02, 0.025, 0.72))
	on.draw_string_outline(font, Vector2(0, on.size.y - 18), text, HORIZONTAL_ALIGNMENT_CENTER, on.size.x, big, 6, Color(0, 0, 0, 0.7))
	on.draw_string(font, Vector2(0, on.size.y - 18), text, HORIZONTAL_ALIGNMENT_CENTER, on.size.x, big, Color(1, 1, 1, 0.85))
