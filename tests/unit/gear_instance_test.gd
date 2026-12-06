extends GdUnitTestSuite


func test_rotate_cells_quarter_turns() -> void:
	var l_shape: Array[Vector2i] = [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]
	assert_array(GearInstance.rotate_cells(l_shape, 0)).contains_exactly(l_shape)
	assert_array(GearInstance.rotate_cells(l_shape, 1)).contains_exactly_in_any_order([Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)])
	assert_array(GearInstance.rotate_cells(l_shape, 4)).contains_exactly(l_shape)


func test_rotated_cells_always_start_at_origin() -> void:
	var line: Array[Vector2i] = TestGear.vertical(3)
	for turns: int in range(4):
		var cells: Array[Vector2i] = GearInstance.rotate_cells(line, turns)
		var min_x: int = 99
		var min_y: int = 99
		for c: Vector2i in cells:
			min_x = mini(min_x, c.x)
			min_y = mini(min_y, c.y)
		assert_int(min_x).is_equal(0)
		assert_int(min_y).is_equal(0)


func test_instances_share_one_def() -> void:
	var def: GearDef = TestGear.charm(&"t:shared")
	var a := GearInstance.new(def)
	var b := GearInstance.new(def)
	a.rotation = 1
	assert_that(a.def).is_same(b.def)
	assert_int(b.rotation).is_equal(0)
