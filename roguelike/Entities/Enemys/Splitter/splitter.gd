extends Enemy
class_name Splitter
## Big slime that bursts into several smaller enemies when it dies.

@export var split_into: enemyWeight  ## Enemy type spawned on death
@export var split_count: int = 3
@export var split_radius: float = 18.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

func _physics_process(delta: float) -> void:
	super(delta)
	_update_animation()

## Plays the move animation matching the main movement direction;
## keeps the last one while standing still (e.g. frozen).
func _update_animation() -> void:
	if velocity.length_squared() < 1.0:
		return
	var anim: StringName
	if absf(velocity.x) > absf(velocity.y):
		anim = &"move_right" if velocity.x > 0.0 else &"move_left"
	else:
		anim = &"move_down" if velocity.y > 0.0 else &"move_up"
	if sprite.animation != anim:
		sprite.play(anim)

func _on_death() -> void:
	super()
	var spawner := get_tree().get_first_node_in_group("enemy_spawner")
	if spawner == null or split_into == null:
		return
	var start_angle := randf() * TAU
	for i in split_count:
		var offset := Vector2.RIGHT.rotated(start_angle + TAU * i / split_count) * split_radius
		# Deferred: we're inside a physics callback (hurtbox area_entered)
		spawner.spawn_at.call_deferred(split_into, global_position + offset)
