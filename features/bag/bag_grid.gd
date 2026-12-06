## The bag on screen: a 5 by 4 grid of cells that accepts dropped pieces.
## It asks the Bag whether a drop fits and shows the answer (green or red
## cells) while the player drags. It never decides a rule itself.
class_name BagGrid
extends GearDropZone

signal message(text: String)

const PIECE_SCENE: PackedScene = preload("res://features/bag/gear_piece.tscn")
const CELL := GearPiece.CELL

var bag: Bag
var _preview_cells: Array[Vector2i] = []
var _preview_ok: bool = false

@onready var _pieces: Control = $Pieces
@onready var _overlay: Control = $Overlay


func setup(p_bag: Bag) -> void:
	bag = p_bag


func _ready() -> void:
	custom_minimum_size = Vector2(bag.width * CELL, bag.height * CELL)
	_overlay.draw.connect(_draw_overlay)
	mouse_exited.connect(_clear_preview)
	rebuild()


func rebuild() -> void:
	for child: Node in _pieces.get_children():
		child.queue_free()
	for g: GearInstance in bag.pieces():
		var piece: GearPiece = PIECE_SCENE.instantiate()
		piece.setup(g, self)
		piece.position = Vector2(g.cell * CELL)
		piece.hover_started.connect(_on_hover_started)
		piece.hover_ended.connect(_on_hover_ended)
		piece.rotate_requested.connect(_on_rotate_requested)
		_pieces.add_child(piece)
	_clear_preview()


## Which bag cell the piece's top-left would land on for a mouse position.
func anchor_for(local_pos: Vector2, piece: GearPiece) -> Vector2i:
	return Vector2i((local_pos / CELL).floor()) - piece.grab_cell


func can_accept(local_pos: Vector2, piece: GearPiece) -> bool:
	var anchor: Vector2i = anchor_for(local_pos, piece)
	_preview_cells = bag.cells_for(piece.gear, anchor)
	_preview_ok = bag.fits(piece.gear, anchor)
	_overlay.queue_redraw()
	return _preview_ok


func accept(local_pos: Vector2, piece: GearPiece) -> void:
	if not bag.place(piece.gear, anchor_for(local_pos, piece)):
		message.emit("That does not fit there.")
	_clear_preview()


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END:
		_clear_preview()


func _clear_preview() -> void:
	_preview_cells.clear()
	if is_node_ready():
		_overlay.queue_redraw()


func _draw() -> void:
	for y: int in range(bag.height):
		for x: int in range(bag.width):
			var r := Rect2(Vector2(x * CELL, y * CELL) + Vector2(1, 1), Vector2(CELL - 2, CELL - 2))
			draw_rect(r, Color(0.16, 0.14, 0.12))
			draw_rect(r, Color(0.3, 0.27, 0.22), false, 1.0)


## Drawn by the Overlay child so it sits on top of the pieces.
func _draw_overlay() -> void:
	var tint := Color(0.3, 0.9, 0.4, 0.35) if _preview_ok else Color(0.95, 0.25, 0.25, 0.35)
	for c: Vector2i in _preview_cells:
		if bag.is_inside(c):
			_overlay.draw_rect(Rect2(Vector2(c * CELL), Vector2(CELL, CELL)), tint)


func _on_hover_started(piece: GearPiece) -> void:
	var hovered: GearInstance = piece.gear
	var gives: Array[GearInstance] = bag.effect_preview(hovered).boosted_targets()
	var touching: Array[GearInstance] = bag.neighbours_of(hovered)
	for node: Node in _pieces.get_children():
		var p := node as GearPiece
		if p == null:
			continue
		if p == piece:
			p.highlight = GearPiece.Highlight.SOURCE
		elif gives.has(p.gear):
			p.highlight = GearPiece.Highlight.BOOSTS
		elif touching.has(p.gear) and bag.effect_preview(p.gear).boosted_targets().has(hovered):
			p.highlight = GearPiece.Highlight.BOOSTED_BY
		elif touching.has(p.gear):
			p.highlight = GearPiece.Highlight.TOUCHING
		else:
			p.highlight = GearPiece.Highlight.NONE


func _on_hover_ended(_piece: GearPiece) -> void:
	for node: Node in _pieces.get_children():
		var p := node as GearPiece
		if p != null:
			p.highlight = GearPiece.Highlight.NONE


func _on_rotate_requested(piece: GearPiece) -> void:
	if not bag.rotate(piece.gear):
		message.emit("No room to turn the %s there." % piece.gear.def.display_name)
