class_name StatUpgrade
extends Resource
## A level-up card that changes one property of the player's Stats.
## Create new cards as .tres files in components/upgrades/cards/.

enum Mode { ADD, MULTIPLY }

@export var title: String = ""
@export_multiline var description: String = ""
@export var icon: Texture2D
@export var stat: StringName = &"max_health"  ## property name on Stats / PlayerStats
@export var amount: float = 1.0               ## ADD: +amount, MULTIPLY: x amount (1.2 = +20%)
@export var mode: Mode = Mode.ADD
@export var weight: float = 1.0               ## relative chance to be offered


## Whether this card may be offered right now. Overridden by ElementUpgrade.
func is_available(_stats: PlayerStats) -> bool:
	return true


func apply(stats: Stats) -> void:
	var old_value: float = stats.get(stat)
	var new_value := old_value + amount if mode == Mode.ADD else old_value * amount
	stats.set(stat, new_value)
	if stat == &"max_health":
		# Also heal by the max HP gained, so the new HP isn't empty
		stats.health += stats.max_health - old_value
