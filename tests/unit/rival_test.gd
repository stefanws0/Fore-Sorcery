## Rival content: the bog witch's bag builds and her gear is real.
extends GdUnitTestSuite


func test_bog_witch_bag_builds() -> void:
	var witch: RivalDef = ContentDB.rival(&"core:bog_witch")
	assert_object(witch).is_not_null()
	var bag: Bag = witch.build_bag(ContentDB.gear)
	assert_int(bag.pieces().size()).is_equal(witch.bag_layout.size())
	var sheet: StatSheet = StatSheet.resolve(bag)
	assert_bool(sheet.clubs.is_empty()).is_false()


func test_layout_supports_rotation() -> void:
	var r := RivalDef.new()
	r.id = &"t:rival"
	r.bag_layout = PackedStringArray(["core:greatsword_driver@0,0/1"])
	var bag: Bag = r.build_bag(ContentDB.gear)
	var g: GearInstance = bag.pieces()[0]
	assert_int(g.rotation).is_equal(1)
	assert_object(bag.piece_at(Vector2i(2, 0))).is_same(g)


func test_all_trigger_effects_use_known_words() -> void:
	var triggers: Array[StringName] = [&"swing", &"miss", &"crit", &"water", &"holed", &"hole_start", &"stroke", &"neighbour_fired", &"rival_miss"]
	var listens: Array[StringName] = [&"self", &"touching", &"any"]
	var actions: Array[StringName] = [&"carry", &"crit", &"sharpen", &"save", &"gold", &"steal", &"boost_next"]
	for id: StringName in ContentDB.gear_ids():
		for e: GearEffect in ContentDB.gear(id).effects:
			var t := e as TriggerEffect
			if t == null:
				continue
			assert_array(triggers).contains([t.trigger])
			assert_array(listens).contains([t.listens_to])
			assert_array(actions).contains([t.action])
			assert_str(t.description).is_not_empty()
