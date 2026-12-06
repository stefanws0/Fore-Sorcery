## Content check: every gear file loads, has a unique namespaced id and a
## shape that can fit the bag. Runs over the real .tres files.
extends GdUnitTestSuite

const GEAR_DIR := "res://content/core/gear"


func test_gear_files_load() -> void:
	var defs: Array[GearDef] = ContentLoader.load_gear(GEAR_DIR)
	assert_int(defs.size()).is_greater_equal(5)


func test_gear_content_is_valid() -> void:
	var config: RunConfig = load("res://content/core/run_config.tres")
	var problems: PackedStringArray = ContentLint.check_gear(ContentLoader.load_gear(GEAR_DIR), config.bag_width, config.bag_height)
	assert_array(Array(problems)).is_empty()


func test_starting_gear_exists() -> void:
	var config: RunConfig = load("res://content/core/run_config.tres")
	var problems: PackedStringArray = ContentLint.check_starting_gear(config, ContentLoader.load_gear(GEAR_DIR))
	assert_array(Array(problems)).is_empty()


func test_loader_sorts_by_id() -> void:
	var defs: Array[GearDef] = ContentLoader.load_gear(GEAR_DIR)
	for i: int in range(1, defs.size()):
		assert_bool(String(defs[i - 1].id) < String(defs[i].id)).is_true()


func test_lint_catches_bad_gear() -> void:
	var dup_a: GearDef = TestGear.charm(&"t:same")
	var dup_b: GearDef = TestGear.charm(&"t:same")
	var bad_id: GearDef = TestGear.charm(&"NoNamespace")
	var too_long: GearDef = TestGear.club(&"t:pike", TestGear.vertical(6))
	var gap: GearDef = TestGear.club(&"t:gap", [Vector2i(0, 0), Vector2i(0, 2)])
	var off_origin: GearDef = TestGear.club(&"t:off", [Vector2i(1, 1)])
	var defs: Array[GearDef] = [dup_a, dup_b, bad_id, too_long, gap, off_origin]
	var text: String = "\n".join(ContentLint.check_gear(defs, 5, 4))
	assert_str(text).contains("duplicate id")
	assert_str(text).contains("pack:name")
	assert_str(text).contains("can never fit")
	assert_str(text).contains("not all connected")
	assert_str(text).contains("start at cell (0, 0)")
