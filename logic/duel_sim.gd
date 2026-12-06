## You against a rival on one hole, shot by shot, both bags firing.
##
## Golf order: whoever is farther from the cup plays next. Every stroke costs
## the golfer `stroke_tax` gold into the pot, so purses drain like health bars
## as the hole goes on. Fewer strokes wins the pot plus the stake from the
## other purse; a tie splits the pot.
class_name DuelSim
extends RefCounted

var rules: HoleRules
var stroke_tax: int = 1

var player_gold: int = 0
var rival_gold: int = 0
var pot: int = 0
## The hole as actually played, after the rival's rule (the flood).
var played_hole: Hole
var _events: Array[ShotEvent] = []


func _init(p_rules: HoleRules = null) -> void:
	rules = p_rules if p_rules != null else HoleRules.new()


## Plays the whole hole. `hole` is not changed: the rival's rule (the flood)
## works on a copy, kept in `played_hole`.
func play(player: Golfer, rival: Golfer, hole: Hole, rival_def: RivalDef, stake: int,
		p_player_gold: int, p_rival_gold: int, rival_rng: RandomNumberGenerator) -> Array[ShotEvent]:
	_events = []
	player_gold = p_player_gold
	rival_gold = p_rival_gold
	pot = 0
	played_hole = DuelSim.apply_rule(hole, rival_def, rival_rng)
	if played_hole != hole:
		var flood := _new(ShotEvent.Kind.FLOOD, ShotEvent.RIVAL)
		flood.text = "%s: %s" % [rival_def.display_name, rival_def.rule_text]
		_events.append(flood)
	var sim := HoleSim.new(null, rules)
	for g: Golfer in [player, rival]:
		g.start(played_hole)
		if g.engine != null:
			_add_triggers(g, g.engine.start_hole())
			_settle(g, player, rival)
	while not (player.done and rival.done):
		var g: Golfer = _next(player, rival)
		var other: Golfer = rival if g == player else player
		sim.rng = g.rng
		var before: int = g.strokes
		var step: Array[ShotEvent] = sim.step(g, played_hole)
		for e: ShotEvent in step:
			_stamp(e)
			_events.append(e)
			if (e.kind == ShotEvent.Kind.SHOT or e.kind == ShotEvent.Kind.WATER) and not e.on_line and other.engine != null:
				# the other golfer's bag may punish a miss (the hex doll)
				_add_triggers(other, other.engine.fire(&"rival_miss", null))
				_settle(other, player, rival)
		_tax(g, g.strokes - before)
		_settle(g, player, rival)
	_finish(player, rival, stake)
	return _events


## The hole as the rival's rule leaves it. The bog witch floods the longest
## stretch of fairway between 120 paces and the green.
static func apply_rule(hole: Hole, rival_def: RivalDef, rng: RandomNumberGenerator) -> Hole:
	if rival_def == null or rival_def.rule != &"flood":
		return hole
	var candidates: Array[Dictionary] = []
	for s: Dictionary in hole.segments:
		var start: int = s["start"]
		var end: int = s["end"]
		if s["zone"] == Hole.FAIRWAY and end - start >= 30 and end > 120 and start < hole.length - hole.green_length - 30:
			candidates.append(s)
	if candidates.is_empty():
		return hole
	var pick: Dictionary = candidates[rng.randi_range(0, candidates.size() - 1)]
	var copy := Hole.new()
	copy.length = hole.length
	copy.wind = hole.wind
	copy.green_length = hole.green_length
	copy.rough_behind_cup = hole.rough_behind_cup
	var flood_len: int = mini(30, int(pick["end"]) - int(pick["start"]))
	var lo: int = maxi(int(pick["start"]), 120)
	var hi: int = mini(int(pick["end"]) - flood_len, hole.length - hole.green_length - 30)
	var at: int = rng.randi_range(lo, maxi(lo, hi))
	for s: Dictionary in hole.segments:
		var start: int = s["start"]
		var end: int = s["end"]
		if s != pick:
			copy.segments.append(s.duplicate())
			continue
		if at > start:
			copy.segments.append({ "start": start, "end": at, "zone": Hole.FAIRWAY })
		copy.segments.append({ "start": at, "end": at + flood_len, "zone": Hole.WATER })
		if at + flood_len < end:
			copy.segments.append({ "start": at + flood_len, "end": end, "zone": Hole.FAIRWAY })
	return copy


