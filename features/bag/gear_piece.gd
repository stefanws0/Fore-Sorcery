## One piece of gear on screen. It only draws its GearInstance and starts
## drags; every rule question goes to the Bag through its drop zone.
class_name GearPiece
extends Control

signal hover_started(piece: GearPiece)
signal hover_ended(piece: GearPiece)
signal rotate_requested(piece: GearPiece)

## How this piece relates to the piece under the mouse.
enum Highlight { NONE, SOURCE, TOUCHING, BOOSTS, BOOSTED_BY }

const CELL := 80
const INSET := 3.0
const HIGHLIGHT_COLORS: Dictionary[Highlight, Color] = {
	Highlight.SOURCE: Color(1, 1, 1),
	Highlight.TOUCHING: Color(0.75, 0.75, 0.75, 0.8),
	Highlight.BOOSTS: Color(0.35, 0.95, 0.45),
	Highlight.BOOSTED_BY: Color(1.0, 0.8, 0.2),
}

var gear: GearInstance
var drop_zone: GearDropZone
## The cell of this piece that the mouse grabbed, so a drop lines up with
## the cursor instead of snapping the piece's corner to it.
var grab_cell: Vector2i = Vector2i.ZERO
var highlight: Highlight = Highlight.NONE:
	set(value):
		highlight = value
		queue_redraw()


func setup(p_gear: GearInstance, p_drop_zone: GearDropZone) -> void:
	gear = p_gear
	drop_zone = p_drop_zone
	_refresh_size()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(func() -> void: hover_started.emit(self))
	mouse_exited.connect(func() -> void: hover_ended.emit(self))
	_refresh_size()


func _refresh_size() -> void:
	if gear == null:
		return
	var extent := Vector2i.ZERO
	for c: Vector2i in gear.shape():
		extent = Vector2i(maxi(extent.x, c.x + 1), maxi(extent.y, c.y + 1))
	custom_minimum_size = Vector2(extent * CELL)
	size = custom_minimum_size
	tooltip_text = _tooltip()
	queue_redraw()


func _tooltip() -> String:
	var d: GearDef = gear.def
	var lines: PackedStringArray = [d.display_name]
	if d.is_club():
		lines.append("%d-%d paces, %d%% accuracy" % [d.power_min, d.power_max, d.accuracy])
	for e: GearEffect in d.effects:
		if e != null and e.describe() != "":
			lines.append(e.describe())
	lines.append("Right-click to rotate")
	return "\n".join(lines)


## Only the cells of the shape count as "inside", so an L-shaped piece does
## not catch clicks in its empty corner.
func _has_point(point: Vector2) -> bool:
	return gear != null and gear.shape().has(Vector2i((point / CELL).floor()))


func _draw() -> void:
	if gear == null:
		return
	var font: Font = get_theme_default_font()
	var shape: Array[Vector2i] = gear.shape()
	for c: Vector2i in shape:
		var r := Rect2(Vector2(c * CELL) + Vector2(INSET, INSET), Vector2(CELL, CELL) - Vector2(INSET, INSET) * 2)
		draw_rect(r, gear.def.color)
		if highlight != Highlight.NONE:
			draw_rect(r, HIGHLIGHT_COLORS[highlight], false, 3.0)
	var first: Vector2 = Vector2(_label_cell(shape) * CELL)
	draw_multiline_string(font, first + Vector2(7, 18), gear.def.display_name, HORIZONTAL_ALIGNMENT_LEFT, CELL - 12, 11, 3, Color.WHITE)


## The top-left-most cell of the shape, where the name goes.
static func _label_cell(shape: Array[Vector2i]) -> Vector2i:
	var best: Vector2i = shape[0]
	for c: Vector2i in shape:
		if c.y < best.y or (c.y == best.y and c.x < best.x):
			best = c
	return best


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
		rotate_requested.emit(self)
		accept_event()


func _get_drag_data(at_position: Vector2) -> Variant:
	grab_cell = Vector2i((at_position / CELL).floor())
	set_drag_preview(_make_preview(at_position))
	modulate.a = 0.35
	return self


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END:
		modulate.a = 1.0


## While a piece is dragged, the piece itself is often still under the
## mouse, so it forwards drop questions to the zone it lives in.
func _can_drop_data(at_position: Vector2, data: Variant) -> bool:
	return drop_zone != null and data is GearPiece and drop_zone.can_accept(_to_zone(at_position), data as GearPiece)


func _drop_data(at_position: Vector2, data: Variant) -> void:
	drop_zone.accept(_to_zone(at_position), data as GearPiece)


## Converts a point from this piece's coordinates to its drop zone's.
func _to_zone(at_position: Vector2) -> Vector2:
	var global_point: Vector2 = get_global_transform_with_canvas() * at_position
	return drop_zone.get_global_transform_with_canvas().affine_inverse() * global_point


func _make_preview(at_position: Vector2) -> Control:
	var root := Control.new()
	for c: Vector2i in gear.shape():
		var rect := ColorRect.new()
		rect.color = Color(gear.def.color, 0.6)
		rect.position = Vector2(c * CELL) - at_position + Vector2(INSET, INSET)
		rect.size = Vector2(CELL, CELL) - Vector2(INSET, INSET) * 2
		root.add_child(rect)
	return root
