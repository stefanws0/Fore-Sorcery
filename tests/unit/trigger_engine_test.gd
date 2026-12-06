## TriggerEngine: when gear fires, what it does, and how chains stop.
extends GdUnitTestSuite

var bag: Bag
var club: GearInstance


func before_test() -> void:
	bag = Bag.new(5, 4)
	club = GearInstance.new(TestGear.club(&"t:club", TestGear.vertical(2), [&"club", &"bladed"]))
	bag.place(club, Vector2i(1, 0))


func _trigger(trigger: StringName, action: StringName, amount: int, listens: StringName = &"touching") -> TriggerEffect:
	var t := TriggerEffect.new()
	t.trigger = trigger
	t.action = action
	t.amount = amount
	t.listens_to = listens
	return t


func _charm_at(id: StringName, t: TriggerEffect, cell: Vector2i) -> GearInstance:
	var g := GearInstance.new(TestGear.charm(id, t))
	assert_bool(bag.place(g, cell)).is_true()
	return g


func _engine() -> TriggerEngine:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var e := TriggerEngine.new(bag, rng, ShotEvent.PLAYER)
	e.start_hole()
	return e


func test_touching_piece_fires_on_swing() -> void:
	_charm_at(&"t:carry", _trigger(&"swing", &"carry", 10), Vector2i(0, 0))
	var r: TriggerEngine.Result = _engine().fire(&"swing", club)
	assert_int(r.carry).is_equal(10)
	assert_int(r.events.size()).is_equal(1)
	assert_int(r.events[0].kind).is_equal(ShotEvent.Kind.TRIGGER)
	assert_that(r.events[0].source_cell).is_equal(Vector2i(0, 0))


func test_piece_that_does_not_touch_stays_quiet() -> void:
	_charm_at(&"t:carry", _trigger(&"swing", &"carry", 10), Vector2i(4, 3))
	var r: TriggerEngine.Result = _engine().fire(&"swing", club)
	assert_int(r.carry).is_equal(0)
	assert_array(r.events).is_empty()


func test_required_tag_filters_subject() -> void:
	var t := _trigger(&"swing", &"carry", 10)
	t.required_tag = &"putter"
	_charm_at(&"t:carry", t, Vector2i(0, 0))
	assert_int(_engine().fire(&"swing", club).carry).is_equal(0)


func test_sharpen_stacks_for_the_rest_of_the_hole() -> void:
	_charm_at(&"t:stone", _trigger(&"swing", &"sharpen", 8), Vector2i(0, 0))
	var e: TriggerEngine = _engine()
	e.fire(&"swing", club)
	e.fire(&"swing", club)
	assert_int(e.take_carry_bonus(club)).is_equal(16)
	e.start_hole()
	assert_int(e.take_carry_bonus(club)).is_equal(0)


func test_once_per_hole_fires_once_until_next_hole() -> void:
	var t := _trigger(&"miss", &"save", 0)
	t.once_per_hole = true
	_charm_at(&"t:shoe", t, Vector2i(0, 0))
	var e: TriggerEngine = _engine()
	assert_bool(e.fire(&"miss", club).saved).is_true()
	assert_bool(e.fire(&"miss", club).saved).is_false()
	e.start_hole()
	assert_bool(e.fire(&"miss", club).saved).is_true()


func test_chain_neighbour_fired_boosts_next_shot() -> void:
	_charm_at(&"t:stone", _trigger(&"swing", &"sharpen", 8), Vector2i(0, 0))
	# the rune touches the stone, not the club
	_charm_at(&"t:rune", _trigger(&"neighbour_fired", &"boost_next", 12), Vector2i(0, 1))
	var e: TriggerEngine = _engine()
	var r: TriggerEngine.Result = e.fire(&"swing", club)
	assert_int(r.events.size()).is_equal(2)
	assert_int(e.take_carry_bonus(club)).is_equal(8 + 12)
	# the boost is spent by the shot that read it, the sharpen stays
	assert_int(e.take_carry_bonus(club)).is_equal(8)


func test_crit_fires_crit_listeners() -> void:
	var crit := _trigger(&"swing", &"crit", 40, &"self")
	club.def.effects = [crit]
	_charm_at(&"t:coin", _trigger(&"crit", &"gold", 4), Vector2i(0, 0))
	var r: TriggerEngine.Result = _engine().fire(&"swing", club)
	assert_bool(r.crit).is_true()
	assert_int(r.carry).is_equal(40)
	assert_int(r.gold).is_equal(4)


func test_chains_stop_at_max_chain() -> void:
	# two runes touching each other would ping-pong forever without the cap
	_charm_at(&"t:a", _trigger(&"swing", &"carry", 1), Vector2i(0, 0))
	_charm_at(&"t:b", _trigger(&"neighbour_fired", &"carry", 1), Vector2i(0, 1))
	_charm_at(&"t:c", _trigger(&"neighbour_fired", &"carry", 1), Vector2i(0, 2))
	var r: TriggerEngine.Result = _engine().fire(&"swing", club)
	assert_int(r.events.size()).is_less_equal(1 + 2 * (TriggerEngine.MAX_CHAIN + 1))
	assert_int(r.events.size()).is_greater(2)


func test_every_n_strokes() -> void:
	var t := _trigger(&"stroke", &"gold", 2, &"any")
	t.every_n = 3
	_charm_at(&"t:cauldron", t, Vector2i(4, 3))
	var e: TriggerEngine = _engine()
	var gold: int = 0
	for _i: int in range(6):
		gold += e.count_stroke().gold
	assert_int(gold).is_equal(4)


func test_holed_needs_min_distance() -> void:
	var t := _trigger(&"holed", &"gold", 2, &"self")
	t.min_distance = 8
	var putter := GearInstance.new(TestGear.club(&"t:putter", [Vector2i.ZERO], [&"club", &"putter"]))
	putter.def.effects = [t]
	bag.place(putter, Vector2i(4, 0))
	var e: TriggerEngine = _engine()
	assert_int(e.fire(&"holed", putter, 5).gold).is_equal(0)
	assert_int(e.fire(&"holed", putter, 9).gold).is_equal(2)
