class_name XpGem
extends Area2D
## Dropped by enemies. Flies to the player once it enters the player's PickupArea.

const ACCELERATION := 1500.0
const COLLECT_DISTANCE := 8.0

var value := 1
var _target: Node2D
var _speed := 0.0


func attract_to(target: Node2D) -> void:
	if _target == null:
		_target = target


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_target):
		return
	_speed += ACCELERATION * delta
	var to_target := _target.global_position - global_position
	if to_target.length() <= maxf(COLLECT_DISTANCE, _speed * delta):
		var experience := _target.get_node_or_null("Experience") as Experience
		if experience:
			experience.add_xp(value)
		queue_free()
		return
	global_position += to_target.normalized() * _speed * delta
