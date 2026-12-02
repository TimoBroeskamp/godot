extends CanvasLayer
## On level-up: pauses the game and offers CHOICES random cards from card_pool.

const CARD_SCENE := preload("res://UI/upgrade_card.tscn")
const LEVEL_UP_RING := preload("res://components/effects/level_up_ring.tscn")
const RING_DELAY := 0.4  ## seconds the ring plays (game frozen) before the cards show
const PLAYER_CENTER := Vector2(0, -20)
const CHOICES := 3

@export var card_pool: Array[StatUpgrade] = []

@onready var card_row: HBoxContainer = %CardRow

var _stats: PlayerStats
var _player: Node2D
var _pending_levels := 0
var _opening := false


func _ready() -> void:
	hide()
	var player = get_tree().get_first_node_in_group("player")
	if player:
		_player = player
		_stats = player.get_node("Stats")
		_stats.leveled_up.connect(_on_leveled_up)


func _on_leveled_up(_new_level: int) -> void:
	_pending_levels += 1
	if visible or _opening:
		return
	# Freeze the game, play the ring around the player, then show the cards
	_opening = true
	get_tree().paused = true
	var ring = LEVEL_UP_RING.instantiate()
	ElementFx.spawn_effect(get_tree(), ring, _player.global_position + PLAYER_CENTER)
	await get_tree().create_timer(RING_DELAY).timeout  # this timer also runs while paused
	_opening = false
	_show_choices()


func _show_choices() -> void:
	get_tree().paused = true
	for old_card in card_row.get_children():
		card_row.remove_child(old_card)
		old_card.queue_free()
	for upgrade in _pick_cards(CHOICES):
		var card = CARD_SCENE.instantiate()
		card_row.add_child(card)
		card.setup(upgrade, _stats)
		card.pressed.connect(_on_card_chosen.bind(upgrade))
	show()
	if card_row.get_child_count() > 0:
		card_row.get_child(0).grab_focus()


func _on_card_chosen(upgrade: StatUpgrade) -> void:
	_stats.picked_cards.append(upgrade)
	upgrade.apply(_stats)
	_pending_levels -= 1
	if _pending_levels > 0:
		_show_choices()  # several levels gained at once: one pick per level
	else:
		hide()
		get_tree().paused = false


## Weighted random pick of `count` different cards.
func _pick_cards(count: int) -> Array[StatUpgrade]:
	var pool: Array[StatUpgrade] = []
	for upgrade in card_pool:
		if upgrade.is_available(_stats):
			pool.append(upgrade)
	var picked: Array[StatUpgrade] = []
	while picked.size() < count and not pool.is_empty():
		var total_weight := 0.0
		for upgrade in pool:
			total_weight += upgrade.get_weight()
		var roll := randf() * total_weight
		var chosen: StatUpgrade = pool[-1]
		for upgrade in pool:
			roll -= upgrade.get_weight()
			if roll <= 0.0:
				chosen = upgrade
				break
		picked.append(chosen)
		pool.erase(chosen)
	return picked
