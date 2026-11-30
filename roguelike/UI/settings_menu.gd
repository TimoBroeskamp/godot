extends Control
## Reusable settings panel, used by the main menu and the pause menu.

signal closed

@onready var fullscreen_check: CheckButton = %FullscreenCheck
@onready var back_button: Button = %BackButton


func _ready() -> void:
	fullscreen_check.button_pressed = Settings.fullscreen
	fullscreen_check.toggled.connect(Settings.set_fullscreen)
	# An embedded game window (editor "Game" tab) can't change its window mode.
	if Engine.is_embedded_in_editor():
		fullscreen_check.disabled = true
		fullscreen_check.tooltip_text = "Fullscreen is unavailable while the game is embedded in the editor."
	back_button.pressed.connect(func(): closed.emit())


func open() -> void:
	fullscreen_check.set_pressed_no_signal(Settings.fullscreen)
	show()
	back_button.grab_focus()
