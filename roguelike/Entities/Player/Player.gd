extends CharacterBody2D

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var stats: Stats = $Stats

func _ready() -> void:
	stats.health_depleted.connect(_on_death)

func _on_death() -> void:
	# Stop player input; the DeathScreen pauses the game and shows the menu
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	get_input()
	var full_velocity = velocity
	
	# Move X axis
	velocity = Vector2(full_velocity.x, 0)
	move_and_slide()
	
	# Move Y axis
	velocity = Vector2(0, full_velocity.y)
	move_and_slide()
# Movement

#calculation to turn for example top-left movement into (1, 1) Voctor
func get_8way_direction(dir: Vector2) -> Vector2:
	if dir.length() < 0.2:  # dead zone
		return Vector2.ZERO
	var angle = dir.angle()  # radians, -PI to PI
	# Snap to nearest 45° increment
	var input_snapped: float = round(angle / (PI / 4)) * (PI / 4)
	return Vector2(cos(input_snapped), sin(input_snapped)).snapped(Vector2.ONE)
	


func get_input() -> void:
	var raw_direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = raw_direction * stats.movement_speed
	
	#get clear values for the animations
	var input_direction = get_8way_direction(raw_direction)
	
	# animations
	if raw_direction == Vector2(0, 0):
		animated_sprite_2d.play("idle_right")
	elif input_direction == Vector2(0, 1):
		animated_sprite_2d.play("walk_down")
	elif input_direction == Vector2(0, -1):
		animated_sprite_2d.play("walk_up")
	elif input_direction == Vector2(1, 0):
		animated_sprite_2d.play("walk_right")
	elif input_direction == Vector2(-1, 0):
		animated_sprite_2d.play("walk_left")
	elif input_direction == Vector2(1, 1):
		animated_sprite_2d.play("walk_down_right")
	elif input_direction == Vector2(-1, -1):
		animated_sprite_2d.play("walk_up_left")
	elif input_direction == Vector2(-1, 1):
		animated_sprite_2d.play("walk_down_left")
	elif input_direction == Vector2(1, -1):
		animated_sprite_2d.play("walk_up_right")
