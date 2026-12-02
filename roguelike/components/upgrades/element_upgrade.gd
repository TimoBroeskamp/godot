class_name ElementUpgrade
extends StatUpgrade
## Element card (Fire / Ice / Electro). Tier 1 picks the element, tier 2+ upgrade it,
## tier 0 is a synergy card (one-time) or an augment (`repeatable`). Adds every entry of `changes` to PlayerStats.

@export var element: StringName = &"fire"
@export var tier: int = 1                ## 1-3 = element tier, 0 = synergy card (offered once)
@export var requires_tier: int = 1       ## synergy cards: element tier needed before it is offered
@export var changes: Dictionary = {}     ## PlayerStats property -> amount to add (bools are set)
@export var repeatable: bool = false     ## augment: can be picked again and again (tier 0 only)
@export var max_picks: int = 0           ## repeatable cards: pick limit (0 = unlimited)


func is_available(stats: PlayerStats) -> bool:
	if repeatable:
		if max_picks > 0 and times_taken(stats) >= max_picks:
			return false
	elif resource_path in stats.taken_upgrades:
		return false
	var current := stats.element_level(element)
	if tier == 0:
		return current >= requires_tier
	if tier == 1:
		return current == 0 and stats.can_add_element()
	return current == tier - 1


## How often this card was picked this run.
func times_taken(stats: PlayerStats) -> int:
	return stats.taken_upgrades.count(resource_path)


func apply(stats: Stats) -> void:
	var player_stats := stats as PlayerStats
	if tier > 0:
		player_stats.elements[element] = tier
	for key in changes:
		var old_value = player_stats.get(key)
		if old_value is bool:
			player_stats.set(key, bool(changes[key]))
		elif old_value is int:
			player_stats.set(key, old_value + int(changes[key]))
		else:
			player_stats.set(key, old_value + float(changes[key]))
	player_stats.taken_upgrades.append(resource_path)
