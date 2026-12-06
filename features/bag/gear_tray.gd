## Where owned gear waits outside the bag. Dropping a packed piece here
## takes it out of the bag.
class_name GearTray
extends GearDropZone

const PIECE_SCENE: PackedScene = preload("res://features/bag/gear_piece.tscn")

var run_state: RunState

@onready var _pieces: Container = %TrayPieces


func setup(p_run_state: RunState) -> void:
	run_state = p_run_state


func _ready() -> void:
	rebuild()


func rebuild() -> void:
	for child: Node in _pieces.get_children():
		child.queue_free()
	for g: GearInstance in run_state.loose_gear():
		var piece: GearPiece = PIECE_SCENE.instantiate()
		piece.setup(g, self)
		piece.rotate_requested.connect(_on_rotate_requested)
		_pieces.add_child(piece)


func can_accept(_local_pos: Vector2, piece: GearPiece) -> bool:
	return run_state.bag.contains(piece.gear)


func accept(_local_pos: Vector2, piece: GearPiece) -> void:
	run_state.bag.remove(piece.gear)


func _on_rotate_requested(piece: GearPiece) -> void:
	run_state.bag.rotate(piece.gear)
	rebuild()