func _add_triggers(g: Golfer, r: TriggerEngine.Result) -> void:
	var fired: Array[ShotEvent] = []
	g.take_result(r, fired)
	for t: ShotEvent in fired:
		_stamp(t)
		_events.append(t)


func _next(player: Golfer, rival: Golfer) -> Golfer:
	if player.done:
		return rival
	if rival.done:
		return player
	# farther from the cup plays first; on the tee, the player goes first
	return rival if absi(rival.remaining) > absi(player.remaining) else player


func _tax(g: Golfer, strokes: int) -> void:
	if strokes <= 0:
		return
	var paid: int = 0
	for _i: int in range(strokes):
		if g.actor == ShotEvent.PLAYER and player_gold > 0:
			player_gold -= stroke_tax
			paid += stroke_tax
		elif g.actor == ShotEvent.RIVAL and rival_gold > 0:
			rival_gold -= stroke_tax
			paid += stroke_tax
	pot += paid
	if paid > 0:
		var e := _new(ShotEvent.Kind.GOLD, g.actor)
		e.gold_delta = -paid
		e.text = "%s %d into the pot." % ["You pay" if g.actor == ShotEvent.PLAYER else g.display_name + " pays", paid]
		_events.append(e)


## Moves gold won or stolen by triggers into the purses.
func _settle(g: Golfer, player: Golfer, rival: Golfer) -> void:
	if g.gold_gain == 0 and g.steal == 0:
		return
	var gain: int = g.gold_gain
	var stolen: int = 0
	if g.actor == ShotEvent.PLAYER:
		stolen = mini(g.steal, rival_gold)
		player_gold += gain + stolen
		rival_gold -= stolen
	else:
		stolen = mini(g.steal, player_gold)
		rival_gold += gain + stolen
		player_gold -= stolen
	g.gold_gain = 0
	g.steal = 0
	var e := _new(ShotEvent.Kind.GOLD, g.actor)
	e.gold_delta = gain + stolen
	e.text = "%s %d gold%s." % ["You win" if g.actor == ShotEvent.PLAYER else g.display_name + " wins", gain + stolen, "" if stolen == 0 else " (%d stolen)" % stolen]
	_events.append(e)


func _finish(player: Golfer, rival: Golfer, stake: int) -> void:
	var e := _new(ShotEvent.Kind.RESULT, ShotEvent.PLAYER)
	if player.strokes < rival.strokes:
		var take: int = mini(stake, rival_gold)
		rival_gold -= take
		player_gold += pot + take
		e.actor = ShotEvent.PLAYER
		e.text = "You win the hole %d to %d: the pot (%d) and the stake (%d)." % [player.strokes, rival.strokes, pot, take]
		e.gold_delta = pot + take
	elif rival.strokes < player.strokes:
		var take: int = mini(stake, player_gold)
		player_gold -= take
		rival_gold += pot + take
		e.actor = ShotEvent.RIVAL
		e.text = "%s wins the hole %d to %d: the pot (%d) and the stake (%d)." % [rival.display_name, rival.strokes, player.strokes, pot, take]
		e.gold_delta = pot + take
	else:
		player_gold += pot / 2
		rival_gold += pot - pot / 2
		e.text = "Halved at %d. The pot is split." % player.strokes
	pot = 0
	_stamp(e)
	_events.append(e)


func _new(kind: ShotEvent.Kind, actor: int) -> ShotEvent:
	var e := ShotEvent.new()
	e.kind = kind
	e.actor = actor
	_stamp(e)
	return e


func _stamp(e: ShotEvent) -> void:
	e.player_gold = player_gold
	e.rival_gold = rival_gold
	e.pot = pot
