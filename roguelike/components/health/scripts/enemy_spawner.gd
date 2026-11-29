class_name EnemySpawner
extends Node2D

@export var nav_region: NavigationRegion2D
@export var player: Node2D
@export var min_spawn_distance: float = 700.0
@export var pool_size: int = 100

@export var enemy_pool: Array[enemyWeight] = []          # assign your .tres files here
@export var difficulty_curve: Curve                     # x: 0-1 normalized time, y: difficulty value
@export var spawn_budget_curve: Curve                   # x: 0-1 normalized time, y: budget per tick
@export var run_duration: float = 600.0                 # seconds to reach max difficulty
@export var spawn_interval: float = 0.5                 # seconds between spawn ticks

var elapsed: float = 0.0
var current_difficulty: float = 0.0
var pools: Dictionary = {}       # enemyWeight -> Array[Node2D] (per-type pools, since each type differs)
var spawn_timer: float = 0.0

func _ready() -> void:
	for data in enemy_pool:
		var pool_array: Array[Node2D] = []
		for i in pool_size:
			var enemy : Enemy = data.scene.instantiate()
			enemy.died.connect(_on_enemy_died.bind(data))
			_deactivate(enemy)
			add_child(enemy)
			pool_array.append(enemy)
		pools[data] = pool_array

func _process(delta: float) -> void:
	if not is_instance_valid(player):
		return  # player died, stop spawning
	elapsed += delta
	var t : float = clamp(elapsed / run_duration, 0.0, 1.0)
	current_difficulty = difficulty_curve.sample(t)

	spawn_timer += delta
	if spawn_timer >= spawn_interval:
		spawn_timer = 0.0
		_on_spawn_tick(t)

func _on_spawn_tick(t: float) -> void:
	var budget := spawn_budget_curve.sample(t)
	var attempts := 0
	while budget > 0.0 and attempts < 20:  # attempt cap, avoid infinite loop if pools exhausted
		attempts += 1
		var data := _pick_enemy(current_difficulty)
		if data == null:
			break
		if not _spawn_from_pool(data):
			continue  # that type's pool was empty, try again / different pick next loop
		budget -= data.difficulty_cost

func _pick_enemy(difficulty: float) -> enemyWeight:
	var valid: Array[enemyWeight] = []
	var total_weight := 0.0
	for data in enemy_pool:
		if difficulty >= data.min_difficulty and difficulty <= data.max_difficulty:
			valid.append(data)
			total_weight += data.spawn_weight

	if valid.is_empty():
		return null

	var roll := randf() * total_weight
	for data in valid:
		roll -= data.spawn_weight
		if roll <= 0.0:
			return data
	return valid[-1]

func _spawn_from_pool(data: enemyWeight) -> bool:
	var pool_array: Array[Node2D] = pools[data]
	if pool_array.is_empty():
		push_warning("Pool exhausted for %s, consider raising pool_size" % data.scene.resource_path)
		return false

	var enemy : Node2D = pool_array.pop_back()
	enemy.global_position = _get_valid_spawn_point()
	_activate(enemy)
	return true

func _get_valid_spawn_point() -> Vector2:
	var map_rid := nav_region.get_navigation_map()
	var best_point := Vector2.ZERO
	var best_distance := -1.0
	for i in 30:
		var point := NavigationServer2D.map_get_random_point(map_rid, 1, false)
		var distance := point.distance_to(player.global_position)
		if distance >= min_spawn_distance:
			return point
		if distance > best_distance:
			best_distance = distance
			best_point = point
	# No point far enough away: use the farthest one found instead of spawning on the player
	push_warning("No valid spawn point found after 30 tries, using farthest point (%.0f px)" % best_distance)
	return best_point

func _on_enemy_died(enemy: Node2D, data: enemyWeight) -> void:
	_deactivate(enemy)
	pools[data].append(enemy)

func _activate(enemy: Node2D) -> void:
	# Position is already set by the caller, so the body re-enters physics at the spawn point
	enemy.process_mode = Node.PROCESS_MODE_INHERIT
	enemy.visible = true
	enemy.set_physics_process(true)
	enemy.set_process(true)
	enemy.get_node("CollisionShape2D").set_deferred("disabled", false)
	enemy.get_node("HurtBox").set_deferred("monitoring", true)
	enemy.get_node("HurtBox").set_deferred("monitorable", true)
	enemy.get_node("HitBox").set_deferred("monitoring", true)
	enemy.get_node("HitBox").set_deferred("monitorable", true)
	if enemy.has_method("reset_state"):
		enemy.reset_state()

func _deactivate(enemy: Node2D) -> void:
	# Fully pause pooled enemies (incl. Navigation child) and remove their bodies from physics.
	# set_physics_process(false) alone gets re-enabled by Godot when the node becomes ready.
	enemy.process_mode = Node.PROCESS_MODE_DISABLED
	enemy.visible = false
	enemy.set_physics_process(false)
	enemy.set_process(false)
	enemy.get_node("CollisionShape2D").set_deferred("disabled", true)
	enemy.get_node("HurtBox").set_deferred("monitoring", false)
	enemy.get_node("HurtBox").set_deferred("monitorable", false)
	enemy.get_node("HitBox").set_deferred("monitoring", false)
	enemy.get_node("HitBox").set_deferred("monitorable", false)
