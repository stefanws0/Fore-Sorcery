## The golf bag: a grid where gear takes up cells and boosts what it touches.
##
## Pure rules, no nodes. This is the "service" layer: the bag screen only
## asks it questions (fits? who touches whom?) and forwards the player's
## drops to it, the way a Symfony controller delegates to a service.
class_name Bag
extends RefCounted

## Emitted after any successful place, move, rotate or remove.
signal changed

var width: int
var height: int
var _pieces: Array[GearInstance] = []


func _init(p_width: int = 5, p_height: int = 4) -> void:
	width = p_width
	height = p_height


func pieces() -> Array[GearInstance]:
	return _pieces.duplicate()


func contains(gear: GearInstance) -> bool:
	return _pieces.has(gear)


func is_inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < width and cell.y < height


## The grid cells `gear` would cover with its top-left at `anchor`.
func cells_for(gear: GearInstance, anchor: Vector2i, rotation: int = -1) -> Array[Vector2i]:
	var rot: int = gear.rotation if rotation < 0 else rotation
	var result: Array[Vector2i] = []
	for c: Vector2i in GearInstance.rotate_cells(gear.def.cells, rot):
		result.append(anchor + c)
	return result


## The cells a placed piece currently covers. Empty if it is not in the bag.
func occupied_by(gear: GearInstance) -> Array[Vector2i]:
	if not contains(gear):
		return []
	return cells_for(gear, gear.cell)


func piece_at(cell: Vector2i) -> GearInstance:
	for p: GearInstance in _pieces:
		if occupied_by(p).has(cell):
			return p
	return null


## True when `gear` can sit at `anchor` without leaving the grid or
## overlapping another piece. The piece's own current cells do not count as
## blocked, so moving a piece by one cell works.
func fits(gear: GearInstance, anchor: Vector2i, rotation: int = -1) -> bool:
	for c: Vector2i in cells_for(gear, anchor, rotation):
		if not is_inside(c):
			return false
		var other: GearInstance = piece_at(c)
		if other != null and other != gear:
			return false
	return true


## Places or moves `gear`. Returns false and changes nothing when it does not fit.
func place(gear: GearInstance, anchor: Vector2i) -> bool:
	if not fits(gear, anchor):
		return false
	gear.cell = anchor
	if not contains(gear):
		_pieces.append(gear)
	changed.emit()
	return true


## Turns a piece a quarter clockwise in place. Refused if the turned shape
## would not fit. Pieces outside the bag always turn.
func rotate(gear: GearInstance) -> bool:
	var next: int = gear.rotated_clockwise()
	if contains(gear) and not fits(gear, gear.cell, next):
		return false
	gear.rotation = next
	if contains(gear):
		changed.emit()
	return true


func remove(gear: GearInstance) -> bool:
	if not contains(gear):
		return false
	_pieces.erase(gear)
	changed.emit()
	return true


## Pieces sharing an edge with `gear` (diagonals do not count), in grid
## order: top row first, then left to right. That fixed order matters in
## week 2, when StatSheet applies bonuses and must be deterministic.
func neighbours_of(gear: GearInstance) -> Array[GearInstance]:
	if not contains(gear):
		return []
	return neighbours_at(gear, gear.cell)


## Pieces that `gear` WOULD touch if it sat at `anchor`. Used to preview a
## drop before it happens. `gear` itself is never its own neighbour.
func neighbours_at(gear: GearInstance, anchor: Vector2i, rotation: int = -1) -> Array[GearInstance]:
	var result: Array[GearInstance] = []
	for c: Vector2i in cells_for(gear, anchor, rotation):
		for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var other: GearInstance = piece_at(c + d)
			if other != null and other != gear and not result.has(other):
				result.append(other)
	result.sort_custom(Bag._grid_order)
	return result


## Runs every effect of `gear` against its current neighbours and returns
## the context, so callers can see who it would boost and by how much.
func effect_preview(gear: GearInstance) -> EffectContext:
	return Bag.run_effects(gear, neighbours_of(gear))


## How `gear` would relate to the pieces around `anchor`:
## { "boosts": pieces it would boost, "boosted_by": pieces that would boost
## it, "touching": every piece it would touch }. Works for a piece being
## dragged (not yet at `anchor`) as well as for one already placed there.
func links_at(gear: GearInstance, anchor: Vector2i) -> Dictionary:
	var touching: Array[GearInstance] = neighbours_at(gear, anchor)
	var boosts: Array[GearInstance] = Bag.run_effects(gear, touching).boosted_targets()
	var boosted_by: Array[GearInstance] = []
	for n: GearInstance in touching:
		var just_me: Array[GearInstance] = [gear]
		if Bag.run_effects(n, just_me).boosted_targets().has(gear):
			boosted_by.append(n)
	return { "touching": touching, "boosts": boosts, "boosted_by": boosted_by }


static func run_effects(source: GearInstance, neighbours: Array[GearInstance]) -> EffectContext:
	var ctx := EffectContext.new(source, neighbours)
	for e: GearEffect in source.def.effects:
		if e != null:
			e.apply(ctx)
	return ctx


static func _grid_order(a: GearInstance, b: GearInstance) -> bool:
	if a.cell.y != b.cell.y:
		return a.cell.y < b.cell.y
	return a.cell.x < b.cell.x
