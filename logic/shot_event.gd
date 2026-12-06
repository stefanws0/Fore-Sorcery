## One thing that happened on a hole. HoleSim returns a list of these and
## the hole screen replays them; the sim never touches the screen.
class_name ShotEvent
extends RefCounted

enum Kind { SHOT, PUTT, WATER, HOLED, PICKED_UP, TRIGGER, GOLD, FLOOD, RESULT }

const PLAYER := 0
const RIVAL := 1

var kind: Kind = Kind.SHOT
## Stroke count after this event.
var stroke: int = 0
var club_id: StringName = &""
var club_name: String = ""
## Paces from the cup before and after. Negative means past the cup.
var from_remaining: int = 0
var to_remaining: int = 0
var carry: int = 0
var on_line: bool = true
var lie_before: StringName = &""
var lie_after: StringName = &""
var text: String = ""

## Duel fields. `actor` is PLAYER or RIVAL.
var actor: int = PLAYER
## TRIGGER: the cell of the piece that fired (to flash it), its action,
## amount and the short popup text ("+8", "CRIT +40", "SAVED!").
var source_cell: Vector2i = Vector2i.ZERO
var trigger_action: StringName = &""
var amount: int = 0
var popup: String = ""
## Purses and pot after this event, so the screen can show them at any point.
var player_gold: int = 0
var rival_gold: int = 0
var pot: int = 0
## GOLD: change to `actor`'s purse.
var gold_delta: int = 0


## Compact one-line form used by the golden replay tests.
func summary() -> String:
	if kind == Kind.TRIGGER:
		return "%s TRIGGER %s %s" % ["P" if actor == PLAYER else "R", String(club_id).get_slice(":", 1), popup]
	if kind == Kind.GOLD or kind == Kind.RESULT or kind == Kind.FLOOD:
		return "%s %s %d/%d/%d" % ["P" if actor == PLAYER else "R", Kind.keys()[kind], player_gold, rival_gold, pot]
	return "%d %s %s %d>%d %s%s" % [stroke, ShotEvent.Kind.keys()[kind], String(club_id).get_slice(":", 1),
			from_remaining, to_remaining, lie_after, "" if on_line else " miss"]
