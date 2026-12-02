extends Area2D

const HIT_SPARK := preload("res://components/effects/hit_spark.tscn")
const GROUND_PATCH := preload("res://components/effects/ground_patch.tscn")
const FROST_TRAIL_SPACING := 24.0
const FROST_TRAIL_LIFETIME := 2.0
const SHARD_SPEED := 300
const SHARD_SCALE := 0.6

@export var speed :int = 400
var target_position: Vector2
var despawn_time: float = 2.0
var pierce := 0  ## how many extra enemies this bullet passes through; set by Gun
var player_stats: PlayerStats  ## set by Gun: element + bonus damage values
var is_shard := false  ## Ice Shards: short-range, no frost trail
var _hits := 0
var _element: StringName = &""
var _frost_distance := 0.0

@onready var hitbox: HitBox = $HitBox
@onready var trail: CPUParticles2D = $Trail
@onready var sprite: Sprite2D = $Sprite2D


func _physics_process(delta: float) -> void:
	var step := target_position * speed * delta
	position += step
	if not is_shard and player_stats and player_stats.frost_trail and player_stats.has_element(&"ice"):
		_frost_distance += step.length()
		if _frost_distance >= FROST_TRAIL_SPACING:
			_frost_distance = 0.0
			var patch: GroundPatch = GROUND_PATCH.instantiate()
			patch.element = &"ice"
			patch.lifetime = FROST_TRAIL_LIFETIME
			patch.scale = Vector2.ONE * player_stats.frost_patch_scale
			patch.player_stats = player_stats
			ElementFx.spawn_ground(get_tree(), patch, global_position)


func _ready() -> void:
	hitbox.area_entered.connect(_on_hitbox_area_entered)
	if player_stats:
		_element = player_stats.primary_element()
	if is_shard:
		speed = SHARD_SPEED
		var bonus := player_stats.shard_range_bonus if player_stats else 0.0
		despawn_time = (PlayerStats.SHARD_BASE_RANGE + bonus) / SHARD_SPEED
		scale = Vector2.ONE * SHARD_SCALE
		_element = &"ice"
	if _element != &"":
		ElementFx.configure_trail(trail, _element)
		trail.emitting = true
		sprite.modulate = ElementFx.color(_element).lightened(0.3)
	await get_tree().create_timer(despawn_time).timeout
	queue_free()


func _on_hitbox_area_entered(area: Area2D) -> void:
	if not area is HurtBox:
		return
	var enemy := area.get_parent() as Enemy
	if enemy and player_stats:
		var bonus := enemy.status.on_bullet_hit(player_stats, hitbox.damage)
		if bonus > 0.0:
			enemy.stats.health -= bonus
		if player_stats.has_element(&"electro") and player_stats.chain_count > 0:
			LightningArc.chain(get_tree(), enemy, player_stats, hitbox.damage)

	var spark = HIT_SPARK.instantiate()
	spark.element = _element
	ElementFx.spawn_effect(get_tree(), spark, global_position)

	_hits += 1
	if _hits > pierce:
		# Out of pierce: stop hitting anything else and despawn
		hitbox.set_deferred("monitorable", false)
		hitbox.set_deferred("monitoring", false)
		queue_free()
