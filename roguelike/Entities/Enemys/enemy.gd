class_name Enemy
extends CharacterBody2D

signal died(enemy: Node2D)

const XP_GEM = preload("res://components/experience/xp_gem.tscn")
# Not preloaded: it pulls in Bullet/effect scenes that reference Enemy again (preload cycle)
const STATUS_EFFECTS_PATH := "res://components/status/status_effects.tscn"

var status: StatusEffects

@onready var navigation = $Navigation
@onready var hitbox: HitBox = $HitBox
@onready var stats: EnemyStats = $Stats
@onready var health_bar = $Healthbar

func _ready():
	add_to_group("enemies")
	status = load(STATUS_EFFECTS_PATH).instantiate()
	add_child(status)
	navigation.setup_avoidance($CollisionShape2D.shape)

	health_bar.init_health(stats.max_health)
	
	stats.health_changed.connect(func(_diff):
		health_bar.health = stats.health
		)
	
	stats.max_health_changed.connect(func(_diff):
		health_bar.max_value = stats.max_health
		health_bar.damage_bar.max_value = stats.max_health
	)
	
	hitbox.damage = stats.damage
	stats.health_depleted.connect(_on_death)

func _on_death() -> void:
	_drop_xp()
	died.emit(self)

func _drop_xp() -> void:
	if stats.xp_value <= 0:
		return
	var gem: XpGem = XP_GEM.instantiate()
	gem.value = stats.xp_value
	gem.position = global_position  # World root sits at the origin
	# Deferred: we're inside a physics callback (hurtbox area_entered)
	get_tree().current_scene.add_child.call_deferred(gem)

func _physics_process(_delta: float) -> void:
	move_to_player()
	move_and_slide()

# Movement
func move_to_player() -> void:
	var speed := stats.movement_speed * status.speed_multiplier()
	if speed <= 0.0:
		velocity = Vector2.ZERO  # frozen: don't get pushed around by avoidance
		return
	navigation.request_velocity(navigation.move_direction * speed, speed)
	velocity = navigation.safe_velocity

func reset_state() -> void:
	stats.health = stats.max_health
	status.reset()
	# reset anim state, velocity, current nav target, any timers here too
	velocity = Vector2.ZERO

## Alive and spawned (pooled enemies are hidden while inactive).
func is_active() -> bool:
	return visible and stats.health > 0.0
