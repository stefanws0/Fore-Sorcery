## Every tunable number for holes and shots, kept in data
## (content/core/hole_rules.tres). The defaults here are the baseline the
## golden replay tests use, so tuning the .tres never breaks those tests.
class_name HoleRules
extends Resource

@export_group("Layout")
@export var length_min: int = 300
@export var length_max: int = 450
@export var green_min: int = 20
@export var green_max: int = 30
@export var wind_min: int = -15
@export var wind_max: int = 15
## Percent chance that a hole has a water hazard.
@export var water_chance: int = 70
@export var water_min: int = 15
@export var water_max: int = 30
## Water never starts before this many paces from the tee...
@export var water_from: int = 120
## ...and always ends at least this far before the green.
@export var water_gap_before_green: int = 40
@export var rough_patches_min: int = 1
@export var rough_patches_max: int = 2
@export var rough_min: int = 20
@export var rough_max: int = 40
## Rough also lies this far behind the cup, for shots that run past.
@export var rough_behind_cup: int = 60

@export_group("Shots")
## Out of the rough, the next shot loses this percent of its distance.
@export var rough_penalty_percent: int = 25
@export var water_penalty_strokes: int = 1
## When a club would fly past the cup the golfer eases off and lands within
## this percent of the club's longest distance of the cup.
@export var ease_spread_percent: int = 10
## The golfer picks the ball up after this many strokes.
@export var max_strokes: int = 10
