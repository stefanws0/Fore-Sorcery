## The hole as a flat strip with two lanes: you on top, the rival below.
## animate_shot() flies a ball and can be awaited.
class_name DuelStrip
extends Control

const LANE := 34.0
const MARGIN := 24.0

var hole: Hole
var speed: float = 1.0
var colors: Array[Color] = [Color.WHITE, Color(0.75, 0.5, 1.0)]
var _ball: Array[float] = [0.0, 0.0]
var _height: Array[float] = [0.0, 0.0]
var _holed: Array[bool] = [false, false]
var _splash: Array[float] = [0.0, 0.0]
var _splash_at: Array[float] = [0.0, 0.0]
var _flood_flash: float = 0.0
var _water_from: Hole


func show_hole(p_hole: Hole) -> void:
	hole = p_hole
	_ball = [0.0, 0.0]
	_holed = [false, false]
	queue_redraw()


## Replaces the hole with the flooded version and flashes the change.
func flood(flooded: Hole) -> void:
	hole = flooded
	_flood_flash = 1.0
	queue_redraw()


func animate_shot(actor: int, from_pos: float, to_pos: float, putt: bool, splash: bool) -> void:
	var tw := create_tween()
	var duration: float = (0.35 if putt else 0.75) / speed
	tw.tween_method(func(t: float) -> void:
		_ball[actor] = lerpf(from_pos, to_pos, t)
		_height[actor] = 0.0 if putt else 4.0 * t * (1.0 - t)
		queue_redraw(), 0.0, 1.0, duration)
	await tw.finished
	if splash:
		_splash[actor] = 1.0
		_splash_at[actor] = to_pos
		_ball[actor] = from_pos
	queue_redraw()


func set_holed(actor: int) -> void:
	_holed[actor] = true
	_ball[actor] = float(hole.length)
	queue_redraw()


func _process(delta: float) -> void:
	var dirty: bool = false
	for i: int in range(2):
		if _splash[i] > 0.0:
			_splash[i] = maxf(0.0, _splash[i] - delta * speed * 1.5)
			dirty = true
	if _flood_flash > 0.0:
		_flood_flash = maxf(0.0, _flood_flash - delta * speed)
		dirty = true
	if dirty:
		queue_redraw()


func _x(paces: float) -> float:
	var total: float = float(hole.length + hole.rough_behind_cup)
	return MARGIN + paces / total * (size.x - MARGIN * 2.0)


func _draw() -> void:
	if hole == null:
		return
	var top: float = 30.0
	var h: float = LANE * 2.0
	for seg: Dictionary in hole.segments:
		var zone: StringName = seg["zone"]
		var col: Color = HoleStrip.ZONE_COLORS[zone]
		if zone == Hole.WATER and _flood_flash > 0.0:
			col = col.lerp(Color(0.6, 0.9, 1.0), _flood_flash)
		draw_rect(Rect2(_x(seg["start"]), top, _x(seg["end"]) - _x(seg["start"]), h), col)
	draw_rect(Rect2(_x(hole.length), top, _x(hole.length + hole.green_length) - _x(hole.length), h), HoleStrip.ZONE_COLORS[&"green"])
	draw_rect(Rect2(_x(hole.length + hole.green_length), top, _x(hole.length + hole.rough_behind_cup) - _x(hole.length + hole.green_length), h), HoleStrip.ZONE_COLORS[&"rough"])
	draw_line(Vector2(MARGIN, top + LANE), Vector2(size.x - MARGIN, top + LANE), Color(0, 0, 0, 0.25), 1.0)
	var font: Font = get_theme_default_font()
	for p: int in range(0, hole.length + 1, 50):
		draw_string(font, Vector2(_x(p) - 10, top + h + 16), str(p), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.45))
	var cup := Vector2(_x(hole.length), top + LANE)
	draw_circle(cup, 6.0, Color.BLACK)
	draw_line(cup, cup + Vector2(0, -44), Color.WHITE, 2.0)
	draw_colored_polygon(PackedVector2Array([cup + Vector2(0, -44), cup + Vector2(18, -38), cup + Vector2(0, -32)]), Color(0.9, 0.2, 0.2))
	if hole.wind != 0:
		draw_string(font, Vector2(MARGIN, 18), "wind %+d" % hole.wind, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.6))
	for i: int in range(2):
		var lane_y: float = top + LANE * (0.5 + i)
		if _splash[i] > 0.0:
			var sp := Vector2(_x(_splash_at[i]), lane_y)
			draw_arc(sp, 8.0 + 18.0 * (1.0 - _splash[i]), 0, TAU, 20, Color(0.8, 0.95, 1.0, _splash[i]), 2.0)
		if _holed[i]:
			continue
		var b := Vector2(_x(_ball[i]), lane_y - _height[i] * 90.0)
		draw_circle(Vector2(b.x, lane_y), 4.0, Color(0, 0, 0, 0.3))
		draw_circle(b, 7.0, colors[i])
		draw_arc(b, 7.0, 0, TAU, 16, Color(0, 0, 0, 0.5), 1.5)
