extends Control
## HUD XP bar with level label, driven by the player's Experience node.

@onready var bar: ProgressBar = $ProgressBar
@onready var level_label: Label = $LevelLabel


func _ready() -> void:
	var player = get_tree().get_first_node_in_group("player")
	var experience: Experience = player.get_node("Experience")
	_update(experience.xp, experience.xp_to_next(), experience.level)

	experience.xp_changed.connect(func(xp: int, needed: int):
		_update(xp, needed, experience.level)
	)


func _update(xp: int, needed: int, level: int) -> void:
	bar.max_value = needed
	bar.value = xp
	level_label.text = "Lv %d" % level
