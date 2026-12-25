extends Node
func part_name(opt: String) -> String:
	return {"supp": "Suppressor", "rds": "Red dot", "auto": "Auto switch", "ext": "Extended magazine"}.get(opt, opt)
