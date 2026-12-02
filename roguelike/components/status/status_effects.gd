class_name StatusEffects
extends Node2D
## Burn / chill / freeze on an enemy. Added to every Enemy by enemy.gd.

# Scenes are loaded when needed, not with preload(): Enemy -> StatusEffects ->
# Bullet / HitSpark -> ... -> Enemy forms preload cycles that leave scenes empty
# depending on load order. load() is cached, so each file is only read once.
const GROUND_PATCH_PATH := "res://components/effects/ground_patch.tscn"
const FIRE_EXPLOSION_PATH := "res://components/effects/fire_explosion.tscn"
const BULLET_PATH := "res://components/items/projectiles/Bullet.tscn"
const HIT_SPARK_PATH := "res://components/effects/hit_spark.tscn"

const BURN_TICK := 0.5
const BURN_TRAIL_INTERVAL := 0.4
const BURN_TRAIL_LIFETIME := 1.5
const FREEZE_COOLDOWN := 1.0   # time after a freeze before the enemy can be frozen again
const SHATTER_RADIUS := 40.0
const CHILL_TINT := Color(0.7, 0.85, 1.0)
const FREEZE_TINT := Color(0.45, 0.65, 1.0)

var enemy: Enemy
var player_stats: PlayerStats  # who applied the last status (for Combustion / Ice Shards values)

var burn_dps := 0.0
var burn_stacks := 0
var burn_time := 0.0
var burn_trail := false
var slow := 0.0
var chill_time := 0.0
var freeze_time := 0.0

var _burn_tick := 0.0
var _trail_timer := 0.0
var _freeze_cooldown := 0.0
var _thunder_hits := 0
var _sprite: CanvasItem

@onready var flames: CPUParticles2D = $Flames


func _ready() -> void:
	enemy = get_parent()
	flames.color_ramp = ElementFx.ramp(&"fire")
	for child in enemy.get_children():
		if child is AnimatedSprite2D or child is Sprite2D:
			_sprite = child
			break
	enemy.stats.health_depleted.connect(_on_enemy_died)


func is_burning() -> bool:
	return burn_time > 0.0


func is_chilled() -> bool:
	return chill_time > 0.0 or freeze_time > 0.0


func speed_multiplier() -> float:
	if freeze_time > 0.0:
		return 0.0
	if chill_time > 0.0:
		return clampf(1.0 - slow, 0.0, 1.0)
	return 1.0


## Called by a bullet (or ice shard) on hit. Applies the player's elements and
## returns the bonus damage from synergy cards (Pyromaniac / Shatter).
func on_bullet_hit(stats: PlayerStats, damage: float) -> float:
	player_stats = stats
	var bonus := 0.0
	if is_burning():
		bonus += damage * stats.bonus_vs_burning
	if freeze_time > 0.0 and stats.shatter_bonus > 0.0:
		bonus += _shatter(stats, damage)

	if stats.has_element(&"fire"):
		apply_burn(stats.get_burn_dps(), stats.burn_duration, stats.burn_trail, stats, true)
	if stats.has_element(&"ice"):
		if stats.freeze_duration > 0.0 and chill_time > 0.0 and freeze_time <= 0.0 and _freeze_cooldown <= 0.0:
			freeze(stats.freeze_duration)
		apply_chill(stats.slow_amount, stats.slow_duration, stats)
	if stats.has_element(&"electro") and stats.thunder_damage > 0.0:
		_thunder_hits += 1
		if _thunder_hits >= PlayerStats.THUNDER_HITS:
			_thunder_hits = 0
			LightningArc.strike(get_tree(), enemy, stats)
	return bonus


## `add_stack`: bullet hits stack burn (up to burn_max_stacks), ground/explosions only ignite.
func apply_burn(dps: float, duration: float, trail: bool, source: PlayerStats, add_stack := false) -> void:
	if dps <= 0.0 or duration <= 0.0:
		return
	if add_stack and is_burning():
		burn_stacks = mini(burn_stacks + 1, maxi(1, source.burn_max_stacks))
	else:
		burn_stacks = maxi(burn_stacks, 1)
	burn_dps = maxf(burn_dps, dps)
	burn_time = maxf(burn_time, duration)
	burn_trail = burn_trail or trail
	player_stats = source
	flames.emitting = true


func apply_chill(amount: float, duration: float, source: PlayerStats = null) -> void:
	if amount <= 0.0 or duration <= 0.0:
		return
	slow = maxf(slow, amount)
	chill_time = maxf(chill_time, duration)
	if source:
		player_stats = source
	_update_visuals()


