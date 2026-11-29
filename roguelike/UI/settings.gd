extends Node
## Autoload "Settings": loads, applies and saves user settings.

const SETTINGS_PATH := "user://settings.cfg"

var fullscreen := false


func _ready() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		fullscreen = config.get_value("display", "fullscreen", false)
	_apply_fullscreen()


func set_fullscreen(value: bool) -> void:
	fullscreen = value
	_apply_fullscreen()
	save()


func save() -> void:
	var config := ConfigFile.new()
	config.set_value("display", "fullscreen", fullscreen)
	config.save(SETTINGS_PATH)


func _apply_fullscreen() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
