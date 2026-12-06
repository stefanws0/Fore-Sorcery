## Week 1 playtest: pack, repack, rotate, hover, refused drops.
extends PlaytestDriver

const SWORD := &"core:greatsword_driver"
const MACE := &"core:mace_wedge"
const DAGGER := &"core:dagger_putter"
const STONE := &"core:whetstone"
const SHOE := &"core:lucky_horseshoe"


func _initialize() -> void:
	await start()
	await shot("start")

	# 1. sword into the bag, grabbed by its top cell
	await drag(piece_point(SWORD, 0), grid_cell_point(Vector2i(0, 0)))
	log_line("sword in: " + bag_summary())

	# 2. whetstone: hover mid-drag over the sword (invalid), then a free cell
	await drag_to(piece_point(STONE), grid_cell_point(Vector2i(0, 1)))
	await shot("drag_over_taken_cell")
	await move(grid_cell_point(Vector2i(1, 1)), true)
	await shot("drag_over_free_cell")
	await shot("drag_over_free_cell_next_to_sword")
	await release(grid_cell_point(Vector2i(1, 1)))
	log_line("stone in: " + bag_summary() + " status='" + status_text() + "'")

	# 3. mace dropped half outside the bag (refused), then placed properly
	await drag(piece_point(MACE, 0), grid_cell_point(Vector2i(4, 3)))
	await shot("refused_drop_message")
	log_line("mace refused: " + bag_summary() + " status='" + status_text() + "'")
	await drag(piece_point(MACE, 0), grid_cell_point(Vector2i(2, 0)))
	log_line("mace in: " + bag_summary())

	# 4. hover the whetstone and the sword
	await move(piece_point(STONE))
	await shot("hover_whetstone")
	await move(piece_point(SWORD, 1))
	await shot("hover_sword")

	# 5. right-click the sword at (0,0): horizontal needs (0..2,0) but the mace sits at (2,0)
	await click(piece_point(SWORD, 0), MOUSE_BUTTON_RIGHT)
	log_line("rotate sword blocked: " + bag_summary() + " status='" + status_text() + "'")
	await shot("rotate_blocked")

	# 6. move the sword inside the bag by one row, grabbed by its middle
	await drag(piece_point(SWORD, 1), grid_cell_point(Vector2i(0, 2)))
	log_line("sword moved down: " + bag_summary())

	# 7. horseshoe and dagger in; rotate the dagger in the tray first
	await click(piece_point(DAGGER), MOUSE_BUTTON_RIGHT)
	await drag(piece_point(SHOE), grid_cell_point(Vector2i(1, 2)))
	await drag(piece_point(DAGGER), grid_cell_point(Vector2i(1, 3)))
	log_line("all in: " + bag_summary())
	await move(piece_point(SHOE))
	await shot("hover_horseshoe_full_bag")

	# 8. unpack the sword back to the tray, then rotate it in the tray
	await drag(piece_point(SWORD, 0), Vector2(900, 300))
	await click(piece_point(SWORD, 0), MOUSE_BUTTON_RIGHT)
	log_line("sword unpacked+rotated: " + bag_summary() + " sword rot=" + str(find_piece(SWORD).gear.rotation))
	await shot("sword_back_in_tray_rotated")

	# 9. drop the now horizontal sword into the bottom row
	# shape()[2] is the leftmost cell once turned; grab it there
	await drag(piece_point(SWORD, 2), grid_cell_point(Vector2i(2, 3)))
	log_line("sword horizontal in: " + bag_summary())
	await move(Vector2(1000, 600))
	await shot("end")
	quit()
