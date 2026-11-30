class_name enemyWeight
extends Resource

@export var scene: PackedScene
@export var min_difficulty: float = 0.0
@export var max_difficulty: float = 10.0
@export var spawn_weight: float = 1.0
@export var difficulty_cost: float = 1.0
## Difficulty range after min_difficulty over which the weight ramps up from 0 (0 = appears instantly)
@export var fade_in: float = 0.0
## Difficulty range before max_difficulty over which the weight ramps down to 0 (0 = disappears instantly)
@export var fade_out: float = 0.0


## Spawn weight at a given difficulty, including fade in / fade out.
func weight_at(difficulty: float) -> float:
	if difficulty < min_difficulty or difficulty > max_difficulty:
		return 0.0
	var factor := 1.0
	if fade_in > 0.0:
		factor = minf(factor, (difficulty - min_difficulty) / fade_in)
	if fade_out > 0.0:
		factor = minf(factor, (max_difficulty - difficulty) / fade_out)
	return spawn_weight * clampf(factor, 0.0, 1.0)
