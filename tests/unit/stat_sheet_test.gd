extends GdUnitTestSuite

var bag: Bag
var sword: GearInstance


func before_test() -> void:
	bag = Bag.new(5, 4)
	var def: GearDef = TestGear.club(&"t:sword", TestGear.vertical(3), [&"club", &"bladed"])
	def.power_min = 200
	def.power_max = 240
	def.accuracy = 60
	sword = GearInstance.new(def)
	bag.place(sword, Vector2i(0, 0))


func _charm(effect: GearEffect) -> GearInstance:
	return GearInstance.new(TestGear.charm(&"t:charm", effect))


func test_base_stats_without_charms() -> void:
	var c: ClubStats = StatSheet.resolve(bag).club_for(sword)
	assert_int(c.power_min).is_equal(200)
	assert_int(c.power_max).is_equal(240)
	assert_int(c.accuracy).is_equal(60)
	assert_array(c.contributions).is_empty()


func test_only_touching_charms_count() -> void:
	var stone: GearInstance = _charm(TestGear.bonus(&"bladed", &"power", 15))
	bag.place(stone, Vector2i(3, 0))
	assert_int(StatSheet.resolve(bag).club_for(sword).power_min).is_equal(200)
	bag.place(stone, Vector2i(1, 2))
	var c: ClubStats = StatSheet.resolve(bag).club_for(sword)
	assert_int(c.power_min).is_equal(215)
	assert_int(c.power_max).is_equal(255)
	assert_str(c.describe()).contains("+15 t:charm")


func test_flat_bonuses_apply_before_percent() -> void:
	bag.place(_charm(TestGear.bonus(&"club", &"power_percent", 10)), Vector2i(1, 0))
	bag.place(_charm(TestGear.bonus(&"bladed", &"power", 20)), Vector2i(1, 1))
	var c: ClubStats = StatSheet.resolve(bag).club_for(sword)
	# (200 + 20) * 110% = 242, not 200 * 110% + 20 = 240
	assert_int(c.power_min).is_equal(242)


func test_accuracy_is_capped_at_100() -> void:
	bag.place(_charm(TestGear.bonus(&"club", &"accuracy", 30)), Vector2i(1, 0))
	bag.place(_charm(TestGear.bonus(&"club", &"accuracy", 30)), Vector2i(1, 1))
	assert_int(StatSheet.resolve(bag).club_for(sword).accuracy).is_equal(100)


func test_flags_from_effects_and_tags() -> void:
	bag.place(_charm(TestGear.bonus(&"club", &"ignore_wind", 1)), Vector2i(1, 0))
	var wedge := GearInstance.new(TestGear.club(&"t:wedge", [Vector2i.ZERO], [&"club", &"rough_proof"]))
	bag.place(wedge, Vector2i(4, 3))
	var sheet: StatSheet = StatSheet.resolve(bag)
	assert_bool(sheet.club_for(sword).has_flag(&"ignore_wind")).is_true()
	assert_bool(sheet.club_for(wedge).has_flag(&"ignore_rough")).is_true()
	assert_bool(sheet.club_for(wedge).has_flag(&"ignore_wind")).is_false()


func test_clubs_in_grid_order_and_only_packed() -> void:
	var loose := GearInstance.new(TestGear.club(&"t:loose", [Vector2i.ZERO]))
	var later := GearInstance.new(TestGear.club(&"t:later", [Vector2i.ZERO]))
	bag.place(later, Vector2i(2, 3))
	var sheet: StatSheet = StatSheet.resolve(bag)
	assert_int(sheet.clubs.size()).is_equal(2)
	assert_that(sheet.clubs[0].gear).is_same(sword)
	assert_object(sheet.club_for(loose)).is_null()
