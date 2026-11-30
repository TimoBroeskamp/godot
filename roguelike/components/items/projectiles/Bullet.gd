extends Area2D

@export var speed :int = 400
var target_position: Vector2
var despawn_time :int = 2
var pierce := 0  ## how many extra enemies this bullet passes through; set by Gun
var _hits := 0

@onready var hitbox: HitBox = $HitBox


func _physics_process(delta: float) -> void:
	position += target_position * speed * delta


func _ready() -> void:
	hitbox.area_entered.connect(_on_hitbox_area_entered)
	await get_tree().create_timer(despawn_time).timeout
	queue_free()


func _on_hitbox_area_entered(area: Area2D) -> void:
	if not area is HurtBox:
		return
	_hits += 1
	if _hits > pierce:
		# Out of pierce: stop hitting anything else and despawn
		hitbox.set_deferred("monitorable", false)
		hitbox.set_deferred("monitoring", false)
		queue_free()
