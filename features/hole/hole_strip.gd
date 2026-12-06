## Draws one hole as a flat strip and replays a list of ShotEvents on it:
## the ball flies in an arc from spot to spot. Grey-box only; stage 2
## replaces this view with the isometric diorama and keeps the events.
class_name HoleStrip
extends Control

signal event_shown(event: ShotEvent, index: int)
signal replay_finished

const ZONE_COLORS: Dictionary[StringName, Color] = {
	&"fairway": Color(0.33, 0.55, 0.27),
	&"rough": Color(0.24, 0.36, 0.18),
	&"water": Color(0.2, 0.4, 0.7),
	&"green": Color(0.45, 0.75, 0.38),
}
const STRIP_HEIGHT := 70.0
const MARGIN := 24.0
## Seconds per shot at 1x.
const SHOT_TIME := 0.7

var hole: Hole
var _events: Array[ShotEvent] = []
var _ball_pos: float = 0.0     # paces from the tee
var _ball_height: float = 0.0  # 0..1 arc height
var _trail: Array[Vector2] = []  # landed spots, in paces from tee (x) and kind (y)
var _tween: Tween


func show_hole(p_hole: Hole) -> void:
	hole = p_hole
	_ball_pos = 0.0
	_ball_height = 0.0
	_trail.clear()
	queue_redraw()


func replay(events: Array[ShotEvent]) -> void:
	_events = events
	show_hole(hole)
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	for i: int in range(events.size()):
		var e: ShotEvent = events[i]
		match e.kind:
			ShotEvent.Kind.SHOT, ShotEvent.Kind.PUTT:
				_tween_flight(e, hole.length - e.to_remaining)
			ShotEvent.Kind.WATER:
				_tween_flight(e, hole.length - (e.from_remaining - e.carry))
				_tween.tween_callback(_back_to.bind(hole.length - e.from_remaining))
		_tween.tween_callback(_emit_event.bind(e, i))
		_tween.tween_interval(0.15)
	_tween.tween_callback(replay_finished.emit)


func skip_to_end() -> void:
	if _tween != null and _tween.is_running():
		_tween.custom_step(1000.0)


func _tween_flight(e: ShotEvent, to_pos: float) -> void:
	var putt: bool = e.kind == ShotEvent.Kind.PUTT
	var duration: float = SHOT_TIME * (0.5 if putt else 1.0)
	_tween.tween_method(_fly.bind(_ball_pos_after_previous(e), to_pos, putt), 0.0, 1.0, duration)
	_tween.tween_callback(_land.bind(to_pos, e.kind))


func _ball_pos_after_previous(e: ShotEvent) -> float:
	return float(hole.length - e.from_remaining)


func _fly(t: float, from: float, to: float, putt: bool) -> void:
	_ball_pos = lerpf(from, to, t)
	_ball_height = 0.0 if putt else 4.0 * t * (1.0 - t)
	queue_redraw()


func _land(at: float, kind: ShotEvent.Kind) -> void:
	_ball_pos = at
	_ball_height = 0.0
	_trail.append(Vector2(at, float(kind)))
	queue_redraw()


func _back_to(at: float) -> void:
	_ball_pos = at
	queue_redraw()


func _emit_event(e: ShotEvent, i: int) -> void:
	event_shown.emit(e, i)


func _x(paces: float) -> float:
	var total: float = float(hole.length + hole.rough_behind_cup)
	return MARGIN + paces / total * (size.x - MARGIN * 2.0)


func _draw() -> void:
	if hole == null:
		return
	var top: float = size.y - STRIP_HEIGHT - 30.0
	# zones, plus rough behind the cup
	for seg: Dictionary in hole.segments:
		var start: int = seg["start"]
		var end: int = seg["end"]
		var zone: StringName = seg["zone"]
		draw_rect(Rect2(_x(start), top, _x(end) - _x(start), STRIP_HEIGHT), ZONE_COLORS[zone])
	draw_rect(Rect2(_x(hole.length), top, _x(hole.length + hole.green_length) - _x(hole.length), STRIP_HEIGHT), ZONE_COLORS[&"green"])
	draw_rect(Rect2(_x(hole.length + hole.green_length), top, _x(hole.length + hole.rough_behind_cup) - _x(hole.length + hole.green_length), STRIP_HEIGHT), ZONE_COLORS[&"rough"])
	var font: Font = get_theme_default_font()
	# distance ticks every 50 paces
	for p: int in range(0, hole.length + 1, 50):
		draw_line(Vector2(_x(p), top + STRIP_HEIGHT), Vector2(_x(p), top + STRIP_HEIGHT + 6), Color(1, 1, 1, 0.5))
		draw_string(font, Vector2(_x(p) - 10, top + STRIP_HEIGHT + 20), str(p), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.5))
	# tee and cup
	var mid: float = top + STRIP_HEIGHT / 2.0
	draw_rect(Rect2(_x(0) - 3, mid - 10, 6, 20), Color.WHITE)
	var cup := Vector2(_x(hole.length), mid)
	draw_circle(cup, 5.0, Color.BLACK)
	draw_line(cup, cup + Vector2(0, -40), Color.WHITE, 2.0)
	draw_colored_polygon(PackedVector2Array([cup + Vector2(0, -40), cup + Vector2(18, -34), cup + Vector2(0, -28)]), Color(0.9, 0.2, 0.2))
	# landing marks
	for spot: Vector2 in _trail:
		var c: Color = Color(1, 1, 1, 0.6) if int(spot.y) != ShotEvent.Kind.WATER else Color(0.6, 0.85, 1.0)
		draw_circle(Vector2(_x(spot.x), mid), 3.0, c)
	# ball
	var ball := Vector2(_x(_ball_pos), mid - _ball_height * 120.0)
	draw_circle(ball + Vector2(0, _ball_height * 120.0), 4.0, Color(0, 0, 0, 0.35))
	draw_circle(ball, 6.0, Color.WHITE)
	# legend
	var lx: float = MARGIN
	for zone: StringName in [&"fairway", &"rough", &"water", &"green"]:
		draw_rect(Rect2(lx, top - 26, 12, 12), ZONE_COLORS[zone])
		draw_string(font, Vector2(lx + 16, top - 15), String(zone), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.7))
		lx += 90.0
	# wind arrow
	if hole.wind != 0:
		var dir: float = signf(float(hole.wind))
		var a := Vector2(size.x / 2.0 - 40.0 * dir, 16)
		var b := Vector2(size.x / 2.0 + 40.0 * dir, 16)
		draw_line(a, b, Color(1, 1, 1, 0.7), 2.0)
		draw_colored_polygon(PackedVector2Array([b, b + Vector2(-10 * dir, -6), b + Vector2(-10 * dir, 6)]), Color(1, 1, 1, 0.7))
		draw_string(font, Vector2(size.x / 2.0 - 60, 40), "wind %+d paces" % hole.wind, HORIZONTAL_ALIGNMENT_CENTER, 120, 12, Color(1, 1, 1, 0.7))
