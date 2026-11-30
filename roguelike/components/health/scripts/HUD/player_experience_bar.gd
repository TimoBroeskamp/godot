extends Control
## HUD XP bar with level label, driven by the player's PlayerStats.

@onready var bar: ProgressBar = $ProgressBar
@onready var level_label: Label = $LevelLabel


func _ready() -> void:
	var player = get_tree().get_first_node_in_group("player")
	var stats: PlayerStats = player.get_node("Stats")
	_update(stats.xp, stats.xp_to_next(), stats.level)

	stats.xp_changed.connect(func(xp: float, needed: int):
		_update(xp, needed, stats.level)
	)


func _update(xp: float, needed: int, level: int) -> void:
	bar.max_value = needed
	bar.value = xp
	level_label.text = "Lv %d" % level
