class_name StatUpgrade
extends Resource
## A level-up card that changes one property of the player's Stats.
## Create new cards as .tres files in components/upgrades/cards/.

enum Mode { ADD, MULTIPLY }
enum Rarity { COMMON, RARE, EPIC }

## How often each rarity is offered, multiplied with `weight`.
const RARITY_WEIGHTS := { Rarity.COMMON: 1.0, Rarity.RARE: 0.4, Rarity.EPIC: 0.15 }
const RARITY_NAMES := { Rarity.COMMON: "Common", Rarity.RARE: "Rare", Rarity.EPIC: "Epic" }
const RARITY_COLORS := {
	Rarity.COMMON: Color(0.75, 0.75, 0.75),
	Rarity.RARE: Color(0.3, 0.6, 1.0),
	Rarity.EPIC: Color(0.75, 0.4, 1.0),
}

@export var title: String = ""
@export_multiline var description: String = ""
@export var icon: Texture2D
@export var stat: StringName = &"max_health"  ## property name on Stats / PlayerStats
@export var amount: float = 1.0               ## ADD: +amount, MULTIPLY: x amount (1.2 = +20%)
@export var mode: Mode = Mode.ADD
@export var weight: float = 1.0               ## relative chance to be offered (before rarity)
@export var rarity: Rarity = Rarity.COMMON
@export var requires_element: bool = false   ## only offered once the player has an element


## Whether this card may be offered right now. Overridden by ElementUpgrade.
func is_available(stats: PlayerStats) -> bool:
	return not requires_element or not stats.elements.is_empty()


## Chance to be offered, including rarity.
func get_weight() -> float:
	return weight * RARITY_WEIGHTS[rarity]


func apply(stats: Stats) -> void:
	var old_value: float = stats.get(stat)
	var new_value := old_value + amount if mode == Mode.ADD else old_value * amount
	stats.set(stat, new_value)
	if stat == &"max_health":
		# Also heal by the max HP gained, so the new HP isn't empty
		stats.health += stats.max_health - old_value
