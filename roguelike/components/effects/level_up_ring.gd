extends Node2D
## Level-up effect: a golden ring expanding from the player plus a sparkle burst.
## Runs while the game is paused (process_mode = Always).

const DURATION := 0.45
const MAX_RADIUS := 90.0
const RING_WIDTH := 3.0
const COLOR := Color(1.0, 0.85, 0.3)

var radius := 0.0

@onready var sparkles: CPUParticles2D = $Sparkles


func _ready() -> void:
	sparkles.emitting = true
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "radius", MAX_RADIUS, DURATION) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, DURATION) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(queue_free)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, COLOR, RING_WIDTH)
	# thinner inner ring trailing behind for a bit of depth
	draw_arc(Vector2.ZERO, radius * 0.7, 0.0, TAU, 40, Color(COLOR, 0.5), 1.0)
