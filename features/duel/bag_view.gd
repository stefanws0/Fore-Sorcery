## A read-only bag that lights up when its pieces fire: each piece flashes,
## pulses and throws a floating number. Used beside the course in a duel.
class_name BagView
extends Control

const CELL := 46
const FLASH_TIME := 0.6
const POPUP_TIME := 1.1

var bag: Bag
var title: String = ""
var accent: Color = Color.WHITE
var _flash: Dictionary[Vector2i, float] = {}
## Each: { "text": String, "cell": Vector2i, "t": float, "color": Color }
var _popups: Array[Dictionary] = []
var speed: float = 1.0


func setup(p_bag: Bag, p_title: String, p_accent: Color) -> void:
	bag = p_bag
	title = p_title
	accent = p_accent
	custom_minimum_size = Vector2(bag.width * CELL, bag.height * CELL + 26)
	queue_redraw()


## Lights up the piece covering `cell` and floats `text` above it.
func fire(cell: Vector2i, text: String, color: Color = Color(1, 0.95, 0.6)) -> void:
	_flash[cell] = 1.0
	_popups.append({ "text": text, "cell": cell, "t": 0.0, "color": color })
	queue_redraw()


func _process(delta: float) -> void:
	if _flash.is_empty() and _popups.is_empty():
		return
	for k: Vector2i in _flash.keys():
		_flash[k] = _flash[k] - delta * speed / FLASH_TIME
		if _flash[k] <= 0.0:
			_flash.erase(k)
	for p: Dictionary in _popups:
		p["t"] = float(p["t"]) + delta * speed / POPUP_TIME
	_popups = _popups.filter(func(p: Dictionary) -> bool: return float(p["t"]) < 1.0)
	queue_redraw()


func _draw() -> void:
	if bag == null:
		return
	var font: Font = get_theme_default_font()
	draw_string(font, Vector2(0, 16), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, accent)
	var origin := Vector2(0, 26)
	for y: int in range(bag.height):
		for x: int in range(bag.width):
			draw_rect(Rect2(origin + Vector2(x * CELL + 1, y * CELL + 1), Vector2(CELL - 2, CELL - 2)), Color(0.16, 0.14, 0.12))
	for g: GearInstance in bag.pieces():
		var f: float = _flash.get(g.cell, 0.0)
		var grow: float = 4.0 * f
		for c: Vector2i in bag.occupied_by(g):
			var r := Rect2(origin + Vector2(c * CELL) + Vector2(3, 3), Vector2(CELL - 6, CELL - 6)).grow(grow)
			draw_rect(r, g.def.color.lerp(Color.WHITE, 0.6 * f))
			if f > 0.0:
				draw_rect(r.grow(2), Color(1, 0.9, 0.4, f), false, 3.0)
		var first: Vector2i = bag.occupied_by(g)[0]
		for c: Vector2i in bag.occupied_by(g):
			if c.y < first.y or (c.y == first.y and c.x < first.x):
				first = c
		draw_multiline_string(font, origin + Vector2(first * CELL) + Vector2(6, 15), g.def.display_name, HORIZONTAL_ALIGNMENT_LEFT, CELL - 8, 9, 3, Color(1, 1, 1, 0.9))
	for p: Dictionary in _popups:
		var t: float = p["t"]
		var cell: Vector2i = p["cell"]
		var pos: Vector2 = origin + Vector2(cell * CELL) + Vector2(CELL / 2.0 - 20, -4 - 40.0 * t)
		var col: Color = p["color"]
		col.a = 1.0 - t * t
		draw_string_outline(font, pos, String(p["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 4, Color(0, 0, 0, col.a))
		draw_string(font, pos, String(p["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, col)
