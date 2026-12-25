class_name JuicyWindow extends Control
var window_id := &""; var pauses_game := false; var closable := true; var exclusive := true; var blocks_gameplay := true; var dither_background := false; var panel_path := ^""; var is_open := false
func close() -> void: is_open = false
