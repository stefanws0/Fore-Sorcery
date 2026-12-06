## One thing that happened on a hole. HoleSim returns a list of these and
## the hole screen replays them; the sim never touches the screen.
class_name ShotEvent
extends RefCounted

enum Kind { SHOT, PUTT, WATER, HOLED, PICKED_UP }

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


## Compact one-line form used by the golden replay tests.
func summary() -> String:
	return "%d %s %s %d>%d %s%s" % [stroke, ShotEvent.Kind.keys()[kind], String(club_id).get_slice(":", 1),
			from_remaining, to_remaining, lie_after, "" if on_line else " miss"]
