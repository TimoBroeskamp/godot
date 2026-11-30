extends Sprite2D

@onready var marker_2d: Marker2D = $Marker2D
const BULLET = preload("res://components/items/projectiles/Bullet.tscn")


func shoot(stats: PlayerStats) -> void:
	var new_bullet = BULLET.instantiate()
	new_bullet.get_node("HitBox").damage = stats.get_total_damage()
	new_bullet.pierce = stats.pierce
	new_bullet.player_stats = stats
	new_bullet.position = marker_2d.global_position
	new_bullet.target_position = (get_global_mouse_position() - marker_2d.global_position).normalized()
	get_tree().current_scene.add_child(new_bullet)
