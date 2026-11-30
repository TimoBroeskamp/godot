extends CPUParticles2D
## One-shot burst where a bullet hits. Colored by the bullet's element.

var element: StringName = &""


func _ready() -> void:
	color_ramp = ElementFx.ramp(element)
	finished.connect(queue_free)
	emitting = true
