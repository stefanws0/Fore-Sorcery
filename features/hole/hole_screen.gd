## Plays the current hole with the bag as it is, then replays the shot list
## on the strip. "Replay" runs the sim again: same bag, same seed, same shots.
extends Control

signal navigate(screen_name: StringName)

var run_state: RunState
var _events: Array[ShotEvent] = []

@onready var _strip: HoleStrip = %HoleStrip
@onready var _title: Label = %TitleLabel
@onready var _log: RichTextLabel = %ShotLog
@onready var _score: Label = %ScoreLabel
@onready var _clubs: Label = %ClubsLabel


func setup(p_run_state: RunState) -> void:
	run_state = p_run_state


func _ready() -> void:
	var hole: Hole = run_state.hole(run_state.hole_index)
	_title.text = "Hole %d  ·  %s  ·  seed %d" % [run_state.hole_index + 1, hole.describe(), run_state.run_seed]
	var lines: PackedStringArray = []
	for c: ClubStats in StatSheet.resolve(run_state.bag).clubs:
		lines.append(c.describe())
	_clubs.text = "\n".join(lines)
	_strip.show_hole(hole)
	_strip.event_shown.connect(_on_event_shown)
	_strip.replay_finished.connect(_on_finished)
	(%ReplayButton as Button).pressed.connect(_play)
	(%SkipButton as Button).pressed.connect(_strip.skip_to_end)
	(%BackButton as Button).pressed.connect(func() -> void: navigate.emit(&"bag"))
	_play()


func _play() -> void:
	_events = run_state.play_current_hole()
	_log.clear()
	_score.text = "Strokes: 0"
	_strip.replay(_events)


func _on_event_shown(e: ShotEvent, _index: int) -> void:
	var color: String = "white" if e.on_line else "#e8c070"
	match e.kind:
		ShotEvent.Kind.WATER:
			color = "#8cc8ff"
		ShotEvent.Kind.HOLED:
			color = "#9be39b"
		ShotEvent.Kind.PICKED_UP:
			color = "#ff9a8a"
	_log.append_text("[color=%s]%d.  %s[/color]\n" % [color, e.stroke, e.text])
	_score.text = "Strokes: %d" % e.stroke


func _on_finished() -> void:
	_score.text = "Finished in %d" % HoleSim.strokes_of(_events)
