class_name PlayerStats
extends Stats
## Player-only stats: progression (XP/level) and stats that only the player uses.
## Level-up cards change these properties by name, same as the base Stats.

signal xp_changed(xp: float, needed: int)
signal leveled_up(new_level: int)
signal pickup_radius_changed(radius: float)

@export_group("Progression")
@export var base_xp: float = 3.0           ## XP needed for level 1 -> 2
@export var xp_growth: float = 1.3         ## how fast the requirement grows per level
@export var xp_gain: float = 1.0 : set = set_xp_gain                        ## XP multiplier (1.2 = +20%)
@export var pickup_radius: float = 60.0 : set = set_pickup_radius          ## gem magnet range in px

@export_group("Attack")
@export var damage_multiplier: float = 1.0 : set = set_damage_multiplier   ## % damage (1.2 = +20%) for bullets AND elemental damage
@export var pierce: int = 0 : set = set_pierce                            ## extra enemies a bullet passes through

@export_group("Element")
@export var element_slots: int = 1           ## how many different elements can be picked (combos later)
@export var elemental_damage: float = 0.0    ## flat bonus added to every elemental damage (burn/s, icy ground/s, each jump, explosions)
@export var burn_dps: float = 0.0
@export var burn_duration: float = 0.0
@export var burn_tick_rate: float = 1.0     ## 1.3 = burn ticks 30% faster (more damage)
@export var burn_max_stacks: int = 1         ## bullet hits stack burn up to this many times
@export var burn_trail: bool = false         ## burning enemies leave burning ground
@export var explosion_radius: float = 0.0    ## burning enemies explode on death (0 = off)
@export var explosion_damage: float = 0.0    ## base damage of that explosion (elemental)
@export var slow_amount: float = 0.0         ## 0.3 = 30% slower
@export var slow_duration: float = 0.0
@export var frost_trail: bool = false        ## bullets leave icy ground
@export var frost_ground_dps: float = 0.0    ## damage per second to enemies standing on icy ground
@export var frost_patch_scale: float = 1.0   ## size of icy ground (1.3 = +30%)
@export var freeze_duration: float = 0.0     ## hitting a chilled enemy freezes it (0 = off)
@export var shard_count: int = 0             ## chilled enemies burst into this many ice shards on death
@export var shard_damage_ratio: float = 0.0  ## shard damage relative to a normal bullet
@export var shard_range_bonus: float = 0.0   ## extra px ice shards fly
@export var shatter_bonus: float = 0.0       ## hitting a frozen enemy breaks the ice: +X damage, splashes nearby
@export var chain_count: int = 0             ## electro: extra enemies a hit jumps to
@export var chain_damage_ratio: float = 0.0
@export var chain_range: float = 0.0
@export var chain_bounce: bool = false       ## jumps go target -> target instead of all from the first
@export var thunder_damage: float = 0.0      ## electro: every THUNDER_HITS-th hit on an enemy calls a bolt (0 = off)
@export var bonus_vs_burning: float = 0.0    ## 0.5 = +50% damage vs burning enemies

const THUNDER_HITS := 5
const SHARD_BASE_RANGE := 105.0  ## px an ice shard flies before Long Shards

var level := 1
var xp := 0.0
var elements: Dictionary = {}                ## StringName element -> tier
var picked_cards: Array[StatUpgrade] = []    ## every card picked this run, in order (build overview)
var taken_upgrades: Array[String] = []       ## resource paths of one-time cards already picked


func element_level(element: StringName) -> int:
	return elements.get(element, 0)


func has_element(element: StringName) -> bool:
	return element_level(element) > 0


func can_add_element() -> bool:
	return elements.size() < element_slots


## The first element picked (used for bullet visuals), or &"" if none.
func primary_element() -> StringName:
	return elements.keys()[0] if not elements.is_empty() else &""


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


## Bullet damage: flat damage (Stats.damage, +1 cards) scaled by % damage.
func get_total_damage() -> float:
	return damage * damage_multiplier


## Elemental damage: the effect's own base value plus flat elemental damage,
## scaled by % damage. Used for burn, icy ground, lightning jumps, explosions.
func get_elemental_damage(base: float) -> float:
	return (base + elemental_damage) * damage_multiplier


## Burn damage per second, including elemental bonuses.
func get_burn_dps() -> float:
	return get_elemental_damage(burn_dps) if burn_dps > 0.0 else 0.0


func set_xp_gain(value: float) -> void:
	xp_gain = maxf(0.0, value)


func set_pickup_radius(value: float) -> void:
	pickup_radius = maxf(0.0, value)
	pickup_radius_changed.emit(pickup_radius)


func set_damage_multiplier(value: float) -> void:
	damage_multiplier = maxf(0.0, value)


func set_pierce(value) -> void:
	pierce = maxi(0, int(value))
