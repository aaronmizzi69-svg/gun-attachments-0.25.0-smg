extends Node
var difficulty := 1
func format_money(v: int) -> String:
	var s := str(v); var o := ""
	for i in s.length(): o += ("," if i > 0 and (s.length() - i) % 3 == 0 else "") + s[i]
	return "$" + o
func bank_balance() -> int: return 25000
