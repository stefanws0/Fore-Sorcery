## Everything that belongs to one run: seed, random streams, purse, owned
## gear and the bag. Screens receive it through setup(run_state), like
## constructor injection, instead of reaching for globals.
class_name RunState
extends RefCounted

var run_seed: int
var streams: RngStreams
var hole_rules: HoleRules
var hole_index: int = 0
var config: RunConfig
var rival: RivalDef
var rival_bag: Bag
var rival_gold: int = 0
## Results of finished holes: "won", "lost" or "halved".
var hole_results: Array[StringName] = []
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
	self.config = config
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


func set_rival(def: RivalDef, lookup: Callable) -> void:
	rival = def
	rival_bag = def.build_bag(lookup, config.bag_width, config.bag_height)
	rival_gold = def.starting_gold


func stake() -> int:
	return config.stakes[mini(hole_index, config.stakes.size() - 1)]


func holes_in_match() -> int:
	return config.stakes.size()


func is_match_over() -> bool:
	return hole_index >= holes_in_match() or gold <= 0 or rival_gold <= 0


## Plays the current hole against the rival with both bags firing. Pure:
## nothing in the run changes until commit_duel(). Same bags, same result.
func play_duel() -> Array[ShotEvent]:
	var duel := DuelSim.new(hole_rules)
	duel.stroke_tax = config.stroke_tax
	return duel.play(make_player(), make_rival(), hole(hole_index), rival, stake(), gold, rival_gold,
			streams.for_hole(&"rival_rule", hole_index))


## The hole after the rival's rule, as the duel will play it.
func duel_hole() -> Hole:
	return DuelSim.apply_rule(hole(hole_index), rival, streams.for_hole(&"rival_rule", hole_index))


func make_player() -> Golfer:
	var rng: RandomNumberGenerator = streams.for_hole(&"shots", hole_index)
	var g := Golfer.new(StatSheet.resolve(bag), rng)
	g.display_name = "You"
	g.actor = ShotEvent.PLAYER
	g.engine = TriggerEngine.new(bag, rng, ShotEvent.PLAYER)
	return g


func make_rival() -> Golfer:
	var rng: RandomNumberGenerator = streams.for_hole(&"rival_shots", hole_index)
	var g := Golfer.new(StatSheet.resolve(rival_bag), rng)
	g.display_name = rival.display_name
	g.actor = ShotEvent.RIVAL
	g.engine = TriggerEngine.new(rival_bag, rng, ShotEvent.RIVAL)
	return g


## Applies a finished duel to the run and moves to the next hole.
func commit_duel(events: Array[ShotEvent]) -> void:
	var last: ShotEvent = events[events.size() - 1]
	gold = last.player_gold
	rival_gold = last.rival_gold
	var result: StringName = &"halved"
	if last.gold_delta > 0:
		result = &"won" if last.actor == ShotEvent.PLAYER else &"lost"
	hole_results.append(result)
	hole_index += 1
