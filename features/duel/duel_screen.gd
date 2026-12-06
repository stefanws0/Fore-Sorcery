## The duel: you and the rival play the same hole while both bags fire.
## It asks RunState for the event list once, then plays it back with timing:
## triggers flash their piece, shots fly, gold moves on the purse bars.
extends Control

signal navigate(screen_name: StringName)

## Seconds to linger after a trigger, at 1x.
const TRIGGER_PAUSE := 0.45
const GOLD_PAUSE := 0.25

var run_state: RunState
var _events: Array[ShotEvent] = []
var _speed: float = 1.0
var _done: bool = false

@onready var _bars: PurseBars = %PurseBars
@onready var _strip: DuelStrip = %DuelStrip
@onready var _my_bag: BagView = %MyBag
@onready var _rival_bag: BagView = %RivalBag
@onready var _log: RichTextLabel = %DuelLog
@onready var _title: Label = %TitleLabel
@onready var _speed_btn: Button = %SpeedButton
@onready var _skip_btn: Button = %SkipButton
@onready var _continue_btn: Button = %ContinueButton
@onready var _banner: Label = %Banner


func setup(p_run_state: RunState) -> void:
	run_state = p_run_state


func _ready() -> void:
	var rival_name: String = run_state.rival.display_name
	_title.text = "Hole %d of %d  ·  %s  ·  seed %d" % [run_state.hole_index + 1, run_state.holes_in_match(),
			run_state.hole(run_state.hole_index).describe(), run_state.run_seed]
	_bars.names = ["You", rival_name]
	_bars.colors[1] = run_state.rival.color
	_bars.max_gold = float(maxi(60, run_state.gold + run_state.rival_gold))
	_bars.set_values(run_state.gold, run_state.rival_gold, 0, true)
	_bars.set_stake(run_state.stake())
	_strip.colors[1] = run_state.rival.color
	_strip.show_hole(run_state.hole(run_state.hole_index))
	_my_bag.setup(run_state.bag, "Your bag", Color(0.95, 0.8, 0.3))
	_rival_bag.setup(run_state.rival_bag, rival_name + "'s bag", run_state.rival.color)
	_banner.visible = false
	_continue_btn.visible = false
	_speed_btn.pressed.connect(_cycle_speed)
	_skip_btn.pressed.connect(func() -> void: _set_speed(50.0))
	_continue_btn.pressed.connect(_continue)
	_events = run_state.play_duel()
	_play.call_deferred()


func _cycle_speed() -> void:
	_set_speed(2.0 if _speed < 2.0 else (4.0 if _speed < 4.0 else 1.0))


func _set_speed(s: float) -> void:
	_speed = s
	_speed_btn.text = "Speed %dx" % int(minf(s, 4.0))
	for node: Variant in [_bars, _strip, _my_bag, _rival_bag]:
		node.set(&"speed", s)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds / _speed).timeout


func _play() -> void:
	for e: ShotEvent in _events:
		await _show(e)
	_done = true
	_skip_btn.visible = false
	_continue_btn.visible = true
	_continue_btn.text = "See the result" if _match_over_after() else "Back to your bag"


func _show(e: ShotEvent) -> void:
	var lane_name: String = "You" if e.actor == ShotEvent.PLAYER else run_state.rival.display_name
	match e.kind:
		ShotEvent.Kind.FLOOD:
			_strip.flood(run_state.duel_hole())
			_log_line(e.text, "#8cc8ff")
			await _wait(1.0)
		ShotEvent.Kind.TRIGGER:
			var view: BagView = _my_bag if e.actor == ShotEvent.PLAYER else _rival_bag
			view.fire(e.source_cell, e.popup, _popup_color(e))
			_log_line(e.text, "#f0d890" if e.actor == ShotEvent.PLAYER else "#c8a8f0")
			await _wait(TRIGGER_PAUSE)
		ShotEvent.Kind.SHOT, ShotEvent.Kind.PUTT, ShotEvent.Kind.WATER:
			var hole_len: int = run_state.hole(run_state.hole_index).length
			var from_pos: float = float(hole_len - e.from_remaining)
			var to_pos: float = float(hole_len - (e.from_remaining - e.carry if e.from_remaining > 0 else e.from_remaining + e.carry)) if e.kind == ShotEvent.Kind.WATER else float(hole_len - e.to_remaining)
			_log_line("%s: %s" % [lane_name, e.text], "#ffffff" if e.on_line else "#e8c070")
			await _strip.animate_shot(e.actor, from_pos, to_pos, e.kind == ShotEvent.Kind.PUTT, e.kind == ShotEvent.Kind.WATER)
			await _wait(0.15)
		ShotEvent.Kind.HOLED:
			_strip.set_holed(e.actor)
			_log_line(e.text, "#9be39b")
			await _wait(0.4)
		ShotEvent.Kind.PICKED_UP:
			_log_line(e.text, "#ff9a8a")
			await _wait(0.4)
		ShotEvent.Kind.GOLD:
			_bars.set_values(e.player_gold, e.rival_gold, e.pot)
			if e.gold_delta > 0:
				_log_line(e.text, "#ffe27a")
			await _wait(GOLD_PAUSE)
		ShotEvent.Kind.RESULT:
			_bars.set_values(e.player_gold, e.rival_gold, e.pot)
			_banner.text = e.text
			_banner.modulate = Color(0.6, 1, 0.6) if e.actor == ShotEvent.PLAYER and e.gold_delta > 0 else (Color(1, 0.6, 0.6) if e.gold_delta > 0 else Color.WHITE)
			_banner.visible = true
			_log_line(e.text, "#ffffff")
			await _wait(0.6)


func _popup_color(e: ShotEvent) -> Color:
	match e.trigger_action:
		&"gold", &"steal":
			return Color(1, 0.85, 0.3)
		&"crit":
			return Color(1, 0.45, 0.3)
		&"save":
			return Color(0.6, 1, 0.6)
	return Color(1, 1, 1)


func _log_line(text: String, color: String) -> void:
	_log.append_text("[color=%s]%s[/color]\n" % [color, text])


func _match_over_after() -> bool:
	var last: ShotEvent = _events[_events.size() - 1]
	return run_state.hole_index + 1 >= run_state.holes_in_match() or last.player_gold <= 0 or last.rival_gold <= 0


func _continue() -> void:
	run_state.commit_duel(_events)
	navigate.emit(&"result" if run_state.is_match_over() else &"bag")
