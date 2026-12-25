extends Node
## Stand-in for Gun Attachments: its new_craft_page.
var made := 0
func new_craft_page() -> Control:
	made += 1
	var page := ScrollContainer.new()
	page.name = "CraftList"
	return page
