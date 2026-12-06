## Both purses as health bars, with the pot in the middle. Values ease
## towards their targets so every gold change is visible.
class_name PurseBars
extends Control

var max_gold: float = 60.0
var names: Array[String] = ["You", "Rival"]
var colors: Array[Color] = [Color(0.95, 0.8, 0.3), Color(0.7, 0.45, 0.95)]
var speed: float = 1.0
var _shown: Array[float] = [0.0, 0.0]
var _target: Array[float] = [0.0, 0.0]
var _pot: int = 0
var _stake: int = 0
var _hit: Array[float] = [0.0, 0.0]


func set_values(player: int, rival: int, pot: int, instant: bool = false) -> void:
	for i: int in range(2):
		var v: float = float(player if i == 0 else rival)
		if v < _target[i]:
			_hit[i] = 1.0
		_target[i] = v
		if instant:
			_shown[i] = v
	_pot = pot
	queue_redraw()


func set_stake(stake: int) -> void:
	_stake = stake
	queue_redraw()


func _process(delta: float) -> void:
	var dirty: bool = false
	for i: int in range(2):
		if not is_equal_approx(_shown[i], _target[i]):
			_shown[i] = move_toward(_shown[i], _target[i], delta * speed * 25.0)
			dirty = true
		if _hit[i] > 0.0:
			_hit[i] = maxf(0.0, _hit[i] - delta * speed * 2.0)
			dirty = true
	if dirty:
		queue_redraw()


func _draw() -> void:
	var font: Font = get_theme_default_font()
	var w: float = (size.x - 220.0) / 2.0
	for i: int in range(2):
		var x: float = 0.0 if i == 0 else size.x - w
		var frac: float = clampf(_shown[i] / max_gold, 0.0, 1.0)
		draw_rect(Rect2(x, 22, w, 20), Color(0.2, 0.2, 0.2))
		var fill := Rect2(x if i == 0 else x + w * (1.0 - frac), 22, w * frac, 20)
		draw_rect(fill, colors[i].lerp(Color(1, 0.3, 0.3), _hit[i]))
		var label: String = "%s  %d gold" % [names[i], roundi(_shown[i])]
		draw_string(font, Vector2(x if i == 0 else x + w - 200, 16), label, HORIZONTAL_ALIGNMENT_RIGHT if i == 1 else HORIZONTAL_ALIGNMENT_LEFT, 200, 15, Color.WHITE)
	var mid: float = size.x / 2.0
	draw_string(font, Vector2(mid - 100, 18), "POT", HORIZONTAL_ALIGNMENT_CENTER, 200, 13, Color(1, 1, 1, 0.6))
	draw_string(font, Vector2(mid - 100, 42), "%d" % _pot, HORIZONTAL_ALIGNMENT_CENTER, 200, 24, Color(1, 0.9, 0.5))
	draw_string(font, Vector2(mid - 100, 58), "stake %d" % _stake, HORIZONTAL_ALIGNMENT_CENTER, 200, 11, Color(1, 1, 1, 0.5))
