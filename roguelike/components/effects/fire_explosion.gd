extends Node2D
## Combustion: a burning enemy died. Damages and ignites enemies in `radius`.

var radius := 60.0
var damage := 0.0
var player_stats: PlayerStats

@onready var burst: CPUParticles2D = $Burst


func _ready() -> void:
	burst.color_ramp = ElementFx.ramp(&"fire")
	burst.initial_velocity_min = radius * 1.6
	burst.initial_velocity_max = radius * 2.4
	burst.finished.connect(queue_free)
	burst.emitting = true
	for enemy in ElementFx.enemies_near(get_tree(), global_position, radius):
		enemy.stats.health -= damage
		if player_stats and enemy.is_active():
			enemy.status.apply_burn(player_stats.get_burn_dps(), player_stats.burn_duration, false, player_stats)
