## Turns a packed bag into final club numbers, in a fixed order:
## 1. base stats from each GearDef (plus flags implied by tags),
## 2. flat bonuses, applied source by source in grid order (top-left first),
## 3. percent multipliers,
## 4. flags such as "ignores wind".
## Recomputed in full on every change; it is cheap and never goes stale.
class_name StatSheet
extends RefCounted

const FLAT_STATS: Array[StringName] = [&"power", &"accuracy", &"risky_odds"]
const PERCENT_STATS: Array[StringName] = [&"power_percent"]
## Tags on a club that grant a flag by themselves.
const TAG_FLAGS: Dictionary[StringName, StringName] = {
	&"rough_proof": &"ignore_rough",
	&"soft_swing": &"soft_swing",
	&"over_water": &"over_water",
}

## Clubs in the bag, in grid order.
var clubs: Array[ClubStats] = []


static func resolve(bag: Bag) -> StatSheet:
	var sheet := StatSheet.new()
	var by_gear: Dictionary[GearInstance, ClubStats] = {}
	var ordered: Array[GearInstance] = bag.pieces()
	ordered.sort_custom(Bag._grid_order)
	# 1. base
	for g: GearInstance in ordered:
		if g.def.is_club():
			var c := ClubStats.new(g)
			for tag: StringName in TAG_FLAGS:
				if g.def.has_tag(tag):
					c.flags[TAG_FLAGS[tag]] = true
			sheet.clubs.append(c)
			by_gear[g] = c
	# collect every bonus once, sources in grid order
	var bonuses: Array[Dictionary] = []
	for g: GearInstance in ordered:
		bonuses.append_array(bag.effect_preview(g).bonuses)
	# 2. flat, 3. percent, 4. flags
	for phase: int in range(3):
		for b: Dictionary in bonuses:
			var target: GearInstance = b["target"]
			if not by_gear.has(target):
				continue
			var stat: StringName = b["stat"]
			var in_phase: bool = (phase == 0 and FLAT_STATS.has(stat)) \
					or (phase == 1 and PERCENT_STATS.has(stat)) \
					or (phase == 2 and not FLAT_STATS.has(stat) and not PERCENT_STATS.has(stat))
			if in_phase:
				StatSheet._apply(by_gear[target], b)
	for c: ClubStats in sheet.clubs:
		c.accuracy = clampi(c.accuracy, 0, 100)
	return sheet


func club_for(gear: GearInstance) -> ClubStats:
	for c: ClubStats in clubs:
		if c.gear == gear:
			return c
	return null


func putter() -> ClubStats:
	for c: ClubStats in clubs:
		if c.is_putter():
			return c
	return null


func long_clubs() -> Array[ClubStats]:
	var result: Array[ClubStats] = []
	for c: ClubStats in clubs:
		if not c.is_putter():
			result.append(c)
	return result


static func _apply(c: ClubStats, b: Dictionary) -> void:
	var stat: StringName = b["stat"]
	var amount: int = b["amount"]
	var source: GearInstance = b["source"]
	match stat:
		&"power":
			c.power_min += amount
			c.power_max += amount
		&"accuracy":
			c.accuracy += amount
		&"risky_odds":
			c.risky_bonus += amount
		&"power_percent":
			c.power_min = c.power_min * (100 + amount) / 100
			c.power_max = c.power_max * (100 + amount) / 100
		_:
			c.flags[stat] = true
	c.contributions.append({ "source": source.def.display_name, "stat": stat, "amount": amount })
