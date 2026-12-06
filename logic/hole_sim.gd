## Plays one hole for one golfer and returns what happened as a list of
## ShotEvents. The random generator is handed in (dependency injection), so
## the same seed, bag and hole always give the same list.
class_name HoleSim
extends RefCounted

## A ball this close (in paces) always drops: the tap-in after a missed putt.
const TAP_IN := 1

var rng: RandomNumberGenerator
var rules: HoleRules


func _init(p_rng: RandomNumberGenerator = null, p_rules: HoleRules = null) -> void:
	rng = p_rng if p_rng != null else RandomNumberGenerator.new()
	rules = p_rules if p_rules != null else HoleRules.new()


func play(sheet: StatSheet, hole: Hole) -> Array[ShotEvent]:
	var g := Golfer.new(sheet, rng)
	g.start(hole)
	var events: Array[ShotEvent] = []
	while not g.done:
		events.append_array(step(g, hole))
	return events


## Plays one stroke for `g` (plus whatever triggers it sets off) and returns
## the events. Duels call this alternately for both golfers.
func step(g: Golfer, hole: Hole) -> Array[ShotEvent]:
	var events: Array[ShotEvent] = []
	if g.strokes >= rules.max_strokes:
		var up := ShotEvent.new()
		up.kind = ShotEvent.Kind.PICKED_UP
		up.actor = g.actor
		up.stroke = g.strokes
		up.from_remaining = g.remaining
		up.to_remaining = g.remaining
		up.text = "%s picks the ball up after %d strokes." % [g.display_name, g.strokes]
		events.append(up)
		g.done = true
		return events
	var e: ShotEvent
	if g.lie == Hole.GREEN:
		e = _putt(g, events)
	else:
		e = _shot(g, hole, events)
	e.actor = g.actor
	g.strokes += 1
	if e.kind == ShotEvent.Kind.WATER:
		g.strokes += rules.water_penalty_strokes
		for c: ClubStats in g.sheet.clubs:
			if c.gear.def.id == e.club_id:
				g.splashed.append(c)
	else:
		g.splashed.clear()
	e.stroke = g.strokes
	events.append(e)
	events.append_array(g.after_shot)
	g.after_shot.clear()
	if g.engine != null:
		g.take_result(g.engine.count_stroke(), events)
	g.remaining = e.to_remaining
	g.lie = e.lie_after
	if g.remaining == 0:
		var done := ShotEvent.new()
		done.kind = ShotEvent.Kind.HOLED
		done.actor = g.actor
		done.stroke = g.strokes
		done.text = "%s: in the cup in %d." % [g.display_name, g.strokes] if g.engine != null else "In the cup in %d." % g.strokes
		events.append(done)
		g.done = true
	return events


static func strokes_of(events: Array[ShotEvent]) -> int:
	return 0 if events.is_empty() else events[events.size() - 1].stroke


## The club that should leave the ball closest to the cup. Soft-swing clubs
## (tag soft_swing) can ease off, so any of them that reaches counts as a
## perfect fit; power clubs always swing full, so they are judged by how far
## their average shot ends from the cup, short or long.
## The golfer avoids clubs that would likely end in water (lays up short of
## the hazard instead) and never repeats a club that just splashed from this
## spot. Risky clubs are only used when nothing else is left.
func pick_club(sheet: StatSheet, remaining: int, hole: Hole = null, lie: StringName = &"tee", splashed: Array[ClubStats] = []) -> ClubStats:
	var dry: Array[ClubStats] = []
	var wet: Array[ClubStats] = []
	for c: ClubStats in sheet.long_clubs():
		if splashed.has(c) or (hole != null and _likely_wet(c, remaining, hole, lie)):
			wet.append(c)
		else:
			dry.append(c)
	var choice: ClubStats = HoleSim._best_fit(dry, absi(remaining))
	if choice == null:
		choice = HoleSim._best_fit(wet, absi(remaining))
	return choice if choice != null else sheet.putter()


static func _best_fit(candidates: Array[ClubStats], distance: int) -> ClubStats:
	var best: ClubStats = null
	var best_score: int = 0
	for c: ClubStats in candidates:
		var score: int = HoleSim.expected_leftover(c, distance)
		var closer: bool = best != null and score == best_score \
				and absi(c.average_power() - distance) < absi(best.average_power() - distance)
		if best == null or score < best_score or closer:
			best = c
			best_score = score
	return best


## How far from the cup an average shot with `c` should end.
static func expected_leftover(c: ClubStats, distance: int) -> int:
	if c.can_ease() and c.power_max >= distance:
		return 0
	return absi(distance - c.average_power())


## True when at least two of the club's short, average and long shots
## would land in water from here.
func _likely_wet(c: ClubStats, remaining: int, hole: Hole, lie: StringName) -> bool:
	if c.has_flag(&"over_water"):
		return false
	var wet: int = 0
	for power: int in [c.power_min, c.average_power(), c.power_max]:
		if _landing_zone(c, power, remaining, hole, lie) == Hole.WATER:
			wet += 1
	return wet >= 2


