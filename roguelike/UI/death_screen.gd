extends CanvasLayer
## Shown when the player dies: Play Again / Quit (back to the home screen).

const MAIN_MENU_SCENE := "res://UI/main_menu.tscn"

@onready var play_again_button: Button = %PlayAgainButton
@onready var quit_button: Button = %QuitButton


func _ready() -> void:
	hide()
	play_again_button.pressed.connect(_on_play_again_pressed)
	quit_button.pressed.connect(_on_quit_pressed)

	var player = get_tree().get_first_node_in_group("player")
	if player:
		var stats: Stats = player.get_node("Stats")
		stats.health_depleted.connect(_on_player_died)


func _on_player_died() -> void:
	get_tree().paused = true
	show()
	play_again_button.grab_focus()


func _on_play_again_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_quit_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)
