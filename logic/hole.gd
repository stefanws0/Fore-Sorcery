## One hole as a flat strip: a length in paces from the tee (0) to the cup,
## cut into zones, plus a wind value. Pure data plus a seeded generator.
class_name Hole
extends RefCounted

const FAIRWAY := &"fairway"
const ROUGH := &"rough"
const WATER := &"water"
const GREEN := &"green"

var length: int = 0
var wind: int = 0
var green_length: int = 0
var rough_behind_cup: int = 0
## Each entry: { "start": int, "end": int, "zone": StringName }, in order,
## covering 0..length without gaps. `end` is exclusive.
var segments: Array[Dictionary] = []


## Builds a hole from `rng` alone, so the same seed always gives the same hole.
static func generate(rng: RandomNumberGenerator, rules: HoleRules) -> Hole:
	var h := Hole.new()
	h.length = rng.randi_range(rules.length_min, rules.length_max)
	h.wind = rng.randi_range(rules.wind_min, rules.wind_max)
	h.green_length = rng.randi_range(rules.green_min, rules.green_max)
	h.rough_behind_cup = rules.rough_behind_cup
	var green_start: int = h.length - h.green_length
	# Every position starts as fairway; hazards are painted over it.
	var zones: Array[StringName] = []
	zones.resize(h.length)
	zones.fill(FAIRWAY)
	for p: int in range(green_start, h.length):
		zones[p] = GREEN
	var patches: int = rng.randi_range(rules.rough_patches_min, rules.rough_patches_max)
	for _i: int in range(patches):
		var w: int = rng.randi_range(rules.rough_min, rules.rough_max)
		var start: int = rng.randi_range(40, maxi(40, green_start - w))
		h._paint(zones, start, start + w, ROUGH)
	if rng.randi_range(1, 100) <= rules.water_chance:
		var w: int = rng.randi_range(rules.water_min, rules.water_max)
		var last_start: int = green_start - rules.water_gap_before_green - w
		if last_start >= rules.water_from:
			var start: int = rng.randi_range(rules.water_from, last_start)
			h._paint(zones, start, start + w, WATER)
	h.segments = Hole._segments_from(zones)
	return h


## The zone at `pos` paces from the tee. Past the cup it is green for one
## green length, then rough.
func zone_at(pos: int) -> StringName:
	if pos >= length:
		return GREEN if pos - length < green_length else ROUGH
	for s: Dictionary in segments:
		var start: int = s["start"]
		var end: int = s["end"]
		if pos >= start and pos < end:
			return s["zone"]
	return FAIRWAY


## Same as zone_at but for a ball `remaining` paces from the cup, where a
## negative value means it ran past.
func zone_for_remaining(remaining: int) -> StringName:
	return zone_at(length - remaining)


func has_zone(zone: StringName) -> bool:
	for s: Dictionary in segments:
		if s["zone"] == zone:
			return true
	return false


func describe() -> String:
	return "%d paces, wind %+d" % [length, wind]


func _paint(zones: Array[StringName], from: int, to: int, zone: StringName) -> void:
	for p: int in range(maxi(0, from), mini(to, zones.size())):
		if zones[p] != GREEN:
			zones[p] = zone


static func _segments_from(zones: Array[StringName]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var start: int = 0
	for p: int in range(1, zones.size() + 1):
		if p == zones.size() or zones[p] != zones[start]:
			result.append({ "start": start, "end": p, "zone": zones[start] })
			start = p
	return result
