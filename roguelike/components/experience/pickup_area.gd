extends Area2D
## Player's magnet radius: pulls in any XP gem that enters it.

func _ready() -> void:
	area_entered.connect(_on_area_entered)


func _on_area_entered(area: Area2D) -> void:
	if area.has_method("attract_to"):
		area.attract_to(get_parent())
