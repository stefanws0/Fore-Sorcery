## Tunable run numbers kept in data (content/core/run_config.tres), so the
## week 4 tuning never needs a code change. Like Symfony parameters in
## config/services.yaml.
class_name RunConfig
extends Resource

@export var bag_width: int = 5
@export var bag_height: int = 4
@export var starting_gold: int = 30
## Gear ids the player owns at the start of a run.
@export var starting_gear: Array[StringName] = []
