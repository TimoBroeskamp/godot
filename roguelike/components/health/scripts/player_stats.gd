class_name PlayerStats
extends Stats
## Player-only stats: progression (XP/level) and stats that only the player uses.
## Level-up cards change these properties by name, same as the base Stats.

signal xp_changed(xp: float, needed: int)
signal leveled_up(new_level: int)
signal pickup_radius_changed(radius: float)

@export_group("Progression")
@export var base_xp: float = 5.0           ## XP needed for level 1 -> 2
@export var xp_growth: float = 1.3         ## how fast the requirement grows per level
@export var xp_gain: float = 1.0 : set = set_xp_gain                        ## XP multiplier (1.2 = +20%)
@export var pickup_radius: float = 60.0 : set = set_pickup_radius          ## gem magnet range in px

@export_group("Attack")
@export var damage_multiplier: float = 1.0 : set = set_damage_multiplier   ## % damage (1.2 = +20%), applied after flat damage
@export var pierce: int = 0 : set = set_pierce                            ## extra enemies a bullet passes through

var level := 1
var xp := 0.0


func xp_to_next() -> int:
	return roundi(base_xp * pow(level, xp_growth))


func add_xp(amount: float) -> void:
	xp += amount * xp_gain
	# Loop so one big pickup can grant several levels at once
	while xp >= xp_to_next():
		xp -= xp_to_next()
		level += 1
		leveled_up.emit(level)
	xp_changed.emit(xp, xp_to_next())


## Flat damage (Stats.damage) scaled by the % bonus.
func get_total_damage() -> float:
	return damage * damage_multiplier


func set_xp_gain(value: float) -> void:
	xp_gain = maxf(0.0, value)


func set_pickup_radius(value: float) -> void:
	pickup_radius = maxf(0.0, value)
	pickup_radius_changed.emit(pickup_radius)


func set_damage_multiplier(value: float) -> void:
	damage_multiplier = maxf(0.0, value)


func set_pierce(value) -> void:
	pierce = maxi(0, int(value))
