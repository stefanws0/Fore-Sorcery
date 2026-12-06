## One golfer's state while a hole is being played: where the ball is, the
## strokes so far, and (in a duel) the trigger engine for their bag.
class_name Golfer
extends RefCounted

var display_name: String = "You"
var actor: int = ShotEvent.PLAYER
var sheet: StatSheet
var rng: RandomNumberGenerator
## Null outside duels: then gear only gives its passive stats.
var engine: TriggerEngine

var remaining: int = 0
var lie: StringName = &"tee"
var strokes: int = 0
var done: bool = false
var splashed: Array[ClubStats] = []
## Trigger events that belong after the shot itself (a holed putt, a splash).
var after_shot: Array[ShotEvent] = []
## Gold won or stolen by triggers since the duel last settled it.
var gold_gain: int = 0
var steal: int = 0


func _init(p_sheet: StatSheet = null, p_rng: RandomNumberGenerator = null) -> void:
	sheet = p_sheet
	rng = p_rng


func start(hole: Hole) -> void:
	remaining = hole.length
	lie = &"tee"
	strokes = 0
	done = false
	splashed.clear()
	gold_gain = 0
	steal = 0


func take_result(r: TriggerEngine.Result, into: Array[ShotEvent]) -> void:
	gold_gain += r.gold
	steal += r.steal
	into.append_array(r.events)
