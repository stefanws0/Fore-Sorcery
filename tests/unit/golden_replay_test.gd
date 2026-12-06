## Golden replays: five recorded seeds with a fixed test bag and the default
## HoleRules. If the sim changes, these fail and show the difference.
## When a change is intended, regenerate the file and review the diff:
##   UPDATE_GOLDEN=1 ./run_tests.sh -a res://tests/unit/golden_replay_test.gd
## (Windows: set UPDATE_GOLDEN=1 then run_tests.cmd -a ...)
extends GdUnitTestSuite

const GOLDEN_PATH := "res://tests/golden/hole_sim.json"
const SEEDS: Array[int] = [1, 7, 42, 1234, 9001]


func _bag() -> Bag:
	var bag := Bag.new(5, 4)
	var driver: GearDef = TestGear.club(&"t:driver", TestGear.vertical(3), [&"club", &"bladed"])
	driver.power_min = 200
	driver.power_max = 240
	driver.accuracy = 60
	var wedge: GearDef = TestGear.club(&"t:wedge", TestGear.vertical(2), [&"club", &"rough_proof", &"soft_swing"])
	wedge.power_min = 60
	wedge.power_max = 90
	wedge.accuracy = 75
	var putter: GearDef = TestGear.club(&"t:putter", [Vector2i.ZERO], [&"club", &"putter"])
	putter.power_min = 1
	putter.power_max = 30
	putter.accuracy = 80
	bag.place(GearInstance.new(driver), Vector2i(0, 0))
	bag.place(GearInstance.new(TestGear.charm(&"t:stone", TestGear.bonus(&"bladed", &"power", 15))), Vector2i(1, 1))
	bag.place(GearInstance.new(wedge), Vector2i(3, 0))
	bag.place(GearInstance.new(putter), Vector2i(4, 3))
	return bag


func _record() -> Dictionary:
	var out: Dictionary = {}
	var rules := HoleRules.new()
	for seed: int in SEEDS:
		var streams := RngStreams.new(seed)
		var hole: Hole = Hole.generate(streams.for_hole(&"layout", 0), rules)
		var events: Array[ShotEvent] = HoleSim.new(streams.for_hole(&"shots", 0), rules).play(StatSheet.resolve(_bag()), hole)
		var lines: Array[String] = ["hole %s" % hole.describe()]
		for e: ShotEvent in events:
			lines.append(e.summary())
		out[str(seed)] = lines
	return out


func test_golden_replays() -> void:
	var actual: Dictionary = _record()
	if OS.get_environment("UPDATE_GOLDEN") == "1":
		var f := FileAccess.open(GOLDEN_PATH, FileAccess.WRITE)
		f.store_string(JSON.stringify(actual, "  ", false) + "\n")
		f.close()
		push_warning("Golden replays rewritten: %s" % GOLDEN_PATH)
		return
	assert_bool(FileAccess.file_exists(GOLDEN_PATH)).override_failure_message("No golden file yet. Run with UPDATE_GOLDEN=1 once.").is_true()
	var expected: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN_PATH))
	for seed: int in SEEDS:
		var key: String = str(seed)
		assert_array(Array(actual[key])).override_failure_message("seed %s changed:\nexpected %s\nactual   %s" % [key, expected[key], actual[key]]).is_equal(Array(expected[key]))
