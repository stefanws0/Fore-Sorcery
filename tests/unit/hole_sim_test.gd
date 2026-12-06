extends GdUnitTestSuite

var bag: Bag
var driver: GearInstance
var wedge: GearInstance
var putter: GearInstance


func before_test() -> void:
	bag = Bag.new(5, 4)
	driver = GearInstance.new(_club(&"t:driver", 200, 240, 60, [&"club", &"bladed"], TestGear.vertical(3)))
	wedge = GearInstance.new(_club(&"t:wedge", 60, 90, 75, [&"club", &"rough_proof", &"soft_swing"], TestGear.vertical(2)))
	putter = GearInstance.new(_club(&"t:putter", 1, 30, 80, [&"club", &"putter"], [Vector2i.ZERO]))
	bag.place(driver, Vector2i(0, 0))
	bag.place(wedge, Vector2i(3, 0))
	bag.place(putter, Vector2i(4, 3))


func _club(id: StringName, pmin: int, pmax: int, acc: int, tags: Array[StringName], cells: Array[Vector2i]) -> GearDef:
	var d: GearDef = TestGear.club(id, cells, tags)
	d.power_min = pmin
	d.power_max = pmax
	d.accuracy = acc
	return d


func _rng(seed: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	return r


## A hand-made hole: all fairway except what the test paints.
func _hole(length: int, wind: int = 0, extra: Array[Dictionary] = []) -> Hole:
	var h := Hole.new()
	h.length = length
	h.wind = wind
	h.green_length = 20
	h.rough_behind_cup = 60
	var segs: Array[Dictionary] = []
	var pos: int = 0
	for s: Dictionary in extra:
		if s["start"] > pos:
			segs.append({ "start": pos, "end": s["start"], "zone": Hole.FAIRWAY })
		segs.append(s)
		pos = s["end"]
	segs.append({ "start": pos, "end": length - 20, "zone": Hole.FAIRWAY })
	segs.append({ "start": length - 20, "end": length, "zone": Hole.GREEN })
	h.segments = segs
	return h


func _summaries(events: Array[ShotEvent]) -> PackedStringArray:
	var out := PackedStringArray()
	for e: ShotEvent in events:
		out.append(e.summary())
	return out


func test_same_seed_same_events() -> void:
	var hole: Hole = _hole(380, 5)
	var a: Array[ShotEvent] = HoleSim.new(_rng(1)).play(StatSheet.resolve(bag), hole)
	var b: Array[ShotEvent] = HoleSim.new(_rng(1)).play(StatSheet.resolve(bag), hole)
	assert_array(Array(_summaries(a))).is_equal(Array(_summaries(b)))


func test_every_hole_ends() -> void:
	var rules := HoleRules.new()
	for seed: int in range(300):
		var hole: Hole = Hole.generate(_rng(seed), rules)
		var events: Array[ShotEvent] = HoleSim.new(_rng(seed + 1000), rules).play(StatSheet.resolve(bag), hole)
		var last: ShotEvent = events[events.size() - 1]
		assert_bool(last.kind == ShotEvent.Kind.HOLED or last.kind == ShotEvent.Kind.PICKED_UP).is_true()
		assert_int(HoleSim.strokes_of(events)).is_between(1, rules.max_strokes + rules.water_penalty_strokes)


func test_whetstone_changes_the_driver_shot() -> void:
	var hole: Hole = _hole(380)
	var before: Array[ShotEvent] = HoleSim.new(_rng(5)).play(StatSheet.resolve(bag), hole)
	bag.place(GearInstance.new(TestGear.charm(&"t:stone", TestGear.bonus(&"bladed", &"power", 15))), Vector2i(1, 1))
	var after: Array[ShotEvent] = HoleSim.new(_rng(5)).play(StatSheet.resolve(bag), hole)
	# same dice, 15 more paces on the drive
	assert_int(after[0].carry).is_equal(before[0].carry + 15)


func test_wind_adds_distance_unless_ignored() -> void:
	var calm: Array[ShotEvent] = HoleSim.new(_rng(9)).play(StatSheet.resolve(bag), _hole(400, 0))
	var windy: Array[ShotEvent] = HoleSim.new(_rng(9)).play(StatSheet.resolve(bag), _hole(400, 10))
	assert_int(windy[0].carry).is_equal(calm[0].carry + 10)
	bag.place(GearInstance.new(TestGear.charm(&"t:banner", TestGear.bonus(&"club", &"ignore_wind", 1))), Vector2i(1, 0))
	var banner: Array[ShotEvent] = HoleSim.new(_rng(9)).play(StatSheet.resolve(bag), _hole(400, 10))
	assert_int(banner[0].carry).is_equal(calm[0].carry)


func test_water_costs_a_stroke_and_replays_from_the_same_spot() -> void:
	# water covers every landing the driver can reach from the tee
	var water: Array[Dictionary] = [{ "start": 150, "end": 300, "zone": Hole.WATER }]
	var hole: Hole = _hole(420, 0, water)
	# force the driver by leaving it as the only long club
	bag.remove(wedge)
	var events: Array[ShotEvent] = HoleSim.new(_rng(2)).play(StatSheet.resolve(bag), hole)
	var e: ShotEvent = events[0]
	assert_int(e.kind).is_equal(ShotEvent.Kind.WATER)
	assert_int(e.stroke).is_equal(2)  # the shot plus one penalty
	assert_int(e.to_remaining).is_equal(420)


func test_golfer_lays_up_short_of_water() -> void:
	var water: Array[Dictionary] = [{ "start": 150, "end": 300, "zone": Hole.WATER }]
	var events: Array[ShotEvent] = HoleSim.new(_rng(2)).play(StatSheet.resolve(bag), _hole(420, 0, water))
	assert_that(events[0].club_id).is_equal(&"t:wedge")


func test_golfer_never_repeats_a_club_that_just_splashed() -> void:
	var water: Array[Dictionary] = [{ "start": 200, "end": 260, "zone": Hole.WATER }]
	for seed: int in range(100):
		var events: Array[ShotEvent] = HoleSim.new(_rng(seed)).play(StatSheet.resolve(bag), _hole(420, 0, water))
		for i: int in range(1, events.size()):
			if events[i - 1].kind == ShotEvent.Kind.WATER and events[i].kind == ShotEvent.Kind.WATER:
				assert_that(events[i].club_id).is_not_equal(events[i - 1].club_id)


func test_rough_cuts_the_next_shot_unless_rough_proof() -> void:
	var sim := HoleSim.new(_rng(4))
	var sheet: StatSheet = StatSheet.resolve(bag)
	var d: ClubStats = sheet.club_for(driver)
	var w: ClubStats = sheet.club_for(wedge)
	var hole: Hole = _hole(500)
	assert_that(sim._landing_zone(d, 200, 500, hole, Hole.ROUGH)).is_equal(hole.zone_for_remaining(500 - 150))
	assert_that(sim._landing_zone(w, 80, 500, hole, Hole.ROUGH)).is_equal(hole.zone_for_remaining(500 - 80))


func test_putting() -> void:
	var events: Array[ShotEvent] = HoleSim.new(_rng(3)).play(StatSheet.resolve(bag), _hole(330))
	var putts: int = 0
	for e: ShotEvent in events:
		if e.kind == ShotEvent.Kind.PUTT:
			putts += 1
	assert_int(putts).is_between(0, 2)


func test_without_a_putter_the_golfer_still_finishes() -> void:
	bag.remove(putter)
	var events: Array[ShotEvent] = HoleSim.new(_rng(8)).play(StatSheet.resolve(bag), _hole(350))
	var last: ShotEvent = events[events.size() - 1]
	assert_bool(last.kind == ShotEvent.Kind.HOLED or last.kind == ShotEvent.Kind.PICKED_UP).is_true()


func test_pick_club_best_fit() -> void:
	var sim := HoleSim.new(_rng(1))
	var sheet: StatSheet = StatSheet.resolve(bag)
	assert_that(sim.pick_club(sheet, 400).gear).is_same(driver)   # nothing reaches: longest
	assert_that(sim.pick_club(sheet, 75).gear).is_same(wedge)
	assert_that(sim.pick_club(sheet, 210).gear).is_same(driver)


func test_power_clubs_can_fly_the_green() -> void:
	# 215 left: the driver (avg 220) is the best fit and always swings full
	var flew_past: bool = false
	for seed: int in range(60):
		var events: Array[ShotEvent] = HoleSim.new(_rng(seed)).play(StatSheet.resolve(bag), _hole(215))
		if events[0].club_id == &"t:driver" and events[0].to_remaining < -20:
			flew_past = true
	assert_bool(flew_past).is_true()


func test_soft_swing_clubs_ease_onto_the_green() -> void:
	# 40 left: the wedge eases off instead of flying 60-90 paces
	for seed: int in range(40):
		var events: Array[ShotEvent] = HoleSim.new(_rng(seed)).play(StatSheet.resolve(bag), _hole(40))
		assert_that(events[0].club_id).is_equal(&"t:wedge")
		assert_int(absi(events[0].to_remaining)).is_less_equal(20)


func test_mid_range_gap_prefers_two_wedges_over_a_long_miss() -> void:
	var sim := HoleSim.new(_rng(1))
	# 130 left: driver avg 220 would end 90 past, wedge avg 75 ends 55 short
	assert_that(sim.pick_club(StatSheet.resolve(bag), 130).gear).is_same(wedge)
