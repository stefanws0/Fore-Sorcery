## Drives the real bag screen without a mouse: it asks the grid the same
## questions Godot's drag and drop would, and checks refused drops change
## nothing.
extends GdUnitTestSuite

const BAG_SCREEN: PackedScene = preload("res://features/bag/bag_screen.tscn")

var run_state: RunState
var screen: Control
var grid: BagGrid
var tray: GearTray


func before_test() -> void:
	var config := RunConfig.new()
	run_state = RunState.new(42, config)
	run_state.add_gear(TestGear.club(&"t:sword", TestGear.vertical(3), [&"club", &"bladed"]))
	run_state.add_gear(TestGear.charm(&"t:stone", TestGear.bonus(&"bladed", &"power", 15)))
	screen = BAG_SCREEN.instantiate()
	screen.call(&"setup", run_state)
	add_child(screen)
	auto_free(screen)
	grid = screen.get_node(^"%BagGrid")
	tray = screen.get_node(^"%GearTray")


func _piece_for(gear: GearInstance, zone: Node) -> GearPiece:
	for p: GearPiece in zone.find_children("*", "GearPiece", true, false):
		if p.gear == gear and not p.is_queued_for_deletion():
			return p
	return null


func _cell_center(cell: Vector2i) -> Vector2:
	return Vector2(cell * GearPiece.CELL) + Vector2(GearPiece.CELL, GearPiece.CELL) / 2.0


func test_starting_gear_waits_in_tray() -> void:
	assert_int(run_state.loose_gear().size()).is_equal(2)
	assert_object(_piece_for(run_state.owned[0], tray)).is_not_null()


func test_drop_into_bag_and_back_out() -> void:
	var sword: GearInstance = run_state.owned[0]
	var piece: GearPiece = _piece_for(sword, tray)
	assert_bool(grid._can_drop_data(_cell_center(Vector2i(0, 0)), piece)).is_true()
	grid._drop_data(_cell_center(Vector2i(0, 0)), piece)
	assert_bool(run_state.bag.contains(sword)).is_true()
	await await_idle_frame()
	var packed: GearPiece = _piece_for(sword, grid)
	assert_object(packed).is_not_null()
	assert_bool(tray._can_drop_data(Vector2(10, 10), packed)).is_true()
	tray._drop_data(Vector2(10, 10), packed)
	assert_bool(run_state.bag.contains(sword)).is_false()


func test_out_of_bounds_and_overlap_are_refused() -> void:
	var sword: GearInstance = run_state.owned[0]
	var stone: GearInstance = run_state.owned[1]
	var piece: GearPiece = _piece_for(sword, tray)
	assert_bool(grid._can_drop_data(_cell_center(Vector2i(0, 2)), piece)).is_false()
	run_state.bag.place(sword, Vector2i(0, 0))
	await await_idle_frame()
	var stone_piece: GearPiece = _piece_for(stone, tray)
	assert_bool(grid._can_drop_data(_cell_center(Vector2i(0, 1)), stone_piece)).is_false()
	assert_bool(grid._can_drop_data(_cell_center(Vector2i(1, 1)), stone_piece)).is_true()


func test_grab_offset_lines_up_with_cursor() -> void:
	var sword: GearInstance = run_state.owned[0]
	var piece: GearPiece = _piece_for(sword, tray)
	piece.grab_cell = Vector2i(0, 2)  # grabbed by the bottom cell
	# dropping with the cursor on row 3 puts the top of the sword on row 1
	grid._drop_data(_cell_center(Vector2i(2, 3)), piece)
	assert_that(sword.cell).is_equal(Vector2i(2, 1))


func test_hover_highlights_boosted_neighbour() -> void:
	var sword: GearInstance = run_state.owned[0]
	var stone: GearInstance = run_state.owned[1]
	run_state.bag.place(sword, Vector2i(0, 0))
	run_state.bag.place(stone, Vector2i(1, 0))
	await await_idle_frame()
	var stone_piece: GearPiece = _piece_for(stone, grid)
	var sword_piece: GearPiece = _piece_for(sword, grid)
	stone_piece.hover_started.emit(stone_piece)
	assert_int(sword_piece.highlight).is_equal(GearPiece.Highlight.BOOSTS)
	sword_piece.hover_started.emit(sword_piece)
	assert_int(stone_piece.highlight).is_equal(GearPiece.Highlight.BOOSTED_BY)
	sword_piece.hover_ended.emit(sword_piece)
	assert_int(stone_piece.highlight).is_equal(GearPiece.Highlight.NONE)
