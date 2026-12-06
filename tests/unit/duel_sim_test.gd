## DuelSim: two golfers on one hole, the pot, the stake and the flood.
extends GdUnitTestSuite


func _rng(seed: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	return r


func _golfer(actor: int, seed: int) -> Golfer:
	var bag := Bag.new(5, 4)
	bag.place(GearInstance.new(ContentDB.gear(&"core:greatsword_driver")), Vector2i(0, 0))
	bag.place(GearInstance.new(ContentDB.gear(&"core:mace_wedge")), Vector2i(1, 0))
	bag.place(GearInstance.new(ContentDB.gear(&"core:dagger_putter")), Vector2i(2, 0))
	var g := Golfer.new(StatSheet.resolve(bag), _rng(seed))
	g.actor = actor
	g.display_name = "You" if actor == ShotEvent.PLAYER else "Rival"
	g.engine = TriggerEngine.new(bag, g.rng, actor)
	return g


func _hole(seed: int) -> Hole:
	return Hole.generate(_rng(seed), ContentDB.hole_rules)


func test_gold_is_conserved_and_hole_finishes() -> void:
	for seed: int in range(1, 40):
		var duel := DuelSim.new(ContentDB.hole_rules)
		var events: Array[ShotEvent] = duel.play(_golfer(ShotEvent.PLAYER, seed), _golfer(ShotEvent.RIVAL, seed + 500),
				_hole(seed), null, 5, 30, 30, _rng(seed))
		var last: ShotEvent = events[events.size() - 1]
		assert_int(last.kind).is_equal(ShotEvent.Kind.RESULT)
		assert_int(last.pot).is_equal(0)
		# no gold-making gear except the putter, so gold only moves between purses
		var made: int = 0
		for e: ShotEvent in events:
			if e.kind == ShotEvent.Kind.TRIGGER and e.trigger_action == &"gold":
				made += e.amount
		assert_int(last.player_gold + last.rival_gold).is_equal(60 + made)


func test_winner_takes_pot_and_stake() -> void:
	var duel := DuelSim.new()
	duel.player_gold = 20
	duel.rival_gold = 20
	duel.pot = 7
	var p := Golfer.new()
	var r := Golfer.new()
	p.strokes = 3
	r.strokes = 4
	duel._finish(p, r, 5)
	assert_int(duel.player_gold).is_equal(32)
	assert_int(duel.rival_gold).is_equal(15)


func test_tie_splits_pot() -> void:
	var duel := DuelSim.new()
	duel.player_gold = 10
	duel.rival_gold = 10
	duel.pot = 7
	var p := Golfer.new()
	var r := Golfer.new()
	p.strokes = 4
	r.strokes = 4
	duel._finish(p, r, 5)
	assert_int(duel.player_gold + duel.rival_gold).is_equal(27)
	assert_int(duel.pot).is_equal(0)


func test_stake_never_takes_more_than_the_purse() -> void:
	var duel := DuelSim.new()
	duel.player_gold = 2
	duel.rival_gold = 20
	var p := Golfer.new()
	var r := Golfer.new()
	p.strokes = 6
	r.strokes = 3
	duel._finish(p, r, 12)
	assert_int(duel.player_gold).is_equal(0)
	assert_int(duel.rival_gold).is_equal(22)


func test_stroke_tax_stops_at_empty_purse() -> void:
	var duel := DuelSim.new()
	duel.player_gold = 1
	var p := Golfer.new()
	p.actor = ShotEvent.PLAYER
	duel._tax(p, 3)
	assert_int(duel.player_gold).is_equal(0)
	assert_int(duel.pot).is_equal(1)


func test_farther_golfer_plays_next() -> void:
	var duel := DuelSim.new()
	var p := Golfer.new()
	var r := Golfer.new()
	p.remaining = 100
	r.remaining = 150
	assert_object(duel._next(p, r)).is_same(r)
	r.remaining = 100
	assert_object(duel._next(p, r)).is_same(p)
	p.done = true
	assert_object(duel._next(p, r)).is_same(r)


func test_flood_adds_water_without_touching_the_original() -> void:
	var witch: RivalDef = ContentDB.rival(&"core:bog_witch")
	var flooded: int = 0
	for seed: int in range(1, 30):
		var hole: Hole = _hole(seed)
		var before: Array[Dictionary] = []
		for s: Dictionary in hole.segments:
			before.append(s.duplicate())
		var played: Hole = DuelSim.apply_rule(hole, witch, _rng(seed))
		assert_array(hole.segments).is_equal(before)
		if played != hole:
			flooded += 1
			assert_int(played.length).is_equal(hole.length)
			var water_before: int = _water(hole)
			assert_int(_water(played)).is_greater(water_before)
	assert_int(flooded).is_greater(0)


func test_no_rule_means_same_hole() -> void:
	var hole: Hole = _hole(3)
	assert_object(DuelSim.apply_rule(hole, null, _rng(3))).is_same(hole)


func _water(h: Hole) -> int:
	var total: int = 0
	for s: Dictionary in h.segments:
		if s["zone"] == Hole.WATER:
			total += int(s["end"]) - int(s["start"])
	return total
