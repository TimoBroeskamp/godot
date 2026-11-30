class_name Experience
extends Node
## Tracks the player's XP and level. Lives on the Player as the "Experience" node.

signal xp_changed(xp: int, needed: int)
signal leveled_up(new_level: int)

@export var base_xp: float = 5.0   ## XP needed for level 1 -> 2
@export var growth: float = 1.3    ## how fast the requirement grows per level

var level := 1
var xp := 0


func xp_to_next() -> int:
	return roundi(base_xp * pow(level, growth))


func add_xp(amount: int) -> void:
	xp += amount
	# Loop so one big pickup can grant several levels at once
	while xp >= xp_to_next():
		xp -= xp_to_next()
		level += 1
		leveled_up.emit(level)
	xp_changed.emit(xp, xp_to_next())
