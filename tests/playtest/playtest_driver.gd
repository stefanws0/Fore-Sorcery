## Drives the real game with a simulated mouse and saves screenshots, so a
## playtest can be scripted and replayed. Needs a real window (on Linux run it
## under xvfb-run); it is not part of the gdUnit4 suite.
##
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 \
##       -s res://tests/playtest/week1_bag.gd -- --seed=1234 --out=/tmp/playtest
##
## On Windows just run the same command without xvfb-run; a window opens and
## you can watch the playtest happen.
class_name PlaytestDriver
extends SceneTree

var out_dir: String = "user://playtest"
var main: Node
var _last: Vector2 = Vector2.ZERO
var _shot_index: int = 0


func start() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out_dir)
	main = (load("res://main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await frames(3)


func run_state() -> RunState:
	return root.get_node(^"Game").get(&"run_state") as RunState


func frames(count: int) -> void:
	for _i: int in range(count):
		await process_frame


func move(pos: Vector2, held: bool = false) -> void:
	Input.warp_mouse(pos)
	var e := InputEventMouseMotion.new()
	e.position = pos
	e.global_position = pos
	e.relative = pos - _last
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	_last = pos
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	await process_frame


func button(pos: Vector2, index: MouseButton, pressed: bool) -> void:
	Input.warp_mouse(pos)
	var e := InputEventMouseButton.new()
	e.button_index = index
	e.pressed = pressed
	e.position = pos
	e.global_position = pos
	if pressed:
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if index == MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	await process_frame


func click(pos: Vector2, index: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	await move(pos)
	await button(pos, index, true)
	await button(pos, index, false)
	await frames(2)


## Press at `from` and move in steps to `to`. Leaves the button held so a
## screenshot can be taken mid-drag; call release() to drop.
func drag_to(from: Vector2, to: Vector2, steps: int = 10) -> void:
	await move(from)
	await button(from, MOUSE_BUTTON_LEFT, true)
	for i: int in range(1, steps + 1):
		await move(from.lerp(to, float(i) / steps), true)


func release(at: Vector2) -> void:
	await button(at, MOUSE_BUTTON_LEFT, false)
	await frames(3)


func drag(from: Vector2, to: Vector2) -> void:
	await drag_to(from, to)
	await release(to)


func shot(label: String) -> String:
	await frames(2)
	_shot_index += 1
	var path: String = "%s/%02d_%s.png" % [out_dir, _shot_index, label]
	root.get_viewport().get_texture().get_image().save_png(path)
	print("[shot] ", path)
	return path


func log_line(text: String) -> void:
	print("[playtest] ", text)


func find_piece(id: StringName) -> GearPiece:
	for p: Node in main.find_children("*", "GearPiece", true, false):
		var piece := p as GearPiece
		if piece != null and not piece.is_queued_for_deletion() and piece.gear.def.id == id:
			return piece
	return null


## Screen position of the centre of a piece's n-th shape cell.
func piece_point(id: StringName, cell_index: int = 0) -> Vector2:
	var piece: GearPiece = find_piece(id)
	var c: Vector2i = piece.gear.shape()[cell_index]
	return piece.get_global_rect().position + Vector2(c * GearPiece.CELL) + Vector2(GearPiece.CELL, GearPiece.CELL) / 2.0


func grid_cell_point(cell: Vector2i) -> Vector2:
	var grid: BagGrid = main.find_child("BagGrid", true, false) as BagGrid
	return grid.get_global_rect().position + Vector2(cell * GearPiece.CELL) + Vector2(GearPiece.CELL, GearPiece.CELL) / 2.0


func bag_summary() -> String:
	var out: PackedStringArray = []
	for g: GearInstance in run_state().bag.pieces():
		out.append("%s@%s r%d" % [String(g.def.id).trim_prefix("core:"), g.cell, g.rotation])
	return "[" + ", ".join(out) + "]"


func status_text() -> String:
	var label: Label = main.find_child("StatusLabel", true, false) as Label
	return label.text
