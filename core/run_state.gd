## Everything that belongs to one run: seed, random streams, purse, owned
## gear and the bag. Screens receive it through setup(run_state), like
## constructor injection, instead of reaching for globals.
class_name RunState
extends RefCounted

var run_seed: int
var streams: RngStreams
var hole_rules: HoleRules
var hole_index: int = 0
var _holes: Dictionary[int, Hole] = {}
var gold: int
var bag: Bag
## All gear the player owns this run, in the bag or not.
var owned: Array[GearInstance] = []


func _init(p_run_seed: int = 0, config: RunConfig = null, p_hole_rules: HoleRules = null) -> void:
	run_seed = p_run_seed
	streams = RngStreams.new(run_seed)
	hole_rules = p_hole_rules if p_hole_rules != null else HoleRules.new()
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


## The hole at `index`, generated from the layout stream on first use and
## then kept, so it never changes during the run.
func hole(index: int) -> Hole:
	if not _holes.has(index):
		_holes[index] = Hole.generate(streams.for_hole(&"layout", index), hole_rules)
	return _holes[index]


## Plays the current hole with the bag as it is now. Same bag, same result.
func play_current_hole() -> Array[ShotEvent]:
	var sim := HoleSim.new(streams.for_hole(&"shots", hole_index), hole_rules)
	return sim.play(StatSheet.resolve(bag), hole(hole_index))
