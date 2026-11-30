class_name ElementFx
extends RefCounted
## Shared helpers for elemental visuals and effects: colors, particle setup,
## spawning effects into the world and finding nearby enemies.

const COLORS := {
	&"fire": Color(1.0, 0.55, 0.15),
	&"ice": Color(0.55, 0.85, 1.0),
	&"electro": Color(1.0, 0.95, 0.3),
}


static func color(element: StringName) -> Color:
	return COLORS.get(element, Color.WHITE)


## Color over lifetime for particles of an element (fades out at the end).
static func ramp(element: StringName) -> Gradient:
	var gradient := Gradient.new()
	match element:
		&"fire":
			gradient.colors = PackedColorArray([Color(1, 0.95, 0.6), Color(1, 0.5, 0.1), Color(0.6, 0.1, 0.05, 0)])
		&"ice":
			gradient.colors = PackedColorArray([Color(1, 1, 1), Color(0.6, 0.85, 1, 0.9), Color(0.4, 0.7, 1, 0)])
		&"electro":
			gradient.colors = PackedColorArray([Color(1, 1, 1), Color(1, 0.95, 0.3), Color(1, 0.85, 0.1, 0)])
		_:
			gradient.colors = PackedColorArray([Color(1, 1, 1), Color(1, 1, 0.8, 0.8), Color(1, 1, 1, 0)])
	gradient.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	return gradient


## Shapes a bullet's trail particles for an element.
static func configure_trail(particles: CPUParticles2D, element: StringName) -> void:
	particles.color_ramp = ramp(element)
	match element:
		&"fire":   # embers rising off the bullet
			particles.lifetime = 0.35
			particles.direction = Vector2.UP
			particles.spread = 30.0
			particles.gravity = Vector2(0, -60)
			particles.initial_velocity_min = 5.0
			particles.initial_velocity_max = 20.0
		&"ice":    # slow sparkles hanging in the air
			particles.lifetime = 0.6
			particles.spread = 180.0
			particles.gravity = Vector2.ZERO
			particles.initial_velocity_min = 2.0
			particles.initial_velocity_max = 8.0
		&"electro":  # short fast crackles
			particles.lifetime = 0.15
			particles.spread = 180.0
			particles.gravity = Vector2.ZERO
			particles.initial_velocity_min = 30.0
			particles.initial_velocity_max = 60.0


## Adds a one-off effect (spark, explosion, arc) to the world. Deferred so it's
## safe to call from physics callbacks.
static func spawn_effect(tree: SceneTree, effect: Node2D, pos: Vector2) -> void:
	effect.position = pos  # World root sits at the origin
	tree.current_scene.add_child.call_deferred(effect)


## Adds a ground effect so it draws above the floor tiles but below enemies.
## Call it from _physics_process, not from a physics callback.
static func spawn_ground(tree: SceneTree, effect: Node2D, pos: Vector2) -> void:
	var parent: Node = tree.current_scene.get_node_or_null("TileMapLayerBackground")
	if parent == null:
		parent = tree.current_scene
	parent.add_child(effect)
	effect.global_position = pos


static func enemies_near(tree: SceneTree, pos: Vector2, radius: float, exclude: Array = []) -> Array[Enemy]:
	var result: Array[Enemy] = []
	for node in tree.get_nodes_in_group("enemies"):
		var enemy := node as Enemy
		if enemy and enemy.is_active() and not enemy in exclude \
				and enemy.global_position.distance_to(pos) <= radius:
			result.append(enemy)
	return result


static func nearest_enemy(tree: SceneTree, pos: Vector2, radius: float, exclude: Array = []) -> Enemy:
	var best: Enemy = null
	var best_distance := radius
	for enemy in enemies_near(tree, pos, radius, exclude):
		var distance := enemy.global_position.distance_to(pos)
		if distance <= best_distance:
			best = enemy
			best_distance = distance
	return best