func _landing_zone(c: ClubStats, power: int, remaining: int, hole: Hole, lie: StringName) -> StringName:
	var carry: int = power
	if lie == Hole.ROUGH and not c.has_flag(&"ignore_rough"):
		carry = carry * (100 - rules.rough_penalty_percent) / 100
	if not c.has_flag(&"ignore_wind"):
		carry += hole.wind
	if carry >= absi(remaining) and c.can_ease():
		return Hole.GREEN  # eased onto the green
	var left: int = remaining - carry if remaining > 0 else remaining + carry
	return hole.zone_for_remaining(left)


func _shot(g: Golfer, hole: Hole, events: Array[ShotEvent]) -> ShotEvent:
	var sheet: StatSheet = g.sheet
	var remaining: int = g.remaining
	var lie: StringName = g.lie
	var club: ClubStats = pick_club(sheet, remaining, hole, lie, g.splashed)
	var e := _event_for(club, remaining, lie)
	if club == null:
		e.text = "No club in the bag! A penalty stroke."
		e.to_remaining = remaining
		e.lie_after = lie
		return e
	var bonus: int = 0
	var crit: bool = false
	if g.engine != null:
		var r: TriggerEngine.Result = g.engine.fire(&"swing", club.gear)
		g.take_result(r, events)
		bonus = r.carry + g.engine.take_carry_bonus(club.gear)
		crit = r.crit
	var target: int = absi(remaining)
	var rolled: int = rng.randi_range(club.power_min, club.power_max) + bonus
	if lie == Hole.ROUGH and not club.has_flag(&"ignore_rough"):
		rolled = rolled * (100 - rules.rough_penalty_percent) / 100
	if not club.has_flag(&"ignore_wind"):
		rolled += hole.wind
	var carry: int = rolled
	var eased: bool = false
	if rolled > target and club.can_ease():
		# short chips land closer: never more than half the distance off
		var ease: int = clampi(club.power_max * rules.ease_spread_percent / 100, 1, maxi(1, target / 2))
		carry = target + rng.randi_range(-ease, ease)
		eased = true
	carry = maxi(carry, 1)
	e.carry = carry
	e.on_line = rng.randi_range(1, 100) <= club.accuracy
	var saved: bool = false
	if not e.on_line and g.engine != null:
		var r: TriggerEngine.Result = g.engine.fire(&"miss", club.gear)
		g.take_result(r, events)
		if r.saved:
			e.on_line = true
			saved = true
	# shots always travel toward the cup, from either side
	var new_remaining: int = remaining - carry if remaining > 0 else remaining + carry
	var zone: StringName = hole.zone_for_remaining(new_remaining)
	if not e.on_line and zone != Hole.WATER and new_remaining != 0:
		zone = Hole.ROUGH
	if zone == Hole.WATER and club.has_flag(&"over_water"):
		zone = Hole.FAIRWAY
	if zone == Hole.WATER:
		e.kind = ShotEvent.Kind.WATER
		e.to_remaining = remaining
		e.lie_after = lie
		e.text = "%s, %d paces... into the water! +%d stroke, replays from the same spot." % [club.display_name(), carry, rules.water_penalty_strokes]
		if g.engine != null:
			g.take_result(g.engine.fire(&"water", club.gear), g.after_shot)
		return e
	e.to_remaining = new_remaining
	e.lie_after = zone
	var how: String = "eases it" if eased else ("CRITS it" if crit else "hits it")
	var where: String = "into the cup!" if new_remaining == 0 else "to the %s, %d left" % [zone, absi(new_remaining)]
	var line: String = "" if e.on_line or new_remaining == 0 else " Off line."
	if saved:
		line = " Saved from going off line."
	e.text = "%s: %s %d paces %s%s" % [club.display_name(), how, carry, where, line]
	return e


func _putt(g: Golfer, events: Array[ShotEvent]) -> ShotEvent:
	var sheet: StatSheet = g.sheet
	var remaining: int = g.remaining
	var club: ClubStats = sheet.putter()
	var chance: int
	if club != null:
		chance = club.accuracy
	else:
		club = pick_club(sheet, 0)
		chance = 0 if club == null else club.accuracy / 2
	var e := _event_for(club, remaining, Hole.GREEN)
	e.kind = ShotEvent.Kind.PUTT
	e.carry = absi(remaining)
	e.lie_after = Hole.GREEN
	var putter_name: String = "No putter" if club == null else club.display_name()
	if absi(remaining) <= TAP_IN:
		e.to_remaining = 0
		e.text = "%s: taps it in." % putter_name
		return e
	e.on_line = rng.randi_range(1, 100) <= chance
	if e.on_line:
		e.to_remaining = 0
		e.text = "%s: rolls it in from %d." % [putter_name, absi(remaining)]
		if g.engine != null and club != null:
			g.take_result(g.engine.fire(&"holed", club.gear, absi(remaining)), g.after_shot)
	else:
		e.to_remaining = TAP_IN
		e.text = "%s: lips out from %d, leaves a tap-in." % [putter_name, absi(remaining)]
	return e


func _event_for(club: ClubStats, remaining: int, lie: StringName) -> ShotEvent:
	var e := ShotEvent.new()
	e.from_remaining = remaining
	e.lie_before = lie
	if club != null:
		e.club_id = club.gear.def.id
		e.club_name = club.display_name()
	return e
