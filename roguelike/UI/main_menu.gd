extends Control
## Home screen: Start Game / Settings / Exit Game.

const GAME_SCENE := "res://mainChar.tscn"

@onready var main_panel: Control = %MainPanel
@onready var start_button: Button = %StartButton
@onready var settings_button: Button = %SettingsButton
@onready var exit_button: Button = %ExitButton
@onready var settings_menu = %SettingsMenu


func _ready() -> void:
	start_button.pressed.connect(_on_start_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	exit_button.pressed.connect(_on_exit_pressed)
	settings_menu.closed.connect(_on_settings_closed)
	settings_menu.hide()
	start_button.grab_focus()


func _on_start_pressed() -> void:
	get_tree().change_scene_to_file(GAME_SCENE)


func _on_settings_pressed() -> void:
	main_panel.hide()
	settings_menu.open()


func _on_settings_closed() -> void:
	settings_menu.hide()
	main_panel.show()
	settings_button.grab_focus()


func _on_exit_pressed() -> void:
	get_tree().quit()
