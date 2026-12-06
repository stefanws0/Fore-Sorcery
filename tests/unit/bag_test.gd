extends GdUnitTestSuite

var bag: Bag
var sword: GearInstance
var stone: GearInstance


func before_test() -> void:
	bag = Bag.new(5, 4)
	sword = GearInstance.new(TestGear.club(&"t:sword", TestGear.vertical(3), [&"club", &"bladed"]))
	stone = GearInstance.new(TestGear.charm(&"t:stone", TestGear.bonus(&"bladed", &"power", 15)))


func test_place_inside_bag() -> void:
	assert_bool(bag.place(sword, Vector2i(0, 0))).is_true()
	assert_bool(bag.contains(sword)).is_true()
	assert_that(bag.piece_at(Vector2i(0, 2))).is_same(sword)


func test_refuses_out_of_bounds() -> void:
	# a 1x3 piece starting on row 2 would need rows 2, 3 and 4; the bag has 0-3
	assert_bool(bag.place(sword, Vector2i(0, 2))).is_false()
	assert_bool(bag.place(sword, Vector2i(5, 0))).is_false()
	assert_bool(bag.place(sword, Vector2i(-1, 0))).is_false()
	assert_bool(bag.contains(sword)).is_false()


func test_refuses_overlap() -> void:
	bag.place(sword, Vector2i(1, 0))
	assert_bool(bag.place(stone, Vector2i(1, 1))).is_false()
	assert_bool(bag.contains(stone)).is_false()


func test_moving_a_piece_ignores_its_own_cells() -> void:
	bag.place(sword, Vector2i(0, 0))
	assert_bool(bag.place(sword, Vector2i(0, 1))).is_true()
	assert_that(sword.cell).is_equal(Vector2i(0, 1))
	assert_int(bag.pieces().size()).is_equal(1)


func test_remove() -> void:
	bag.place(sword, Vector2i(0, 0))
	assert_bool(bag.remove(sword)).is_true()
	assert_that(bag.piece_at(Vector2i(0, 0))).is_null()
	assert_bool(bag.remove(sword)).is_false()


func test_changed_signal_only_on_success() -> void:
	var count: Array[int] = [0]
	bag.changed.connect(func() -> void: count[0] += 1)
	bag.place(sword, Vector2i(0, 2))  # refused
	bag.place(sword, Vector2i(0, 0))
	bag.remove(sword)
	assert_int(count[0]).is_equal(2)


func test_neighbours_share_an_edge_not_a_corner() -> void:
	var diagonal := GearInstance.new(TestGear.charm(&"t:diag"))
	bag.place(sword, Vector2i(1, 0))   # (1,0) (1,1) (1,2)
	bag.place(stone, Vector2i(2, 1))   # touches the middle of the sword
	bag.place(diagonal, Vector2i(2, 3))  # only touches (1,2) by its corner
	assert_array(bag.neighbours_of(sword)).contains_exactly([stone])
	assert_array(bag.neighbours_of(diagonal)).is_empty()


func test_neighbours_are_in_grid_order() -> void:
	var a := GearInstance.new(TestGear.charm(&"t:a"))
	var b := GearInstance.new(TestGear.charm(&"t:b"))
	bag.place(sword, Vector2i(1, 0))
	bag.place(b, Vector2i(0, 2))
	bag.place(a, Vector2i(2, 0))
	assert_array(bag.neighbours_of(sword)).contains_exactly([a, b])


func test_rotation_turns_shape_and_respects_bounds() -> void:
	bag.place(sword, Vector2i(0, 0))
	assert_bool(bag.rotate(sword)).is_true()
	assert_array(bag.occupied_by(sword)).contains_exactly_in_any_order([Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)])
	# at x=3 a horizontal 3-long piece would stick out, so turning back to it must be refused
	bag.place(stone, Vector2i(4, 3))
	bag.rotate(sword)  # back to vertical
	bag.place(sword, Vector2i(3, 0))
	assert_bool(bag.rotate(sword)).is_false()
	assert_int(sword.rotation).is_equal(2)


func test_unpacked_piece_always_rotates() -> void:
	assert_bool(bag.rotate(sword)).is_true()
	assert_int(sword.rotation).is_equal(1)


func test_effect_preview_finds_boosted_clubs() -> void:
	var charm := GearInstance.new(TestGear.charm(&"t:other"))
	bag.place(sword, Vector2i(0, 0))
	bag.place(stone, Vector2i(1, 0))
	bag.place(charm, Vector2i(2, 0))
	var ctx: EffectContext = bag.effect_preview(stone)
	assert_array(ctx.boosted_targets()).contains_exactly([sword])
	assert_int(ctx.bonuses.size()).is_equal(1)
	assert_that(ctx.bonuses[0]["stat"]).is_equal(&"power")
	assert_int(ctx.bonuses[0]["amount"]).is_equal(15)


func test_neighbours_at_previews_a_spot_without_placing() -> void:
	bag.place(sword, Vector2i(0, 0))
	assert_array(bag.neighbours_at(stone, Vector2i(1, 2))).contains_exactly([sword])
	assert_array(bag.neighbours_at(stone, Vector2i(3, 3))).is_empty()
	assert_bool(bag.contains(stone)).is_false()


func test_links_at_reports_both_directions() -> void:
	var mace := GearInstance.new(TestGear.club(&"t:mace", [Vector2i.ZERO], [&"club", &"blunt"]))
	bag.place(sword, Vector2i(0, 0))
	bag.place(mace, Vector2i(2, 0))
	# whetstone dragged between the sword and the mace
	var links: Dictionary = bag.links_at(stone, Vector2i(1, 0))
	assert_array(links["touching"]).contains_exactly([sword, mace])
	assert_array(links["boosts"]).contains_exactly([sword])  # only bladed
	assert_array(links["boosted_by"]).is_empty()
	# and from the sword's point of view, once the stone is placed
	bag.place(stone, Vector2i(1, 0))
	var sword_links: Dictionary = bag.links_at(sword, sword.cell)
	assert_array(sword_links["boosted_by"]).contains_exactly([stone])
