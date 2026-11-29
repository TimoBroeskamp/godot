extends Control

@onready var health_bar = $Healthbar

func _ready() -> void:
	print("HUD ready auf: ", get_path())
	var player = get_tree().get_first_node_in_group("player")

	var stats: Stats = player.get_node("Stats")
	health_bar.init_health(stats.max_health)

	stats.health_changed.connect(func(_diff):
		health_bar.health = stats.health
	)
	print("testprint", health_bar.health, stats.max_health)
	stats.max_health_changed.connect(func(_diff):
		health_bar.max_value = stats.max_health
		health_bar.damage_bar.max_value = stats.max_health
	)


func _on_timer_timeout() -> void:
	pass # Replace with function body.
