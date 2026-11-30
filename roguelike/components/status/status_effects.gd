class_name StatusEffects
extends Node2D
## Burn / chill / freeze on an enemy. Added to every Enemy by enemy.gd.

const GROUND_PATCH := preload("res://components/effects/ground_patch.tscn")
const FIRE_EXPLOSION := preload("res://components/effects/fire_explosion.tscn")

const BURN_TICK := 0.5
const BURN_TRAIL_INTERVAL := 0.4
const BURN_TRAIL_LIFETIME := 1.5
const FREEZE_COOLDOWN := 1.0   # time after a freeze before the enemy can be frozen again
const CHILL_TINT := Color(0.7, 0.85, 1.0)
const FREEZE_TINT := Color(0.45, 0.65, 1.0)

var enemy: Enemy
var player_stats: PlayerStats  # who applied the burn (for Wildfire / Combustion values)

var burn_dps := 0.0
var burn_time := 0.0
var burn_trail := false
var slow := 0.0
var chill_time := 0.0
var freeze_time := 0.0

var _burn_tick := 0.0
var _trail_timer := 0.0
var _freeze_cooldown := 0.0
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


## Called by a bullet on hit. Applies the player's elements and returns the
## bonus damage from synergy cards (Pyromaniac / Shatter).
func on_bullet_hit(stats: PlayerStats, damage: float) -> float:
	var bonus := 0.0
	if is_burning():
		bonus += damage * stats.bonus_vs_burning
	if is_chilled():
		bonus += damage * stats.bonus_vs_chilled

	if stats.has_element(&"fire"):
		apply_burn(stats.burn_dps, stats.burn_duration, stats.burn_trail, stats)
	if stats.has_element(&"ice"):
		if stats.freeze_duration > 0.0 and chill_time > 0.0 and freeze_time <= 0.0 and _freeze_cooldown <= 0.0:
			freeze(stats.freeze_duration)
		apply_chill(stats.slow_amount, stats.slow_duration)
	return bonus


func apply_burn(dps: float, duration: float, trail: bool, source: PlayerStats) -> void:
	if dps <= 0.0 or duration <= 0.0:
		return
	burn_dps = maxf(burn_dps, dps)
	burn_time = maxf(burn_time, duration)
	burn_trail = burn_trail or trail
	player_stats = source
	flames.emitting = true


func apply_chill(amount: float, duration: float) -> void:
	if amount <= 0.0 or duration <= 0.0:
		return
	slow = maxf(slow, amount)
	chill_time = maxf(chill_time, duration)
	_update_visuals()


func freeze(duration: float) -> void:
	freeze_time = duration
	_update_visuals()


func reset() -> void:
	burn_dps = 0.0
	burn_time = 0.0
	burn_trail = false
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
	if _burn_tick >= BURN_TICK:
		_burn_tick -= BURN_TICK
		enemy.stats.health -= burn_dps * BURN_TICK
		if not enemy.is_active():
			return  # burned to death this tick

	if burn_trail and player_stats and enemy.velocity.length() > 1.0:
		_trail_timer += delta
		if _trail_timer >= BURN_TRAIL_INTERVAL:
			_trail_timer = 0.0
			var patch: GroundPatch = GROUND_PATCH.instantiate()
			patch.element = &"fire"
			patch.lifetime = BURN_TRAIL_LIFETIME
			patch.player_stats = player_stats
			ElementFx.spawn_ground(get_tree(), patch, enemy.global_position)

	if burn_time <= 0.0:
		burn_time = 0.0
		burn_dps = 0.0
		burn_trail = false
		_burn_tick = 0.0
		flames.emitting = false


func _on_enemy_died() -> void:
	if is_burning() and player_stats and player_stats.explosion_radius > 0.0:
		var explosion = FIRE_EXPLOSION.instantiate()
		explosion.radius = player_stats.explosion_radius
		explosion.damage = player_stats.get_total_damage()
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
