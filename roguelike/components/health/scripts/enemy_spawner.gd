class_name EnemySpawner
extends Node2D

@export var nav_region: NavigationRegion2D
@export var player: Node2D
@export var min_spawn_distance: float = 700.0
@export var pool_size: int = 100

@export var enemy_pool: Array[enemyWeight] = []          # assign your .tres files here
@export var difficulty_curve: Curve                     # x: 0-1 normalized time, y: difficulty value
@export var spawn_budget_curve: Curve                   # x: 0-1 normalized time, y: budget gained per second
@export var run_duration: float = 600.0                 # seconds to reach max difficulty
@export var spawn_interval: float = 0.5                 # seconds between spawn ticks

var elapsed: float = 0.0
var current_difficulty: float = 0.0
var pools: Dictionary = {}       # enemyWeight -> Array[Node2D] (per-type pools, since each type differs)
var spawn_timer: float = 0.0
var budget: float = 0.0            # saved up between ticks, spent on enemies
var next_enemy: enemyWeight        # picked but not yet affordable

const MAX_SAVED_BUDGET := 20.0     # don't save up endlessly while pools are full

func _ready() -> void:
	add_to_group("enemy_spawner")
	for data in enemy_pool:
		_get_pool(data)

## Pool for an enemy type, created on first use (e.g. split-children not in enemy_pool).
func _get_pool(data: enemyWeight) -> Array[Node2D]:
	if pools.has(data):
		return pools[data]
	var pool_array: Array[Node2D] = []
	for i in pool_size:
		var enemy : Enemy = data.scene.instantiate()
		enemy.died.connect(_on_enemy_died.bind(data))
		_deactivate(enemy)
		add_child(enemy)
		pool_array.append(enemy)
	pools[data] = pool_array
	return pool_array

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
	# Budget builds up over time, so early on enemies come slowly and expensive
	# enemies only spawn once enough budget is saved.
	budget = minf(budget + spawn_budget_curve.sample(t) * spawn_interval, MAX_SAVED_BUDGET)
	var attempts := 0
	while attempts < 20:  # attempt cap, avoid infinite loop if pools exhausted
		attempts += 1
		if next_enemy == null:
			next_enemy = _pick_enemy(current_difficulty)
		if next_enemy == null or budget < next_enemy.difficulty_cost:
			break  # wait for more budget
		if not _spawn_from_pool(next_enemy):
			next_enemy = null  # that type's pool was empty, pick again
			continue
		budget -= next_enemy.difficulty_cost
		next_enemy = null

func _pick_enemy(difficulty: float) -> enemyWeight:
	var valid: Array[enemyWeight] = []
	var total_weight := 0.0
	for data in enemy_pool:
		var weight := data.weight_at(difficulty)
		if weight > 0.0:
			valid.append(data)
			total_weight += weight

	if valid.is_empty():
		return null

	var roll := randf() * total_weight
	for data in valid:
		roll -= data.weight_at(difficulty)
		if roll <= 0.0:
			return data
	return valid[-1]

func _spawn_from_pool(data: enemyWeight) -> bool:
	if _get_pool(data).is_empty():
		push_warning("Pool exhausted for %s, consider raising pool_size" % data.scene.resource_path)
		return false
	return spawn_at(data, _get_valid_spawn_point())

## Spawns an enemy of this type at a fixed position, without spending budget
## (used e.g. by splitting enemies). Returns false if that type's pool is empty.
func spawn_at(data: enemyWeight, pos: Vector2) -> bool:
	var pool_array := _get_pool(data)
	if pool_array.is_empty():
		return false
	var enemy : Node2D = pool_array.pop_back()
	enemy.global_position = pos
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
	# Deaths usually happen inside a physics callback (hurtbox area_entered),
	# where collision objects must not be disabled, so return it to the pool deferred.
	_return_to_pool.call_deferred(enemy, data)

func _return_to_pool(enemy: Node2D, data: enemyWeight) -> void:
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
	enemy.get_node("Navigation").set_avoidance_active(true)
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
	# Otherwise living enemies would keep dodging the pooled ones' last position
	enemy.get_node("Navigation").set_avoidance_active(false)
