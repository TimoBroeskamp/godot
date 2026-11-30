extends Node2D

## How often the path to the player is recalculated. Recalculating every frame
## for every enemy was the main performance cost with big crowds.
const REPATH_INTERVAL := 0.25
## Closer than this, enemies skip pathfinding and walk straight at the player.
const DIRECT_CHASE_DISTANCE := 48.0

@onready var player = get_tree().get_first_node_in_group("player")
@export var nav_agent: NavigationAgent2D

var move_direction := Vector2.ZERO
var safe_velocity := Vector2.ZERO  ## velocity after crowd avoidance (keeps enemies apart)
var _repath_timer := 0.0

func _ready():
	nav_agent.path_desired_distance = 4
	nav_agent.target_desired_distance = 4
	# Spread repaths over frames so not every enemy recalculates at once
	_repath_timer = randf() * REPATH_INTERVAL
	# Enemies don't physically collide with each other (too expensive in big
	# crowds); the navigation server's avoidance keeps them apart instead.
	# It's switched on by the spawner when the enemy is activated.
	nav_agent.neighbor_distance = 50.0
	nav_agent.max_neighbors = 10
	nav_agent.velocity_computed.connect(func(v: Vector2): safe_velocity = v)


## Sets the agent size from the enemy's collision shape.
func setup_avoidance(shape: Shape2D) -> void:
	nav_agent.radius = maxf(shape.get_rect().size.x, shape.get_rect().size.y) * 0.5


## Called by the enemy each frame with the velocity it wants; the result
## arrives in safe_velocity (one frame later).
func request_velocity(desired: Vector2, max_speed: float) -> void:
	nav_agent.max_speed = max_speed
	nav_agent.velocity = desired


func set_avoidance_active(active: bool) -> void:
	nav_agent.avoidance_enabled = active
	safe_velocity = Vector2.ZERO

func _physics_process(delta):
	if not is_instance_valid(player):
		move_direction = Vector2.ZERO
		return

	var to_player: Vector2 = player.global_position - global_position
	if to_player.length() <= DIRECT_CHASE_DISTANCE:
		move_direction = to_player.normalized()
		return

	_repath_timer -= delta
	if _repath_timer <= 0.0:
		_repath_timer += REPATH_INTERVAL
		nav_agent.target_position = player.global_position

	if nav_agent.is_navigation_finished():
		move_direction = to_player.normalized()
		return

	move_direction = to_local(nav_agent.get_next_path_position()).normalized()
