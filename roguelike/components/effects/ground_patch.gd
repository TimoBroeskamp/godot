class_name GroundPatch
extends Area2D
## Burning ground (Wildfire) or icy ground (Frost Trail). Applies its element to
## enemies standing on it (icy ground also damages them), then fades out.

const TICK := 0.5
const FADE_TIME := 0.4
const ICE_CHILL_DURATION := 0.6

var element: StringName = &"fire"
var lifetime := 1.5
var player_stats: PlayerStats

var _age := 0.0
var _tick := TICK - 0.1  # first check right after spawning

@onready var ground: Polygon2D = $Ground
@onready var particles: CPUParticles2D = $Particles


func _ready() -> void:
	ground.color = Color(ElementFx.color(element), 0.3)
	particles.color_ramp = ElementFx.ramp(element)
	particles.gravity = Vector2(0, -30) if element == &"fire" else Vector2.ZERO


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= lifetime:
		queue_free()
		return
	if lifetime - _age < FADE_TIME:
		modulate.a = (lifetime - _age) / FADE_TIME

	_tick += delta
	if _tick < TICK or player_stats == null:
		return
	_tick -= TICK
	for body in get_overlapping_bodies():
		var enemy := body as Enemy
		if enemy == null or not enemy.is_active():
			continue
		if element == &"fire":
			enemy.status.apply_burn(player_stats.get_burn_dps(), player_stats.burn_duration, false, player_stats)
		else:
			enemy.status.apply_chill(player_stats.slow_amount, ICE_CHILL_DURATION, player_stats)
			if player_stats.frost_ground_dps > 0.0:
				enemy.stats.health -= player_stats.get_elemental_damage(player_stats.frost_ground_dps) * TICK
