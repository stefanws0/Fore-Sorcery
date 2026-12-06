## Base class for anything a gear piece can be dropped on (the bag grid and
## the tray). Godot's built-in drag and drop calls _can_drop_data() while the
## player hovers and _drop_data() on release; subclasses only implement
## can_accept() and accept().
class_name GearDropZone
extends Control


func can_accept(_local_pos: Vector2, _piece: GearPiece) -> bool:
	return false


func accept(_local_pos: Vector2, _piece: GearPiece) -> void:
	pass


func _can_drop_data(at_position: Vector2, data: Variant) -> bool:
	return data is GearPiece and can_accept(at_position, data as GearPiece)


func _drop_data(at_position: Vector2, data: Variant) -> void:
	accept(at_position, data as GearPiece)
