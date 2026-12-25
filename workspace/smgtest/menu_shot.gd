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
class Me extends Node3D:
	var peer_id := 1; var inventory := Bag.new(); var held: ItemData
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
	win = (load("res://mods/gun_attachments/attach_window.gd") as Script).new(); win.mod = ga; add_child(win); win.is_open = true
	for g: String in G: if OS.get_environment("GUN") in ["", g]: await _gun(g)
	win.queue_free(); await frames(2)
	await _craft()
	print("RESULT %d ok, %d failed" % [ok_n, bad]); get_tree().quit(1 if bad else 0)
func _gun(g: String) -> void:
	var id: StringName = G[g]; var gun: Node = (load("res://mods/gun_attachments/guns/%s/main.gd" % g) as Script).new(); add_child(gun); gun.set_process(false)
	if g in ["ar15", "sniper_rifle"]: gun._mod_id = g; gun._template = gun._load_model({"id": g}, gun.MODEL_GLB)
	else: gun._mod_init(null, {"id": g})
	if gun.has_method(&"_build_held_scene") and gun._scene == null: gun._scene = gun._build_held_scene()
	var item := ItemDB.get_item(id); if item == null: item = ItemData.new(); item.id = id; ItemDB.items[String(id)] = item
	item.gun = true; item.long_gun = not g in ["deagle", "machine_pistol", "homemade_pistol", "duty_pistol", "navy_revolver", "magnum"]; item.display_name = String(ga._profile_of(id).get("name", g.capitalize())) if g != "smg" else "SMG"; item.hand_scene = gun._scene if "_scene" in gun else null
	if item.hand_scene == null: print("no held scene for ", g); gun.queue_free(); return
	me.held = item; ga.row = {}; me.inventory.n = {}; ga.locked = {}
	win.show_gun(id); await frames(20)
	for q in ["muzzle", "laser", "optic", "magazine", "stock"]:
		var o: Array = ga.options_for(id, q)
		for k in o.size(): if k % 3 != 2: me.inventory.n[String(ga.item_id_of(o[k]))] = 1 + k % 2
		if not o.is_empty(): ga.row[q] = o[{"muzzle": 3, "laser": 1, "optic": 1}.get(q, 0) % o.size()]
	win._on_tile("laser"); await frames(2); win._on_tile("muzzle"); await frames(40); await shot(g + "_full"); gun.queue_free(); await frames(2)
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
	await shot("craft")
