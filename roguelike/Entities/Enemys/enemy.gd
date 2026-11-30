class_name Enemy
extends CharacterBody2D

signal died(enemy: Node2D)

const XP_GEM = preload("res://components/experience/xp_gem.tscn")

@export var xp_value: int = 1

@onready var navigation = $Navigation
@onready var hitbox: HitBox = $HitBox
@onready var stats: Stats = $Stats
@onready var health_bar = $Healthbar

func _ready():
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
	if xp_value <= 0:
		return
	var gem: XpGem = XP_GEM.instantiate()
	gem.value = xp_value
	gem.position = global_position  # World root sits at the origin
	# Deferred: we're inside a physics callback (hurtbox area_entered)
	get_tree().current_scene.add_child.call_deferred(gem)

func _physics_process(_delta: float) -> void:
	move_to_player()
	move_and_slide()

# Movement
func move_to_player() -> void:
	velocity = navigation.move_direction * stats.movement_speed

func reset_state() -> void:
	stats.health = stats.max_health
	# reset anim state, velocity, current nav target, any timers here too
	velocity = Vector2.ZERO
