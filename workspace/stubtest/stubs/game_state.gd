extends Node
var bank := 1000000
func bank_balance() -> int:
	return bank
func bank_try_spend(n: int) -> bool:
	if bank < n:
		return false
	bank -= n
	return true
func format_money(n: int) -> String:
	return "$%d" % n
