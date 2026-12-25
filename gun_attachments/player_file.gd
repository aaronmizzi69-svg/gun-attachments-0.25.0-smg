extends RefCounted
## Gun Attachments 0.37.0: what belongs to the player and not to a save: the skins on their guns, how many people each gun has
## dropped (earns skins), saved builds and gun range scores. One small file in the game's user folder on this machine
## (user://gun_attachments_player.json), so all of it is the same in every save and in every friend's game. Money, guns and
## attachments are never in it: those stay in the save.

const FILE := "user://gun_attachments_player.json"
const BUILDS_MAX := 6

var skins := {}                          # gun -> skin id; "gun+" -> the skin on its attachments (v0.39.0)
var kills := {}                          # gun -> how many
var builds := {}                         # gun -> [{"name", "row": {slot: att}, "skin", "parts", "color"}]
var scores := {}                         # gun -> {drill: best score}
var medals := {}                         # gun -> {drill: 1 bronze .. 3 gold}
var seen := {}                           # what was explained once (walkthrough.gd)
var range_look := 1.0                    # how fast the view turns on the gun range
var serial := 0                          # goes up with every change
var file := FILE
var _dirty := false


func load_file() -> String:
	if not FileAccess.file_exists(file):
		return ""
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
	if not (data is Dictionary):
		DirAccess.copy_absolute(file, file + ".unreadable")     # kept, never silently thrown away
		return "%s could not be read: starting a new one (the old one is kept as .unreadable)" % file.get_file()
	for gun: Variant in _dict(data, "skins"):
		skins[str(gun)] = str(data.skins[gun])
	for gun: Variant in _dict(data, "kills"):
		kills[str(gun)] = maxi(0, _int(data.kills[gun]))
	for gun: Variant in _dict(data, "builds"):
		var list: Array = []
		for b: Variant in data.builds[gun] if data.builds[gun] is Array else []:
			if b is Dictionary and _dict(b, "row") is Dictionary and list.size() < BUILDS_MAX:
				var row := {}
				for slot: Variant in _dict(b, "row"):
					row[str(slot)] = str(b.row[slot])
				list.append({"name": str(b.get("name", "Build")).left(18), "row": row, "skin": str(b.get("skin", "")), "parts": str(b.get("parts", "")), "color": str(b.get("color", ""))})
		builds[str(gun)] = list
	for key: String in ["scores", "medals"]:
		for gun: Variant in _dict(data, key):
			var out := {}
			for drill: Variant in data[key][gun] if data[key][gun] is Dictionary else {}:
				out[str(drill)] = _int(data[key][gun][drill])
			(get(key) as Dictionary)[str(gun)] = out
	range_look = clampf(float(data.get("range_look", 1.0)) if data.get("range_look") is float else 1.0, 0.2, 4.0)
	for what: Variant in _dict(data, "seen"):
		seen[str(what)] = true
	serial += 1
	return ""


static func _dict(from: Dictionary, key: String) -> Dictionary:
	return from[key] if from.get(key) is Dictionary else {}


static func _int(v: Variant) -> int:
	return int(v) if v is float or v is int else 0


func touch() -> void:
	serial += 1
	_dirty = true


## Written next to the old one and then put in its place, so a crash in the middle never costs the file.
func save_if_needed() -> String:
	if not _dirty:
		return ""
	_dirty = false
	var f := FileAccess.open(file + ".new", FileAccess.WRITE)
	if f == null:
		return "could not write %s (%s)" % [file.get_file(), error_string(FileAccess.get_open_error())]
	f.store_string(JSON.stringify({"version": 1, "skins": skins, "kills": kills, "builds": builds, "scores": scores, "medals": medals, "range_look": range_look, "seen": seen}, "\t"))
	f.close()
	var err := DirAccess.rename_absolute(file + ".new", file)
	return "" if err == OK else "could not write %s (%s)" % [file.get_file(), error_string(err)]


func total_kills() -> int:
	var n := 0
	for gun: Variant in kills:
		n += int(kills[gun])
	return n


func medal(gun: String) -> int:           # the best one on this gun
	var best := 0
	for drill: Variant in medals.get(gun, {}):
		best = maxi(best, int(medals[gun][drill]))
	return best


func add_kill(gun: String) -> void:
	kills[gun] = int(kills.get(gun, 0)) + 1
	touch()


## Returns true if it is a new best.
func add_score(gun: String, drill: String, score: int, medal_won: int) -> bool:
	var mine: Dictionary = scores.get_or_add(gun, {})
	var won: Dictionary = medals.get_or_add(gun, {})
	var better := score > int(mine.get(drill, 0))
	if better:
		mine[drill] = score
	if medal_won > int(won.get(drill, 0)):
		won[drill] = medal_won
	touch()
	return better
