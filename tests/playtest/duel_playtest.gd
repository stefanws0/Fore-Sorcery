## Bazaar-feel playtest: pack a combo bag, then play the three-hole match
## against the bog witch, screenshotting mid-hole and at each result.
extends PlaytestDriver


func _initialize() -> void:
	await start()
	await shot("bag_start")
	# a combo pack: whetstone + rune + coin around the greatsword
	await drag(piece_point(&"core:greatsword_driver", 0), grid_cell_point(Vector2i(1, 0)))
	await drag(piece_point(&"core:whetstone"), grid_cell_point(Vector2i(0, 0)))
	await drag(piece_point(&"core:ember_rune"), grid_cell_point(Vector2i(0, 1)))
	await drag(piece_point(&"core:gamblers_coin"), grid_cell_point(Vector2i(2, 0)))
	await drag(piece_point(&"core:lucky_horseshoe"), grid_cell_point(Vector2i(2, 1)))
	await drag(piece_point(&"core:mace_wedge", 0), grid_cell_point(Vector2i(3, 0)))
	await drag(piece_point(&"core:dagger_putter"), grid_cell_point(Vector2i(4, 0)))
	log_line("bag: " + bag_summary())
	await move(piece_point(&"core:whetstone"))
	await shot("bag_packed_hover_whetstone")
	for hole: int in range(3):
		if run_state().is_match_over():
			break
		await click_button("PlayButton")
		await frames(40)
		await shot("duel_%d_early" % (hole + 1))
		await wait_seconds(3.0)
		await shot("duel_%d_mid" % (hole + 1))
		var cont: Button = main.find_child("ContinueButton", true, false) as Button
		while not cont.visible:
			await frames(10)
		await shot("duel_%d_end" % (hole + 1))
		var log: RichTextLabel = main.find_child("DuelLog", true, false) as RichTextLabel
		log_line("HOLE %d\n%s" % [hole + 1, log.get_parsed_text()])
		await click_button("ContinueButton")
		await frames(5)
	await shot("after_match")
	quit()


func click_button(button_name: String) -> void:
	var b: Button = main.find_child(button_name, true, false) as Button
	await click(b.get_global_rect().get_center())
	await frames(3)


func wait_seconds(s: float) -> void:
	await create_timer(s).timeout
