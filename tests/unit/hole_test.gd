extends GdUnitTestSuite


func _rng(seed: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	return r


func test_same_seed_same_hole() -> void:
	var rules := HoleRules.new()
	var a: Hole = Hole.generate(_rng(7), rules)
	var b: Hole = Hole.generate(_rng(7), rules)
	assert_int(a.length).is_equal(b.length)
	assert_int(a.wind).is_equal(b.wind)
	assert_that(a.segments).is_equal(b.segments)


func test_holes_respect_the_rules() -> void:
	var rules := HoleRules.new()
	for seed: int in range(200):
		var h: Hole = Hole.generate(_rng(seed), rules)
		assert_int(h.length).is_between(rules.length_min, rules.length_max)
		assert_int(h.wind).is_between(rules.wind_min, rules.wind_max)
		# segments cover the strip with no gaps and end on the green
		var expected_start: int = 0
		for s: Dictionary in h.segments:
			assert_int(s["start"]).is_equal(expected_start)
			expected_start = s["end"]
		assert_int(expected_start).is_equal(h.length)
		assert_that(h.segments[h.segments.size() - 1]["zone"]).is_equal(Hole.GREEN)
		assert_that(h.zone_at(0)).is_equal(Hole.FAIRWAY)
		# water never sits right in front of the green
		for p: int in range(h.length - h.green_length - rules.water_gap_before_green, h.length):
			assert_that(h.zone_at(p)).is_not_equal(Hole.WATER)


func test_zone_past_the_cup() -> void:
	var h: Hole = Hole.generate(_rng(3), HoleRules.new())
	assert_that(h.zone_for_remaining(-1)).is_equal(Hole.GREEN)
	assert_that(h.zone_for_remaining(-h.green_length - 1)).is_equal(Hole.ROUGH)


func test_layout_stream_is_independent_of_the_shop() -> void:
	var a := RunState.new(99)
	var b := RunState.new(99)
	for _i: int in range(30):
		b.streams.shop.randi()  # rerolling the shop in run b...
	assert_int(a.hole(0).length).is_equal(b.hole(0).length)  # ...leaves hole 1 alone
	assert_that(a.hole(2).segments).is_equal(b.hole(2).segments)
