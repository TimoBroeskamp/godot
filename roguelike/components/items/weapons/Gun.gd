extends Sprite2D

@onready var marker_2d: Marker2D = $Marker2D
const BULLET = preload("res://components/items/projectiles/Bullet.tscn")


func shoot(damage: float, pierce: int) -> void:
	var new_bullet = BULLET.instantiate()
	new_bullet.get_node("HitBox").damage = damage
	new_bullet.pierce = pierce
	new_bullet.position = marker_2d.global_position
	new_bullet.target_position = (get_global_mouse_position() - marker_2d.global_position).normalized()
	get_tree().current_scene.add_child(new_bullet)
