extends CanvasLayer
## Shows the BuildPanel while the "show_build" action (Tab) is held.
## The game keeps running; hidden while anything pauses the game.

const REFRESH_INTERVAL := 0.25  ## seconds between updates while open (HP changes)

@onready var panel: BuildPanel = %BuildPanel

var _stats: PlayerStats
var _refresh_timer := 0.0


func _ready() -> void:
	hide()
	var player = get_tree().get_first_node_in_group("player")
	if player:
		_stats = player.get_node("Stats")


func _process(delta: float) -> void:
	var want := Input.is_action_pressed("show_build") and not get_tree().paused
	if want and not visible:
		_refresh_timer = 0.0
	visible = want
	if not visible:
		return
	_refresh_timer -= delta
	if _refresh_timer <= 0.0:
		_refresh_timer = REFRESH_INTERVAL
		panel.refresh(_stats)
