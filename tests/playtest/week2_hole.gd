## Week 2 playtest: pack the bag, play hole 1, replay it, then move the
## whetstone next to the greatsword and play the same hole again.
extends PlaytestDriver

const SWORD := &"core:greatsword_driver"
const MACE := &"core:mace_wedge"
const DAGGER := &"core:dagger_putter"
const STONE := &"core:whetstone"
const SHOE := &"core:lucky_horseshoe"


func _initialize() -> void:
	await start()
	# whetstone deliberately away from the sword first
	await drag(piece_point(SWORD, 0), grid_cell_point(Vector2i(0, 0)))
	await drag(piece_point(MACE, 0), grid_cell_point(Vector2i(3, 0)))
	await drag(piece_point(DAGGER), grid_cell_point(Vector2i(4, 3)))
	await drag(piece_point(STONE), grid_cell_point(Vector2i(2, 3)))
	await drag(piece_point(SHOE), grid_cell_point(Vector2i(4, 0)))
	log_line("bag: " + bag_summary())
	await shot("bag_whetstone_apart")

	var first: String = await play_hole("hole_whetstone_apart")
	await click_button("ReplayButton")
	var replay: String = await wait_for_finish()
	await shot("hole_replayed")
	log_line("replay identical: " + str(first == replay))

	await click_button("BackButton")
	await drag(piece_point(STONE), grid_cell_point(Vector2i(1, 1)))
	log_line("bag: " + bag_summary())
	await shot("bag_whetstone_touching_sword")
	var second: String = await play_hole("hole_whetstone_touching")
	log_line("result changed after moving whetstone: " + str(first != second))
	quit()


func play_hole(label: String) -> String:
	await click_button("PlayButton")
	await frames(10)
	await shot(label + "_mid")
	var result: String = await wait_for_finish()
	await shot(label)
	return result


func click_button(button_name: String) -> void:
	var b: Button = main.find_child(button_name, true, false) as Button
	await click(b.get_global_rect().get_center())
	await frames(3)


## Waits for the strip replay, then returns the shot log text.
func wait_for_finish() -> String:
	var strip: HoleStrip = main.find_child("HoleStrip", true, false) as HoleStrip
	await strip.replay_finished
	await frames(3)
	var log: RichTextLabel = main.find_child("ShotLog", true, false) as RichTextLabel
	var text: String = log.get_parsed_text()
	var score: Label = main.find_child("ScoreLabel", true, false) as Label
	log_line(score.text + "\n" + text)
	return text
