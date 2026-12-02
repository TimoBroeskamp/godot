class_name LightningArc
extends Line2D
## A short jagged lightning line that fades out. `chain()` runs the electro jump logic.

const LIFETIME := 0.15
const JITTER := 6.0
const SPRITE_OFFSET := Vector2(0, -8)  # aim at the body, not the feet
const STRIKE_HEIGHT := 160.0           # Thunderstrike bolt starts this far above the enemy
const STRIKE_WIDTH := 5.0
const STRIKE_LIFETIME := 0.3
const STRIKE_JITTER := 10.0
const HIT_SPARK_PATH := "res://components/effects/hit_spark.tscn"

var line_width := 2.0
var lifetime := LIFETIME
var jitter := JITTER


static func chain(tree: SceneTree, from: Enemy, stats: PlayerStats, damage: float) -> void:
	var hit: Array = [from]
	var origin := from
	# Part of the bullet hit, plus flat elemental damage (scaled by % damage)
	var chain_damage := damage * stats.chain_damage_ratio + stats.elemental_damage * stats.damage_multiplier
	for i in stats.chain_count:
		var target := ElementFx.nearest_enemy(tree, origin.global_position, stats.chain_range, hit)
		if target == null:
			break
		var arc := LightningArc.new()
		arc.setup(origin.global_position + SPRITE_OFFSET, target.global_position + SPRITE_OFFSET)
		ElementFx.spawn_effect(tree, arc, Vector2.ZERO)
		target.stats.health -= chain_damage
		hit.append(target)
		if stats.chain_bounce:
			origin = target  # Overcharge: jump on from the last target


## Thunderstrike: a big bolt from above, high flat elemental damage.
static func strike(tree: SceneTree, target: Enemy, stats: PlayerStats) -> void:
	var hit_pos := target.global_position + SPRITE_OFFSET
	var arc := LightningArc.new()
	arc.line_width = STRIKE_WIDTH
	arc.lifetime = STRIKE_LIFETIME
	arc.jitter = STRIKE_JITTER
	arc.setup(hit_pos + Vector2(randf_range(-20, 20), -STRIKE_HEIGHT), hit_pos)
	ElementFx.spawn_effect(tree, arc, Vector2.ZERO)
	var spark = load(HIT_SPARK_PATH).instantiate()
	spark.element = &"electro"
	spark.amount = 32
	ElementFx.spawn_effect(tree, spark, hit_pos)
	target.stats.health -= stats.get_elemental_damage(stats.thunder_damage)


func setup(from: Vector2, to: Vector2) -> void:
	var segments := maxi(3, int(from.distance_to(to) / 12.0))
	var normal := (to - from).orthogonal().normalized()
	var new_points := PackedVector2Array()
	for i in segments + 1:
		var point := from.lerp(to, float(i) / segments)
		if i > 0 and i < segments:
			point += normal * randf_range(-jitter, jitter)
		new_points.append(point)
	points = new_points


func _ready() -> void:
	width = line_width
	default_color = Color(1, 0.97, 0.6)
	z_index = 2
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, lifetime)
	tween.tween_callback(queue_free)
