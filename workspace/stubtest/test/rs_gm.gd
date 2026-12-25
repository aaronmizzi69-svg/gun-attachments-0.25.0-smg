extends Node
## Stand-in for Reshape Arms gun manager: its real slot tables and att_get / att_set rules.
const ATT_SLOTS := {"glock19": ["muzzle", "rail", "optic", "mag", "switch"], "glock20": ["muzzle", "rail", "optic", "mag"], "glock20h": ["muzzle", "rail", "optic", "mag"],
	"glock26": ["muzzle", "optic", "mag", "switch"],
	"glock19x": ["muzzle", "rail", "mag"],
	"sw_sd9": ["muzzle", "rail", "mag"],
	"mp9_pc": ["rail", "optic", "mag"],
	"ruger_lcp": ["optic", "mag"], "ruger_max9": ["optic", "mag"],
	"ar15_pistol": ["optic", "rail", "laser", "grip"], "mp15_sbr": ["optic", "rail", "laser", "grip"]}
const SLOT_OPTS := {"muzzle": ["none", "supp"], "rail": ["none", "light", "gtl", "laser", "scout"], "optic": ["none", "rds", "rds2", "rmsc", "duty"], "mag": ["std", "mid", "ext", "clear", "drum"], "switch": ["none", "auto"], "grip": ["none", "vfg"], "laser": ["none", "peq"]}
const ATT_SRC := {
	"glock19": {"supp": "glock19_supp", "light": "glock19_tl", "gtl": "glock19_gtl", "laser": "glock19_laser", "rds": "glock19_rds", "rds2": "glock19_rds2", "ext": "glock19_ext", "clear": "glock19_clear", "auto": "glock19_sw"},
	"glock20": {"supp": "glock20_supp", "light": "glock20_tl", "gtl": "glock20_gtl", "laser": "glock20_laser", "rds": "glock20_rds", "rds2": "glock20_rds2", "ext": "glock20_ext", "clear": "glock20_clear"},
	"ruger_lcp": {"rds": "ruger_lcp_rds", "rmsc": "ruger_lcp_rmsc", "ext": "ruger_lcp_ext"},
	"ruger_max9": {"rds": "ruger_max9_rds", "rmsc": "ruger_max9_rmsc", "ext": "ruger_max9_ext"},
	"glock26": {"supp": "glock26_supp", "rds": "glock26_rds", "rds2": "glock26_rds2", "rmsc": "glock26_rmsc", "mid": "glock26_mid", "ext": "glock26_ext", "clear": "glock26_clear", "auto": "glock26_sw"},
	"glock20h": {"supp": "glock20h_supp", "light": "glock20h_tl", "gtl": "glock20h_gtl", "laser": "glock20h_laser", "rds": "glock20h_rds", "rds2": "glock20h_rds2", "ext": "glock20h_ext", "clear": "glock20h_clear"},
	"glock19x": {"supp": "glock19x_supp", "light": "glock19x_tl", "gtl": "glock19x_gtl", "laser": "glock19x_laser", "ext": "glock19x_ext", "clear": "glock19x_clear"},
	"sw_sd9": {"supp": "sw_sd9_supp", "light": "sw_sd9_tl", "gtl": "sw_sd9_gtl", "laser": "sw_sd9_laser", "ext": "sw_sd9_ext"},
	"mp9_pc": {"light": "mp9_pc_tl", "gtl": "mp9_pc_gtl", "laser": "mp9_pc_laser", "rds": "mp9_pc_rds", "rds2": "mp9_pc_rds2", "ext": "mp9_pc_ext"},
	"ar15_pistol": {"duty": "ar15_pistol_duty", "scout": "ar15_pistol_scout", "vfg": "ar15_pistol_vfg", "peq": "ar15_pistol_peq", "drum": "ar15_pistol_drum"},
	"mp15_sbr": {"duty": "mp15_sbr_duty", "scout": "mp15_sbr_scout", "vfg": "mp15_sbr_vfg", "peq": "mp15_sbr_peq", "drum": "mp15_sbr_drum"},
}
const BASE_OF := {"glock19_rds": "glock19", "glock19_ext": "glock19", "glock19_auto": "glock19", "glock19_tl": "glock19",
	"glock19_supp": "glock19", "glock19_sw": "glock19", "glock19_rds2": "glock19", "glock20_rds2": "glock20", "glock20_tl": "glock20", "glock20_rds": "glock20", "glock20_ext": "glock20", "glock20_supp": "glock20",
	"ruger_lcp_rds": "ruger_lcp", "ruger_lcp_rmsc": "ruger_lcp", "ruger_max9_rmsc": "ruger_max9", "glock26_rmsc": "glock26", "ruger_lcp_ext": "ruger_lcp", "ruger_max9_rds": "ruger_max9", "ruger_max9_ext": "ruger_max9",
	"glock26_supp": "glock26", "glock26_sw": "glock26", "glock26_rds": "glock26", "glock26_rds2": "glock26", "glock26_mid": "glock26", "glock26_ext": "glock26",
	"glock19x_supp": "glock19x", "glock19x_ext": "glock19x", "glock19x_tl": "glock19x",
	"glock19_clear": "glock19", "glock19x_clear": "glock19x", "glock26_clear": "glock26", "glock20_clear": "glock20",
	"glock19_gtl": "glock19", "glock19x_gtl": "glock19x", "glock20_gtl": "glock20",
	"glock20h_clear": "glock20h", "glock20h_ext": "glock20h", "glock20h_rds": "glock20h", "glock20h_rds2": "glock20h", "glock20h_supp": "glock20h", "glock20h_tl": "glock20h", "glock20h_gtl": "glock20h",
	"glock19_laser": "glock19", "glock19x_laser": "glock19x", "glock20_laser": "glock20", "glock20h_laser": "glock20h",
	"sw_sd9_tl": "sw_sd9", "sw_sd9_gtl": "sw_sd9", "sw_sd9_laser": "sw_sd9", "sw_sd9_supp": "sw_sd9", "sw_sd9_ext": "sw_sd9",
	"mp9_pc_tl": "mp9_pc", "mp9_pc_gtl": "mp9_pc", "mp9_pc_laser": "mp9_pc", "mp9_pc_rds": "mp9_pc", "mp9_pc_rds2": "mp9_pc", "mp9_pc_ext": "mp9_pc"}
