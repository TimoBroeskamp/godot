extends Area2D
## Player's magnet radius: pulls in any XP gem that enters it.
## The radius follows PlayerStats.pickup_radius.

@onready var shape: CircleShape2D = $CollisionShape2D.shape


func _ready() -> void:
	area_entered.connect(_on_area_entered)
	var stats: PlayerStats = get_parent().get_node("Stats")
	shape.radius = stats.pickup_radius
	stats.pickup_radius_changed.connect(func(radius: float): shape.radius = radius)


func _on_area_entered(area: Area2D) -> void:
	if area.has_method("attract_to"):
		area.attract_to(get_parent())
