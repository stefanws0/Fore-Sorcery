## Checks content files for mistakes the Inspector will not catch.
## Returns a list of human-readable problems; empty means all good.
##
## The gdUnit4 content test runs this over every gear file, the way a
## Symfony project might lint its YAML config in CI.
class_name ContentLint
extends RefCounted

const ID_PATTERN := "^[a-z0-9_]+:[a-z0-9_]+$"


static func check_gear(defs: Array[GearDef], bag_width: int, bag_height: int) -> PackedStringArray:
	var problems := PackedStringArray()
	var id_rx := RegEx.create_from_string(ID_PATTERN)
	var seen: Dictionary[StringName, bool] = {}
	for def: GearDef in defs:
		var label: String = "%s (%s)" % [def.id, def.resource_path]
		if def.id == &"":
			problems.append("%s: id is empty" % label)
		elif id_rx.search(String(def.id)) == null:
			problems.append("%s: id must look like pack:name in lower case" % label)
		if seen.has(def.id):
			problems.append("%s: duplicate id" % label)
		seen[def.id] = true
		if def.display_name.strip_edges() == "":
			problems.append("%s: display_name is empty" % label)
		problems.append_array(_check_shape(def, label, bag_width, bag_height))
		if def.power_min < 0 or def.power_max < def.power_min:
			problems.append("%s: power range %d..%d is invalid" % [label, def.power_min, def.power_max])
		if def.accuracy < 0 or def.accuracy > 100:
			problems.append("%s: accuracy %d is not a percent" % [label, def.accuracy])
		if def.price < 0:
			problems.append("%s: price is negative" % label)
		for e: GearEffect in def.effects:
			if e == null:
				problems.append("%s: has an empty effect slot" % label)
	return problems


static func check_starting_gear(config: RunConfig, defs: Array[GearDef]) -> PackedStringArray:
	var problems := PackedStringArray()
	var ids: Array[StringName] = []
	for def: GearDef in defs:
		ids.append(def.id)
	for id: StringName in config.starting_gear:
		if not ids.has(id):
			problems.append("run_config: starting gear %s does not exist" % id)
	return problems


static func _check_shape(def: GearDef, label: String, bag_width: int, bag_height: int) -> PackedStringArray:
	var problems := PackedStringArray()
	if def.cells.is_empty():
		problems.append("%s: shape has no cells" % label)
		return problems
	var unique: Dictionary[Vector2i, bool] = {}
	var min_x: int = def.cells[0].x
	var min_y: int = def.cells[0].y
	var max_x: int = def.cells[0].x
	var max_y: int = def.cells[0].y
	for c: Vector2i in def.cells:
		if unique.has(c):
			problems.append("%s: cell %s is listed twice" % [label, c])
		unique[c] = true
		min_x = mini(min_x, c.x)
		min_y = mini(min_y, c.y)
		max_x = maxi(max_x, c.x)
		max_y = maxi(max_y, c.y)
	if min_x != 0 or min_y != 0:
		problems.append("%s: shape must start at cell (0, 0)" % label)
	if not _is_connected(def.cells):
		problems.append("%s: shape cells are not all connected" % label)
	var w: int = max_x - min_x + 1
	var h: int = max_y - min_y + 1
	var fits_upright: bool = w <= bag_width and h <= bag_height
	var fits_turned: bool = h <= bag_width and w <= bag_height
	if not fits_upright and not fits_turned:
		problems.append("%s: shape %dx%d can never fit a %dx%d bag" % [label, w, h, bag_width, bag_height])
	return problems


static func _is_connected(cells: Array[Vector2i]) -> bool:
	var todo: Array[Vector2i] = [cells[0]]
	var reached: Dictionary[Vector2i, bool] = { cells[0]: true }
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n: Vector2i = c + d
			if cells.has(n) and not reached.has(n):
				reached[n] = true
				todo.append(n)
	return reached.size() == cells.size()
