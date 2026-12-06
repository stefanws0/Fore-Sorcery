## One piece of gear owned in the current run: a pointer to its shared,
## read-only GearDef plus the state that belongs to this run only.
##
## RefCounted is Godot's plain object with automatic memory management, the
## closest thing to a PHP value object: no node, no scene, no engine loop.
class_name GearInstance
extends RefCounted

var def: GearDef
## Top-left anchor in the bag. Only meaningful while the piece is in a bag.
var cell: Vector2i = Vector2i.ZERO
## Quarter turns clockwise, 0 to 3.
var rotation: int = 0
var level: int = 0


func _init(p_def: GearDef = null) -> void:
	def = p_def


## The cells this piece covers at its current rotation, normalised so the
## smallest x and y are both 0.
func shape() -> Array[Vector2i]:
	return GearInstance.rotate_cells(def.cells, rotation)


func rotated_clockwise() -> int:
	return (rotation + 1) % 4


static func rotate_cells(source: Array[Vector2i], quarter_turns: int) -> Array[Vector2i]:
	var turned: Array[Vector2i] = []
	for c: Vector2i in source:
		var p: Vector2i = c
		for _i: int in range(posmod(quarter_turns, 4)):
			p = Vector2i(-p.y, p.x)
		turned.append(p)
	var min_x: int = 0
	var min_y: int = 0
	if not turned.is_empty():
		min_x = turned[0].x
		min_y = turned[0].y
		for p: Vector2i in turned:
			min_x = mini(min_x, p.x)
			min_y = mini(min_y, p.y)
	var normalised: Array[Vector2i] = []
	for p: Vector2i in turned:
		normalised.append(p - Vector2i(min_x, min_y))
	return normalised
