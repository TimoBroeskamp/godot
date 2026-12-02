extends CanvasLayer
## In-game pause menu, opened with the "pause" action (Esc).

const MAIN_MENU_SCENE := "res://UI/main_menu.tscn"

@onready var content: Control = %Content
@onready var build_panel: BuildPanel = %BuildPanel
@onready var resume_button: Button = %ResumeButton
@onready var settings_button: Button = %SettingsButton
@onready var main_menu_button: Button = %MainMenuButton
@onready var settings_menu = %SettingsMenu


func _ready() -> void:
	hide()
	settings_menu.hide()
	resume_button.pressed.connect(resume)
	settings_button.pressed.connect(_on_settings_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)
	settings_menu.closed.connect(_on_settings_closed)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause"):
		return
	if visible:
		if settings_menu.visible:
			_on_settings_closed()
		else:
			resume()
	elif not get_tree().paused:
		# Not paused by something else (e.g. the death screen)
		open()
	get_viewport().set_input_as_handled()


func open() -> void:
	get_tree().paused = true
	settings_menu.hide()
	content.show()
	var player = get_tree().get_first_node_in_group("player")
	if player:
		build_panel.refresh(player.get_node("Stats"))
	show()
	resume_button.grab_focus()


func resume() -> void:
	hide()
	get_tree().paused = false


func _on_settings_pressed() -> void:
	content.hide()
	settings_menu.open()


func _on_settings_closed() -> void:
	settings_menu.hide()
	content.show()
	settings_button.grab_focus()


func _on_main_menu_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)
