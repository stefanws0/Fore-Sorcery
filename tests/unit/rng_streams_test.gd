extends GdUnitTestSuite


func _draws(rng: RandomNumberGenerator, count: int) -> Array[int]:
	var out: Array[int] = []
	for _i: int in range(count):
		out.append(rng.randi_range(0, 1000))
	return out


func test_same_seed_same_sequence() -> void:
	var a := RngStreams.new(1234)
	var b := RngStreams.new(1234)
	assert_array(_draws(a.layout, 10)).is_equal(_draws(b.layout, 10))
	assert_array(_draws(a.shop, 10)).is_equal(_draws(b.shop, 10))


func test_streams_are_independent() -> void:
	var a := RngStreams.new(1234)
	var b := RngStreams.new(1234)
	_draws(a.shop, 50)  # rerolling the shop many times in run a...
	assert_array(_draws(a.layout, 10)).is_equal(_draws(b.layout, 10))  # ...does not change the layout


func test_different_seeds_differ() -> void:
	assert_array(_draws(RngStreams.new(1).shots, 10)).is_not_equal(_draws(RngStreams.new(2).shots, 10))