var att := {}
var owned := {}          # "base|opt" -> true
var kits: Node
func _ready() -> void:
	kits = Node.new()
	kits.set_script(load("res://test/rs_kits.gd"))
	add_child(kits)
	var menu := Node.new()
	menu.name = "Attachments"
	menu.set_script(load("res://test/rs_menu.gd"))
	add_child(menu)
func _base_of(id: String) -> String:
	return str(BASE_OF.get(id, id))
func has_attachments(id: String) -> bool:
	return ATT_SLOTS.has(id)
func slot_opts(base: String, slot: String) -> Array:
	var out: Array = []
	for o in SLOT_OPTS[slot]:
		if o == SLOT_OPTS[slot][0] or (ATT_SRC.get(base, {}) as Dictionary).has(str(o)):
			out.append(o)
	return out
func att_get(base: String, slot: String) -> String:
	var a: Dictionary = att.get(base, {})
	return str(a.get(slot, SLOT_OPTS[slot][0]))
func att_owned(base: String, slot: String, opt: String) -> bool:
	return opt == str(SLOT_OPTS[slot][0]) or owned.has(base + "|" + opt)
func att_set(base: String, slot: String, opt: String, force: bool = false) -> void:
	if not ATT_SLOTS.has(base) or not (ATT_SLOTS[base] as Array).has(slot) or not slot_opts(base, slot).has(opt):
		return
	if not force and not att_owned(base, slot, opt):
		return
	if not att.has(base):
		att[base] = {}
	att[base][slot] = opt
## Stand-in for Reshape's _lib(): the Glock 19 variants' scripts by name.
const LIBS := {"glock19": "glock_lib", "glock19_supp": "glock19_supp_lib", "glock19_rds": "glock_rds_lib", "glock19_rds2": "glock19_rds2_lib",
	"glock19_ext": "glock_ext_lib", "glock19_sw": "glock19_sw_lib", "glock19_tl": "glock19_tl_lib", "glock19_clear": "glock19_clear_lib"}
func _lib(id: String):
	return load("res://mods/reshape_arms/%s.gd" % LIBS[id]) if LIBS.has(id) else null
const PART_SLOT := {"Slide": "optic", "Frame": "rail", "Magazine": "mag", "Magazine2": "mag", "Suppressor": "muzzle", "Switch": "switch"}
