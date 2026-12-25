extends Node
## 0.36.0: the gunsmith and the Crafting page, built by the mod's real scripts with its real guns, parts and icons. OUT=dir: pictures.
const G := {"smg": &"ga_smg", "ar15": &"ar15", "deagle": &"deagle", "lmg": &"lmg", "sawn_off": &"sawn_off", "homemade_pistol": &"homemade_pistol", "machine_pistol": &"machine_pistol", "sniper_rifle": &"sniper_rifle", "battle_rifle": &"battle_rifle", "duty_pistol": &"duty_pistol", "pump_shotgun": &"pump_shotgun", "navy_revolver": &"navy_revolver", "crossbow": &"crossbow", "hunting_rifle": &"hunting_rifle", "typewriter": &"typewriter", "heavy_mg": &"heavy_mg", "ak47": &"ak47", "magnum": &"magnum"}
var ok_n := 0; var bad := 0; var out := OS.get_environment("OUT"); var ga: Node; var win: Control; var me: Me
func ok(c: bool, w: String) -> void:
	if c: ok_n += 1; print("ok    ", w)
	else: bad += 1; print("FAIL  ", w)
class Bag:
	var n := {}
	func paid_count(id: StringName) -> int: return int(n.get(String(id), 0))
	func count_of(id: StringName) -> int: return int(n.get(String(id), 0))
class V extends Node3D:
	var _rest_position := Vector3(0, -0.08, 0); var _rest_rotation := Vector3(0, PI, 0)
class Me extends Node3D:
	var rifle_view := V.new(); var pistol_view := V.new(); var shotgun_view := V.new()
	var peer_id := 1; var is_local := true; var inventory := Bag.new(); var held: ItemData
	func drawn_weapon() -> ItemData: return held
func frames(n: int) -> void: for i in n: await get_tree().process_frame
func shot(n: String) -> void:
	if out != "": await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
func click(at: Vector2, b := MOUSE_BUTTON_LEFT) -> void:
	for down in [true, false]:
		var m := InputEventMouseMotion.new(); m.position = at; m.global_position = at; get_viewport().push_input(m); await get_tree().process_frame
		var e := InputEventMouseButton.new(); e.button_index = b; e.pressed = down; e.position = at; e.global_position = at; get_viewport().push_input(e); await get_tree().process_frame
func inside(c: Control, r: Rect2) -> bool: return r.grow(1.0).encloses(c.get_global_rect())
func _ready() -> void:
	me = Me.new(); add_child(me)
	if not FileAccess.file_exists("res://mods/gun_attachments/ga_menu.gd"): DirAccess.copy_absolute(ProjectSettings.globalize_path("res://ga_menu.gd.txt"), ProjectSettings.globalize_path("res://mods/gun_attachments/ga_menu.gd"))
	ga = (load("res://mods/gun_attachments/ga_menu.gd") as Script).new(); ga.who = me; add_child(ga)
	for id: String in ga.BUILTIN_PROFILES: ga._profiles[id] = (ga.BUILTIN_PROFILES[id] as Dictionary).duplicate(true)
	ga._load_mag_models()
	for a: String in ga.ATTACHMENTS:
		if ga.ATTACHMENTS[a].get("model", "") != "": ga._load_attachment_model(a)
		var it := ItemData.new(); it.id = ga.item_id_of(a); it.display_name = ga.ATTACHMENTS[a].name; ga._items[a] = it; ItemDB.items[String(it.id)] = it
	if DisplayServer.get_name() != "headless": await ga._render_icons()
	ga.extras = ga.Extras.new(); ga.extras.mine.file = "user://test_player_%s_%d.json" % [OS.get_environment("GUN"), OS.get_process_id()]; DirAccess.remove_absolute(ga.extras.mine.file); ga.add_child(ga.extras); ga.extras.start(ga)
	win = (load("res://mods/gun_attachments/attach_window.gd") as Script).new(); win.mod = ga; add_child(win); win.is_open = true
	for g: String in G: if OS.get_environment("GUN") in ["", g]: await _gun(g)
	win.queue_free(); await frames(2)
	await _craft()
	print("RESULT %d ok, %d failed" % [ok_n, bad]); get_tree().quit(1 if bad else 0)