func freeze(duration: float) -> void:
	freeze_time = duration
	_update_visuals()


func reset() -> void:
	burn_dps = 0.0
	burn_stacks = 0
	burn_time = 0.0
	burn_trail = false
	_thunder_hits = 0
	slow = 0.0
	chill_time = 0.0
	freeze_time = 0.0
	_freeze_cooldown = 0.0
	player_stats = null
	flames.emitting = false
	_update_visuals()


func _physics_process(delta: float) -> void:
	_freeze_cooldown -= delta
	if burn_time > 0.0:
		_process_burn(delta)
	if freeze_time > 0.0:
		freeze_time -= delta
		if freeze_time <= 0.0:
			_freeze_cooldown = FREEZE_COOLDOWN
			_update_visuals()
	elif chill_time > 0.0:
		chill_time -= delta
		if chill_time <= 0.0:
			slow = 0.0
			_update_visuals()


func _process_burn(delta: float) -> void:
	burn_time -= delta
	_burn_tick += delta
	# Faster ticks (Fast Burn) keep the damage per tick, so they add damage
	var tick_rate := player_stats.burn_tick_rate if player_stats else 1.0
	var interval := BURN_TICK / maxf(tick_rate, 0.1)
	while _burn_tick >= interval:
		_burn_tick -= interval
		enemy.stats.health -= burn_dps * BURN_TICK * burn_stacks
		if not enemy.is_active():
			return  # burned to death this tick

	if burn_trail and player_stats and enemy.velocity.length() > 1.0:
		_trail_timer += delta
		if _trail_timer >= BURN_TRAIL_INTERVAL:
			_trail_timer = 0.0
			var patch: GroundPatch = load(GROUND_PATCH_PATH).instantiate()
			patch.element = &"fire"
			patch.lifetime = BURN_TRAIL_LIFETIME
			patch.player_stats = player_stats
			ElementFx.spawn_ground(get_tree(), patch, enemy.global_position)

	if burn_time <= 0.0:
		burn_time = 0.0
		burn_dps = 0.0
		burn_stacks = 0
		burn_trail = false
		_burn_tick = 0.0
		flames.emitting = false


## Shatter: breaks the freeze for bonus damage that also hits enemies right next to it.
func _shatter(stats: PlayerStats, damage: float) -> float:
	var bonus := damage * stats.shatter_bonus
	freeze_time = 0.0
	_freeze_cooldown = FREEZE_COOLDOWN
	_update_visuals()
	for other in ElementFx.enemies_near(get_tree(), enemy.global_position, SHATTER_RADIUS, [enemy]):
		other.stats.health -= bonus
	var spark = load(HIT_SPARK_PATH).instantiate()
	spark.element = &"ice"
	spark.amount = 24
	ElementFx.spawn_effect(get_tree(), spark, enemy.global_position)
	return bonus


## Ice Shards: real bullets flying outwards, so they apply every on-hit effect.
func _spawn_ice_shards(stats: PlayerStats) -> void:
	var bullet_scene: PackedScene = load(BULLET_PATH)  # cached after the first load
	var start_angle := randf() * TAU
	for i in stats.shard_count:
		var shard = bullet_scene.instantiate()
		shard.is_shard = true
		shard.player_stats = stats
		shard.pierce = stats.pierce
		shard.target_position = Vector2.RIGHT.rotated(start_angle + TAU * i / stats.shard_count)
		shard.get_node("HitBox").damage = stats.get_total_damage() * stats.shard_damage_ratio
		ElementFx.spawn_effect(get_tree(), shard, enemy.global_position)


func _on_enemy_died() -> void:
	if is_chilled() and player_stats and player_stats.shard_count > 0:
		_spawn_ice_shards(player_stats)
	if is_burning() and player_stats and player_stats.explosion_radius > 0.0:
		var explosion = load(FIRE_EXPLOSION_PATH).instantiate()
		explosion.radius = player_stats.explosion_radius
		explosion.damage = player_stats.get_elemental_damage(player_stats.explosion_damage)
		explosion.player_stats = player_stats
		ElementFx.spawn_effect(get_tree(), explosion, enemy.global_position)
	flames.emitting = false


func _update_visuals() -> void:
	if _sprite == null:
		return
	if freeze_time > 0.0:
		_sprite.modulate = FREEZE_TINT
	elif chill_time > 0.0:
		_sprite.modulate = CHILL_TINT
	else:
		_sprite.modulate = Color.WHITE
	if _sprite is AnimatedSprite2D:
		_sprite.speed_scale = 0.0 if freeze_time > 0.0 else 1.0
