extends Node
func bases() -> Array: return ["glock19", "glock26", "mp9_pc", "ar15_pistol"]
func types(b: String) -> Array:
	if b == "ar15_pistol":
		return ["std", "drum"]
	return ["std", "mid", "ext", "clear"] if b == "glock26" else ["std", "ext", "clear"]
func item_id(b: String, t: String) -> String: return "rs_mag_%s_%s" % [b, t]
