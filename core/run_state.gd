## Everything that belongs to one run: seed, random streams, purse, owned
## gear and the bag. Screens receive it through setup(run_state), like
## constructor injection, instead of reaching for globals.
class_name RunState
extends RefCounted

var run_seed: int
var streams: RngStreams
var gold: int
var bag: Bag
## All gear the player owns this run, in the bag or not.
var owned: Array[GearInstance] = []


func _init(p_run_seed: int = 0, config: RunConfig = null) -> void:
	run_seed = p_run_seed
	streams = RngStreams.new(run_seed)
	if config == null:
		config = RunConfig.new()
	gold = config.starting_gold
	bag = Bag.new(config.bag_width, config.bag_height)


func add_gear(def: GearDef) -> GearInstance:
	var g := GearInstance.new(def)
	owned.append(g)
	return g


## Owned gear that is not currently packed in the bag.
func loose_gear() -> Array[GearInstance]:
	var result: Array[GearInstance] = []
	for g: GearInstance in owned:
		if not bag.contains(g):
			result.append(g)
	return result
