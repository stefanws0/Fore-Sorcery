## What an effect sees and writes to when it is applied: the piece that owns
## the effect, the pieces touching it, and the bonuses handed out so far.
##
## In week 2 StatSheet builds one context per piece and turns the recorded
## bonuses into final club numbers. Each bonus remembers its source, which is
## what will power the "why is this club 255 paces?" tooltip.
class_name EffectContext
extends RefCounted

var source: GearInstance
var neighbours: Array[GearInstance] = []
## Each entry: { "source": GearInstance, "target": GearInstance, "stat": StringName, "amount": int }
var bonuses: Array[Dictionary] = []


func _init(p_source: GearInstance = null, p_neighbours: Array[GearInstance] = []) -> void:
	source = p_source
	neighbours = p_neighbours


## Pieces this effect works with that are not stat bonuses (a trigger that
## listens to them). Shown as "boosts" when hovering, ignored by StatSheet.
var links: Array[GearInstance] = []


func add_link(target: GearInstance) -> void:
	if not links.has(target):
		links.append(target)


func add_bonus(target: GearInstance, stat: StringName, amount: int) -> void:
	bonuses.append({ "source": source, "target": target, "stat": stat, "amount": amount })


## The pieces that received at least one bonus from this context.
func boosted_targets() -> Array[GearInstance]:
	var result: Array[GearInstance] = []
	for b: Dictionary in bonuses:
		var t: GearInstance = b["target"]
		if not result.has(t):
			result.append(t)
	for t: GearInstance in links:
		if not result.has(t):
			result.append(t)
	return result