var gun_node: Node
func _setup(g: String) -> ItemData:
	for r: String in ["rifle_ammo", "shotgun_shell"]:
		if not ItemDB.items.has(r): var ro := ItemData.new(); ro.id = StringName(r); ro.display_name = r; ItemDB.items[r] = ro
	for gid: String in ["pistol", "shotgun", "rifle"]: if ItemDB.get_item(StringName(gid)) == null: var it := ItemData.new(); it.id = StringName(gid); it.display_name = gid.capitalize(); it.gun = true; it.long_gun = gid != "pistol"; it.pellet_count = 8 if gid == "shotgun" else 1; ItemDB.items[gid] = it
	var id: StringName = G[g]; var gun: Node = (load("res://mods/gun_attachments/guns/%s/main.gd" % g) as Script).new(); add_child(gun); gun.set_process(false)
	if g in ["ar15", "sniper_rifle"]: gun._mod_id = g; gun._template = gun._load_model({"id": g}, gun.MODEL_GLB); gun._view_script = gun._load_own(gun.VIEW_SCRIPT)
	else: gun._mod_init(null, {"id": g})
	if gun.has_method(&"_build_held_scene") and gun._scene == null: gun._scene = gun._build_held_scene()
	var item := ItemDB.get_item(id); if item == null: item = ItemData.new(); item.id = id; ItemDB.items[String(id)] = item
	item.gun = true; item.long_gun = not g in ["deagle", "machine_pistol", "homemade_pistol", "duty_pistol", "navy_revolver", "magnum"]; item.display_name = String(ga._profile_of(id).get("name", g.capitalize())) if g != "smg" else "SMG"; item.hand_scene = gun._scene if "_scene" in gun else null
	if item.hand_scene == null: print("no held scene for ", g); gun.queue_free(); return null
	ga._gun_nodes[g] = gun
	if gun._item == null: gun._item = item
	gun_node = gun; return item
func _gun(g: String) -> void:
	var item := _setup(g); if item == null: return
	var id := item.id; var gun := gun_node
	me.held = item; ga.row = {}; me.inventory.n = {}; ga.locked = {}
	var t0 := Time.get_ticks_usec(); win.show_gun(id); var t1 := Time.get_ticks_usec(); var most := 0
	for j in 30:
		var t2 := Time.get_ticks_usec(); win._probe(); most = maxi(most, Time.get_ticks_usec() - t2); await get_tree().process_frame
	var t3 := Time.get_ticks_usec(); win._shown = ""; win.refresh(); var t4 := Time.get_ticks_usec(); win._move_pins(); print("TIME %s: open %.0f ms, slowest look %.0f ms, list %.0f ms, markers %.1f ms" % [g, (t1 - t0) / 1000.0, most / 1000.0, (t4 - t3) / 1000.0, (Time.get_ticks_usec() - t4) / 1000.0])
	var open: Array = []; for s: String in win._tiles: if win._tiles[s].button.visible and not win._tiles[s].button.disabled: open.append(s)
	ok(open.size() >= 1 and win._slot in open, "%s: %d slots, %s chosen" % [g, open.size(), win._slot])
	ok(win._pins.at.size() == open.size(), "%s: a marker for each (%d)" % [g, win._pins.at.size()])
	var pv := Rect2(Vector2.ZERO, win._pins.size); var in_view := true
	for s: String in win._pins.at: in_view = in_view and pv.has_point(win._pins.at[s].pos)
	ok(in_view, g + ": the markers are inside the picture"); await shot(g + "_bare")
	var k := 0
	for s: String in open:
		var opts: Array = ga.options_for(id, s); if opts.is_empty(): continue
		win._on_tile(s); await frames(2)
		for j in opts.size():
			if j % 3 != 2: me.inventory.n[String(ga.item_id_of(opts[j]))] = 1 + j % 2
			else: ga.locked[opts[j]] = true
		await frames(20); var o: Array = win._options.get_children().filter(func(c: Node) -> bool: return String(c.name).begins_with("Opt_")); ok(o.size() == opts.size(), "%s %s: %d parts listed" % [g, s, o.size()])
		if o.is_empty(): continue
		var b: Button = o[k % o.size()]; if b.disabled: b = o[0]
		(win._options.get_parent().get_parent() as ScrollContainer).ensure_control_visible(b); await frames(3)
		await click(b.get_global_rect().get_center()); await frames(20); var att := String(b.name).trim_prefix("Opt_") if is_instance_valid(b) else ""; ok(ga.row.has(s), "%s %s: clicking a part fits it (%s)" % [g, s, ga.row.get(s, "nothing")]); k += 1
	if ga.row.size() > 0:
		var fitted: String = ga.row.keys()[0]; win._on_tile(fitted if fitted != "" else win._slot); await frames(20); await shot(g + "_full")
		var pin: Vector2 = win._pins.at[fitted].pos * win._k + win._pins.global_position; win._on_tile(open[-1]); await click(pin); await frames(3); ok(win._slot == fitted or open.size() == 1, "%s: clicking the marker on the gun chooses that slot (%s)" % [g, win._slot])
		var was: int = ga.row.size(); await click(win._tiles[fitted].button.get_global_rect().get_center(), MOUSE_BUTTON_RIGHT); ok(ga.row.size() == was - 1, g + ": right-click takes it off")
	var scr := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size); var fits := true
	for n in ["Options", "Stats", "Slots", "Preview"]: fits = fits and inside(win.find_child(n, true, false), scr)
	ok(fits and win._face.get_node("Stats").get_global_rect().intersection(win._face.get_node("Options").get_global_rect()).get_area() < 1.0 and win._face.get_node("Stats").get_global_rect().intersection(win._face.get_node("Slots").get_global_rect()).get_area() < 1.0, g + ": nothing off the screen or on top of anything else")
	gun.queue_free(); await frames(2)
