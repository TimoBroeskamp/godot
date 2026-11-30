class_name LightningArc
extends Line2D
## A short jagged lightning line that fades out. `chain()` runs the electro jump logic.

const LIFETIME := 0.15
const JITTER := 6.0
const SPRITE_OFFSET := Vector2(0, -8)  # aim at the body, not the feet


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


func setup(from: Vector2, to: Vector2) -> void:
	var segments := maxi(3, int(from.distance_to(to) / 12.0))
	var normal := (to - from).orthogonal().normalized()
	var new_points := PackedVector2Array()
	for i in segments + 1:
		var point := from.lerp(to, float(i) / segments)
		if i > 0 and i < segments:
			point += normal * randf_range(-JITTER, JITTER)
		new_points.append(point)
	points = new_points


func _ready() -> void:
	width = 2.0
	default_color = Color(1, 0.97, 0.6)
	z_index = 2
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, LIFETIME)
	tween.tween_callback(queue_free)
