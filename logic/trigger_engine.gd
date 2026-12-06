## Runs one golfer's TriggerEffects during a hole and remembers per-hole state
## (sharpen stacks, once-per-hole uses, boosts waiting for the next shot).
## The sim calls fire() at fixed moments; the engine returns what happened as
## ShotEvents of kind TRIGGER so the screen can flash the right piece.
class_name TriggerEngine
extends RefCounted

## Chains stop after this many hops so two pieces can never loop forever.
const MAX_CHAIN := 4

var bag: Bag
var rng: RandomNumberGenerator
var actor: int = 0
## Per hole state
var sharpen: Dictionary[GearInstance, int] = {}
var next_bonus: int = 0
var _used: Dictionary[TriggerEffect, bool] = {}
var _strokes: int = 0


## The outcome of one fire() call, read by the sim.
class Result:
	extends RefCounted
	var carry: int = 0
	var crit: bool = false
	var saved: bool = false
	var gold: int = 0
	var steal: int = 0
	var events: Array[ShotEvent] = []


func _init(p_bag: Bag = null, p_rng: RandomNumberGenerator = null, p_actor: int = 0) -> void:
	bag = p_bag
	rng = p_rng
	actor = p_actor


func start_hole() -> Result:
	sharpen.clear()
	next_bonus = 0
	_used.clear()
	_strokes = 0
	return fire(&"hole_start", null)


## Paces this club gets from earlier triggers this hole (sharpen + boosts).
## Boosts are spent by the swing that reads them.
func take_carry_bonus(club: GearInstance) -> int:
	var bonus: int = sharpen.get(club, 0) + next_bonus
	next_bonus = 0
	return bonus


func count_stroke() -> Result:
	_strokes += 1
	return fire(&"stroke", null)


## Fires `trigger` for an event caused by `subject` (a club, or null when no
## piece caused it). `distance` is used by &"holed".
func fire(trigger: StringName, subject: GearInstance, distance: int = 0) -> Result:
	var result := Result.new()
	if bag == null:
		return result
	_fire_into(result, trigger, subject, distance, 0)
	return result


func _fire_into(result: Result, trigger: StringName, subject: GearInstance, distance: int, depth: int) -> void:
	if depth > MAX_CHAIN:
		return
	var pieces: Array[GearInstance] = bag.pieces()
	pieces.sort_custom(Bag._grid_order)
	for piece: GearInstance in pieces:
		for e: GearEffect in piece.def.effects:
			var t := e as TriggerEffect
			if t == null or t.trigger != trigger:
				continue
			if not _listens(t, piece, subject):
				continue
			if t.once_per_hole and _used.has(t) and _used[t]:
				continue
			if t.trigger == &"stroke" and (t.every_n <= 0 or _strokes % t.every_n != 0):
				continue
			if t.trigger == &"holed" and distance < t.min_distance:
				continue
			if t.chance < 100 and rng.randi_range(1, 100) > t.chance:
				continue
			if t.once_per_hole:
				_used[t] = true
			_apply(result, t, piece, subject)
			result.events.append(_event(t, piece, subject))
			# chain: pieces touching this one may react
			_fire_into(result, &"neighbour_fired", piece, distance, depth + 1)
			if t.action == &"crit" and subject != null:
				_fire_into(result, &"crit", subject, distance, depth + 1)


func _listens(t: TriggerEffect, piece: GearInstance, subject: GearInstance) -> bool:
	match t.listens_to:
		&"self":
			return subject == piece
		&"any":
			return true
		_:
			if subject == null or subject == piece or not bag.neighbours_of(piece).has(subject):
				return false
			return t.required_tag == &"" or subject.def.has_tag(t.required_tag)


func _apply(result: Result, t: TriggerEffect, piece: GearInstance, subject: GearInstance) -> void:
	match t.action:
		&"carry":
			result.carry += t.amount
		&"crit":
			result.carry += t.amount
			result.crit = true
		&"sharpen":
			var club: GearInstance = subject if subject != null else piece
			sharpen[club] = sharpen.get(club, 0) + t.amount
		&"save":
			result.saved = true
		&"gold":
			result.gold += t.amount
		&"steal":
			result.steal += t.amount
		&"boost_next":
			next_bonus += t.amount


func _event(t: TriggerEffect, piece: GearInstance, subject: GearInstance) -> ShotEvent:
	var e := ShotEvent.new()
	e.kind = ShotEvent.Kind.TRIGGER
	e.actor = actor
	e.source_cell = piece.cell
	e.club_id = piece.def.id
	e.club_name = piece.def.display_name
	e.trigger_action = t.action
	e.amount = t.amount
	var popup: String
	match t.action:
		&"carry", &"boost_next":
			popup = "+%d" % t.amount
		&"crit":
			popup = "CRIT +%d" % t.amount
		&"sharpen":
			var total: int = sharpen.get(subject if subject != null else piece, 0)
			popup = "+%d (%d)" % [t.amount, total]
		&"save":
			popup = "SAVED!"
		&"gold":
			popup = "+%d g" % t.amount
		&"steal":
			popup = "STEAL %d g" % t.amount
		_:
			popup = String(t.action)
	e.popup = popup
	var on: String = "" if subject == null or subject == piece else " (%s)" % subject.def.display_name
	e.text = "%s fires%s: %s" % [piece.def.display_name, on, t.description]
	return e