func _craft() -> void:
	var mats := {"metal_scrap": "Metal Scrap", "circuit_wire": "Circuit Wire", "electrical_component": "Electrical Component", "screw_bag": "Bag of Screws", "plastic_shard": "Plastic Shard", "water_bottle": "Water Bottle"}
	for m: String in mats:
		var it := ItemData.new(); it.id = StringName(m); it.display_name = mats[m]; var im := Image.create(16, 16, false, Image.FORMAT_RGBA8); im.fill_rect(Rect2i(3, 3, 10, 10), Color.from_hsv(hash(m) % 100 / 100.0, 0.35, 0.7)); it.icon = ImageTexture.create_from_image(im); ItemDB.items[m] = it
	ga.made = [{"id": "z", "name": "Home-made Pistol", "item": &"homemade_pistol", "inputs": {"metal_scrap": 4, "screw_bag": 2, "plastic_shard": 1}, "time": 5.0, "group": "Guns"}]
	for a: String in ga.ATTACHMENTS: if ga.ATTACHMENTS[a].has("recipe"): ga.made.append({"id": a, "name": ga.ATTACHMENTS[a].name, "item": ga.item_id_of(a), "inputs": ga.ATTACHMENTS[a].recipe.inputs, "time": ga.ATTACHMENTS[a].recipe.time, "group": "Attachments"})
	me.inventory.n = {"metal_scrap": 3, "circuit_wire": 2, "plastic_shard": 1, "water_bottle": 1, "electrical_component": 1, "screw_bag": 5}; UIManager.local_player = me
	var back := ColorRect.new(); back.color = Color("0b0b0c"); back.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(back)
	var pages := []
	for w: Array in [[408.0, 60.0], [620.0, 560.0]]:      # the game's own sheet, and over another mod's screen
		var host := Control.new(); host.position = Vector2(w[1], 40); host.size = Vector2(w[0], 640); add_child(host)
		var pg: Control = (load("res://mods/gun_attachments/crafting_tab.gd") as Script).new(); pg.ga = ga; pg.set_anchors_preset(Control.PRESET_FULL_RECT); host.add_child(pg); pages.append(pg)
	await frames(30)
	for pg: Control in pages:
		ok(pg._rows.size() == ga.made.size(), "crafting: %d cards" % pg._rows.size()); var wide := true
		for id: String in pg._rows: wide = wide and pg._rows[id].panel.get_global_rect().end.x <= pg.get_global_rect().end.x + 1.0
		ok(wide and pg.get_combined_minimum_size().x < 100, "crafting: no card is wider than the page (%d wide)" % pg.size.x)
		var st := {}; for id: String in pg._rows: st[id] = pg._rows[id].state
		ok(st.z == "locked" and "ready" in st.values() and "short" in st.values(), "crafting: locked, ready and short cards %s" % st)
	await shot("craft")
	var p0: Control = pages[0]; var id := ""; for q: String in p0._rows: if p0._rows[q].state == "ready": id = q; break
	await click(p0._rows[id].button.get_global_rect().get_center()); ok(ga.asked == id, "crafting: CRAFT asks for it (%s)" % ga.asked)
	ga.crafting = [id, 0.6, 1.2]; await frames(20); ok(p0._rows[id].button.text == "1.2 s" and p0._rows[id].bar.share > 0.5, "crafting: time left and a bar while it's made"); ok(p0._rows.keys().all(func(q: String) -> bool: return p0._rows[q].button.disabled), "crafting: nothing else can be started"); await shot("craft_busy")
	ga.crafting = []; await frames(20); ok(p0._rows[id].bar.share == 0.0 and not p0._rows[id].button.disabled, "crafting: back to normal after")
